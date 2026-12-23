import AVFoundation
import AppKit
import ScreenCaptureKit
import WebRTC
import flutter_webrtc

/// Records the meeting window, the sound of the app and the microphone.
@available(macOS 13.0, *)
final class LocalRecorder: NSObject, SCStreamOutput, SCStreamDelegate, RTCAudioRenderer {
  /// Recording ended without `stop`: the window closed, access was withdrawn,
  /// the disk is full. The file holds everything up to that moment.
  var onEnded: ((Error?) -> Void)?

  private let queue = DispatchQueue(label: "uz.ecochain.local-recorder")
  private var writer: MovieWriter?
  private var stream: SCStream?
  private var timer: DispatchSourceTimer?
  private var microphone = false
  /// `stop` came, perhaps while `start` was still waiting for the system.
  private var stopped = false

  private static let cancelled = RecorderError.failed("stopped before it began")
  private static var now: CMTime { CMClockGetTime(CMClockGetHostTimeClock()) }

  /// Starts recording `window` to `url`.
  func start(window: NSWindow, url: URL) async throws {
    guard CGPreflightScreenCaptureAccess() || CGRequestScreenCaptureAccess() else { throw RecorderError.denied }
    let id = await CGWindowID(window.windowNumber)
    let content = try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: false)
    guard let target = content.windows.first(where: { $0.windowID == id }) else {
      throw RecorderError.failed("meeting window not found")
    }
    let scale = await window.backingScaleFactor
    let (width, height) = Self.size(of: target.frame.size, scale: scale)
    let configuration = SCStreamConfiguration()
    configuration.width = width
    configuration.height = height
    configuration.scalesToFit = true
    configuration.minimumFrameInterval = CMTime(value: 1, timescale: 25)
    configuration.pixelFormat = kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange
    configuration.showsCursor = true
    configuration.capturesAudio = true
    configuration.excludesCurrentProcessAudio = false
    configuration.sampleRate = Int(AudioMixer.sampleRate)
    configuration.channelCount = 2
    let stream = SCStream(
      filter: SCContentFilter(desktopIndependentWindow: target), configuration: configuration, delegate: self)
    try stream.addStreamOutput(self, type: .screen, sampleHandlerQueue: queue)
    try stream.addStreamOutput(self, type: .audio, sampleHandlerQueue: queue)
    guard queue.sync(execute: { !stopped }) else { throw Self.cancelled }
    // The save panel already asked about replacing the file.
    try? FileManager.default.removeItem(at: url)
    let writer = try MovieWriter(url: url, width: width, height: height, start: Self.now)
    queue.sync {
      self.writer = writer
      self.stream = stream
    }
    do {
      try await stream.startCapture()
    } catch {
      queue.sync {
        self.writer = nil
        self.stream = nil
      }
      throw error
    }
    try queue.sync {
      guard !stopped else {
        stream.stopCapture { _ in }
        throw Self.cancelled
      }
      AudioManager.sharedInstance().addLocalAudioRenderer(self)
      let timer = DispatchSource.makeTimerSource(queue: queue)
      timer.schedule(deadline: .now(), repeating: .milliseconds(200))
      timer.setEventHandler { [weak self] in self?.tick() }
      timer.resume()
      self.timer = timer
    }
  }

  /// Follows the microphone button: what others cannot hear is not recorded.
  /// Off at first; may be called before and during `start`, the last call wins.
  func setMicrophone(_ enabled: Bool) {
    queue.async { self.microphone = enabled }
  }

  func stop(_ done: @escaping (Error?) -> Void) {
    queue.async {
      self.stopped = true
      self.finish(done)
    }
  }

  private func finish(_ done: @escaping (Error?) -> Void) {
    guard let writer = writer else {
      done(nil)
      return
    }
    self.writer = nil
    timer?.cancel()
    timer = nil
    AudioManager.sharedInstance().removeLocalAudioRenderer(self)
    let stream = self.stream
    self.stream = nil
    stream?.stopCapture { _ in }
    writer.finish(at: Self.now, done)
  }

  private func tick() {
    guard let writer = writer else { return }
    writer.tick(at: Self.now)
    if let error = writer.error {
      let ended = onEnded
      finish { _ in ended?(error) }
    }
  }

  // MARK: Sources

  func stream(_ stream: SCStream, didOutputSampleBuffer buffer: CMSampleBuffer, of type: SCStreamOutputType) {
    guard buffer.isValid, let writer = writer else { return }
    let time = buffer.presentationTimeStamp
    switch type {
    case .screen:
      let info = CMSampleBufferGetSampleAttachmentsArray(buffer, createIfNecessary: false) as? [[SCStreamFrameInfo: Any]]
      guard let status = info?.first?[.status] as? Int, SCFrameStatus(rawValue: status) == .complete,
        let picture = buffer.imageBuffer
      else { return }
      writer.picture(picture, at: time)
    case .audio:
      try? buffer.withAudioBufferList { list, _ in
        guard let description = buffer.formatDescription,
          let sound = AVAudioPCMBuffer(
            pcmFormat: AVAudioFormat(cmAudioFormatDescription: description),
            bufferListNoCopy: list.unsafePointer)
        else { return }
        writer.sound("meeting", sound, at: time)
      }
    default: break
    }
  }

  func stream(_ stream: SCStream, didStopWithError error: Error) {
    queue.async {
      guard self.stream === stream else { return }
      let ended = self.onEnded
      self.finish { _ in ended?(error) }
    }
  }

  /// Microphone after echo cancellation, 10 ms at a time, on an audio thread.
  func render(pcmBuffer: AVAudioPCMBuffer) {
    let length = CMTime(seconds: Double(pcmBuffer.frameLength) / pcmBuffer.format.sampleRate, preferredTimescale: 48000)
    let time = CMTimeSubtract(Self.now, length)
    queue.async {
      guard self.microphone else { return }
      self.writer?.sound("microphone", pcmBuffer, at: time)
    }
  }

  /// Pixels of the movie: sharp text, but at most 1920x1200, and even.
  static func size(of points: CGSize, scale: CGFloat) -> (Int, Int) {
    let width = max(points.width * scale, 2), height = max(points.height * scale, 2)
    let factor = min(1, 1920 / width, 1200 / height)
    return (Int(width * factor / 2) * 2, Int(height * factor / 2) * 2)
  }
}

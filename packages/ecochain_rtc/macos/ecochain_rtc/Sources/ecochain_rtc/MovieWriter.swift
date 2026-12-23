import AVFoundation

/// Writes meeting pictures and mixed sound to an MP4. Use from one queue.
final class MovieWriter {
  private let writer: AVAssetWriter
  private let video: AVAssetWriterInput
  private let adaptor: AVAssetWriterInputPixelBufferAdaptor
  private let audio: AVAssetWriterInput
  private let mixer = AudioMixer()
  private let audioFormat: CMAudioFormatDescription
  private let start: CMTime
  private var lastPicture: CVPixelBuffer?
  private var lastVideoTime = CMTime.invalid

  /// `start` is a time of the host clock: zero of the movie.
  init(url: URL, width: Int, height: Int, start: CMTime) throws {
    self.start = start
    writer = try AVAssetWriter(outputURL: url, fileType: .mp4)
    // Keeps the file playable up to the last seconds if the app dies.
    writer.movieFragmentInterval = CMTime(seconds: 5, preferredTimescale: 600)
    video = AVAssetWriterInput(
      mediaType: .video,
      outputSettings: [
        AVVideoCodecKey: AVVideoCodecType.h264,
        AVVideoWidthKey: width,
        AVVideoHeightKey: height,
        AVVideoCompressionPropertiesKey: [
          // About 1 GB per hour at 1080p.
          AVVideoAverageBitRateKey: max(800_000, width * height),
          AVVideoMaxKeyFrameIntervalDurationKey: 4,
          // With reordering, a still window (one picture a second) leaves
          // pictures pending across fragments and the file cannot be closed.
          AVVideoAllowFrameReorderingKey: false,
        ],
      ])
    video.expectsMediaDataInRealTime = true
    adaptor = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: video, sourcePixelBufferAttributes: nil)
    audio = AVAssetWriterInput(
      mediaType: .audio,
      outputSettings: [
        AVFormatIDKey: kAudioFormatMPEG4AAC,
        AVSampleRateKey: AudioMixer.sampleRate,
        AVNumberOfChannelsKey: 2,
        AVEncoderBitRateKey: 128_000,
      ])
    audio.expectsMediaDataInRealTime = true
    var stream = AudioStreamBasicDescription(
      mSampleRate: AudioMixer.sampleRate, mFormatID: kAudioFormatLinearPCM,
      mFormatFlags: kAudioFormatFlagIsFloat | kAudioFormatFlagIsPacked, mBytesPerPacket: 8, mFramesPerPacket: 1,
      mBytesPerFrame: 8, mChannelsPerFrame: 2, mBitsPerChannel: 32, mReserved: 0)
    var format: CMAudioFormatDescription?
    CMAudioFormatDescriptionCreate(
      allocator: nil, asbd: &stream, layoutSize: 0, layout: nil, magicCookieSize: 0, magicCookie: nil, extensions: nil,
      formatDescriptionOut: &format)
    guard let format = format else { throw RecorderError.failed("audio format") }
    audioFormat = format
    writer.add(video)
    writer.add(audio)
    guard writer.startWriting() else { throw writer.error ?? RecorderError.failed("cannot write the file") }
    writer.startSession(atSourceTime: .zero)
  }

  /// Set once writing broke, e.g. the disk is full.
  var error: Error? { writer.status == .failed ? writer.error ?? RecorderError.failed("writing failed") : nil }

  func picture(_ buffer: CVPixelBuffer, at time: CMTime) {
    lastPicture = buffer
    append(buffer, at: CMTimeSubtract(time, start))
  }

  func sound(_ source: String, _ buffer: AVAudioPCMBuffer, at time: CMTime) {
    guard let (left, right) = buffer.stereo48k() else { return }
    mixer.add(source, at: CMTimeSubtract(time, start).seconds, left: left, right: right)
  }

  /// Call regularly: writes the sound that is complete by `time`, and repeats
  /// the picture of a still window so that a cut-off file keeps its length.
  func tick(at time: CMTime) {
    let elapsed = CMTimeSubtract(time, start)
    if let picture = lastPicture, lastVideoTime.isValid, CMTimeSubtract(elapsed, lastVideoTime).seconds >= 1 {
      append(picture, at: elapsed)
    }
    writeSound(until: elapsed.seconds, flush: false)
  }

  func finish(at time: CMTime, _ done: @escaping (Error?) -> Void) {
    let elapsed = CMTimeSubtract(time, start)
    guard writer.status == .writing else {
      done(error ?? RecorderError.failed("nothing was recorded"))
      return
    }
    if let picture = lastPicture { append(picture, at: elapsed) }
    writeSound(until: elapsed.seconds, flush: true)
    video.markAsFinished()
    audio.markAsFinished()
    // Otherwise the last picture lasts as long as the one before it.
    writer.endSession(atSourceTime: elapsed)
    writer.finishWriting { done(self.writer.status == .completed ? nil : self.writer.error) }
  }

  private func append(_ buffer: CVPixelBuffer, at time: CMTime) {
    guard time >= .zero, !lastVideoTime.isValid || time > lastVideoTime, video.isReadyForMoreMediaData else { return }
    if adaptor.append(buffer, withPresentationTime: time) { lastVideoTime = time }
  }

  private func writeSound(until seconds: Double, flush: Bool) {
    // While the disk is busy the mixer keeps the sound; nothing is lost.
    guard flush || audio.isReadyForMoreMediaData, let (frame, samples) = mixer.read(until: seconds, flush: flush),
      let buffer = sampleBuffer(samples, frame: frame)
    else { return }
    if audio.isReadyForMoreMediaData { audio.append(buffer) }
  }

  private func sampleBuffer(_ samples: [Float], frame: Int) -> CMSampleBuffer? {
    let size = samples.count * MemoryLayout<Float>.size
    var block: CMBlockBuffer?
    guard
      CMBlockBufferCreateWithMemoryBlock(
        allocator: nil, memoryBlock: nil, blockLength: size, blockAllocator: nil, customBlockSource: nil, offsetToData: 0,
        dataLength: size, flags: kCMBlockBufferAssureMemoryNowFlag, blockBufferOut: &block) == noErr,
      let block = block,
      samples.withUnsafeBytes({
        CMBlockBufferReplaceDataBytes(with: $0.baseAddress!, blockBuffer: block, offsetIntoDestination: 0, dataLength: size)
      }) == noErr
    else { return nil }
    var buffer: CMSampleBuffer?
    CMAudioSampleBufferCreateReadyWithPacketDescriptions(
      allocator: nil, dataBuffer: block, formatDescription: audioFormat, sampleCount: samples.count / 2,
      presentationTimeStamp: CMTime(value: Int64(frame), timescale: Int32(AudioMixer.sampleRate)),
      packetDescriptions: nil, sampleBufferOut: &buffer)
    return buffer
  }
}

enum RecorderError: LocalizedError {
  case unsupported
  case denied
  case busy
  case failed(String)

  var code: String {
    switch self {
    case .unsupported: return "unsupported"
    case .denied: return "denied"
    case .busy: return "busy"
    case .failed: return "failed"
    }
  }

  var errorDescription: String? {
    if case .failed(let message) = self { return message }
    return code
  }
}

extension AVAudioPCMBuffer {
  /// Samples as 48 kHz stereo floats. Mono is copied to both sides.
  func stereo48k() -> (left: [Float], right: [Float])? {
    let frames = Int(frameLength), channels = Int(format.channelCount)
    guard frames > 0, channels > 0, format.sampleRate > 0 else { return nil }
    let stride = format.isInterleaved ? channels : 1
    func channel(_ index: Int) -> [Float]? {
      let plane = format.isInterleaved ? 0 : index, offset = format.isInterleaved ? index : 0
      if let data = floatChannelData { return (0..<frames).map { data[plane][$0 * stride + offset] } }
      if let data = int16ChannelData { return (0..<frames).map { Float(data[plane][$0 * stride + offset]) / 32768 } }
      return nil
    }
    guard let left = channel(0), let right = channels > 1 ? channel(1) : left else { return nil }
    let ratio = format.sampleRate / AudioMixer.sampleRate
    if ratio == 1 { return (left, right) }
    // Linear interpolation: WebRTC microphone audio is speech at 16-48 kHz.
    let count = Int((Double(frames) / ratio).rounded())
    func resample(_ input: [Float]) -> [Float] {
      (0..<count).map { index in
        let at = Double(index) * ratio, low = min(Int(at), frames - 1), high = min(low + 1, frames - 1)
        return input[low] + (input[high] - input[low]) * Float(at - Double(low))
      }
    }
    return (resample(left), resample(right))
  }
}

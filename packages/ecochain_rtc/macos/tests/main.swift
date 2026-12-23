import AVFoundation

// Writes a movie in real time from generated sources. See run.sh.
let seconds = Double(CommandLine.arguments[2])!
let clock = CMClockGetHostTimeClock()
let start = CMClockGetTime(clock)
let writer = try! MovieWriter(url: URL(fileURLWithPath: CommandLine.arguments[1]), width: 640, height: 400, start: start)

func at(_ seconds: Double) -> CMTime { CMTimeAdd(start, CMTime(seconds: seconds, preferredTimescale: 48000)) }

func tone(_ hertz: Double, rate: Double, channels: UInt32, int16: Bool, from: Double, length: Double) -> AVAudioPCMBuffer {
  let format = AVAudioFormat(
    commonFormat: int16 ? .pcmFormatInt16 : .pcmFormatFloat32, sampleRate: rate, channels: channels, interleaved: false)!
  let frames = Int(rate * length)
  let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(frames))!
  buffer.frameLength = AVAudioFrameCount(frames)
  for channel in 0..<Int(channels) {
    for frame in 0..<frames {
      let value = 0.2 * sin(2 * .pi * hertz * (from + Double(frame) / rate))
      if int16 { buffer.int16ChannelData![channel][frame] = Int16(value * 32767) } else {
        buffer.floatChannelData![channel][frame] = Float(value)
      }
    }
  }
  return buffer
}

func picture(_ level: UInt8) -> CVPixelBuffer {
  var buffer: CVPixelBuffer?
  CVPixelBufferCreate(nil, 640, 400, kCVPixelFormatType_32BGRA, [kCVPixelBufferIOSurfacePropertiesKey: [:]] as CFDictionary, &buffer)
  CVPixelBufferLockBaseAddress(buffer!, [])
  memset(CVPixelBufferGetBaseAddress(buffer!)!, Int32(level), CVPixelBufferGetDataSize(buffer!))
  CVPixelBufferUnlockBaseAddress(buffer!, [])
  return buffer!
}

let step = 0.02
for index in 0..<Int(seconds / step) {
  let time = Double(index) * step
  let wait = time - CMTimeSubtract(CMClockGetTime(clock), start).seconds
  if wait > 0 { usleep(UInt32(wait * 1_000_000)) }
  // The window is still after the second second; dark, then bright from 1 s.
  if time < 2, index % 2 == 0 { writer.picture(picture(time < 1 ? 30 : 220), at: at(time)) }
  writer.sound("meeting", tone(440, rate: 48000, channels: 2, int16: false, from: time, length: step), at: at(time))
  // The microphone is on between 2 s and 4 s, late and with jitter.
  if time >= 2, time < 4 {
    let jitter = Double(index % 3) * 0.004
    writer.sound("microphone", tone(1500, rate: 16000, channels: 1, int16: true, from: time, length: step), at: at(time + jitter))
  }
  if index % 10 == 0 { writer.tick(at: CMClockGetTime(clock)) }
}
let done = DispatchSemaphore(value: 0)
writer.finish(at: at(seconds)) { error in
  if let error = error { print("failed: \(error)"); exit(1) }
  done.signal()
}
done.wait()

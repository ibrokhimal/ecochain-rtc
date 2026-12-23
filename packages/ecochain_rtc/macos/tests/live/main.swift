import AVFoundation
import AppKit

@objc protocol RTCAudioRenderer { func render(pcmBuffer: AVAudioPCMBuffer) }
final class AudioManager {
  static let shared = AudioManager()
  static func sharedInstance() -> AudioManager { shared }
  func addLocalAudioRenderer(_ r: RTCAudioRenderer) {}
  func removeLocalAudioRenderer(_ r: RTCAudioRenderer) {}
}
let app = NSApplication.shared
app.setActivationPolicy(.regular)
let window = NSWindow(contentRect: NSRect(x: 80, y: 80, width: 480, height: 300), styleMask: [.titled, .miniaturizable, .resizable], backing: .buffered, defer: false)
window.title = "Ecochain recorder test"
let label = NSTextField(labelWithString: "0")
label.font = .systemFont(ofSize: 90); label.frame = NSRect(x: 40, y: 90, width: 400, height: 120)
window.contentView!.addSubview(label)
window.orderFront(nil)
var ticks = 0
Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { _ in ticks += 1; label.stringValue = "\(ticks)" }
let engine = AVAudioEngine()
var phase = 0.0
let format = AVAudioFormat(standardFormatWithSampleRate: 48000, channels: 2)!
let tone = AVAudioSourceNode(format: format) { _, _, frames, list in
  let buffers = UnsafeMutableAudioBufferListPointer(list)
  for i in 0..<Int(frames) {
    let v = Float(0.03 * sin(phase)); phase += 2 * .pi * 440 / 48000
    for b in buffers { b.mData!.assumingMemoryBound(to: Float.self)[i] = v }
  }
  return noErr
}
engine.attach(tone); engine.connect(tone, to: engine.mainMixerNode, format: format)
try! engine.start()
let recorder = LocalRecorder()
recorder.onEnded = { print("ended early: \(String(describing: $0))"); exit(2) }
Task { @MainActor in
  do {
    try await Task.sleep(nanoseconds: 500_000_000)
    try await recorder.start(window: window, url: URL(fileURLWithPath: CommandLine.arguments[1]), microphone: true)
    try await Task.sleep(nanoseconds: 3_000_000_000)
    window.setContentSize(NSSize(width: 640, height: 300))
    try await Task.sleep(nanoseconds: 2_000_000_000)
    window.miniaturize(nil)
    try await Task.sleep(nanoseconds: 4_000_000_000)
    recorder.stop { print("stopped:", $0.map { "\($0)" } ?? "ok"); exit(0) }
  } catch { print("failed: \(error)"); exit(1) }
}
app.run()

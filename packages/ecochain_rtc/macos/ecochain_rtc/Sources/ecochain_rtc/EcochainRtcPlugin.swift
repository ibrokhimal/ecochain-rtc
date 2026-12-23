import AppKit
import FlutterMacOS

/// Records the running meeting to a file on this Mac.
public class EcochainRtcPlugin: NSObject, FlutterPlugin {
  private let registrar: FlutterPluginRegistrar
  private let channel: FlutterMethodChannel
  /// `LocalRecorder`; the type needs macOS 13.
  private var recorder: AnyObject?

  init(_ registrar: FlutterPluginRegistrar, _ channel: FlutterMethodChannel) {
    self.registrar = registrar
    self.channel = channel
  }

  public static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(name: "ecochain_rtc/local_recording", binaryMessenger: registrar.messenger)
    registrar.addMethodCallDelegate(EcochainRtcPlugin(registrar, channel), channel: channel)
  }

  public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    guard #available(macOS 13.0, *) else {
      result(call.method == "supported" ? false : flutterError(RecorderError.unsupported))
      return
    }
    let arguments = call.arguments as? [String: Any] ?? [:]
    switch call.method {
    case "supported":
      result(true)
    case "start":
      start(arguments, result)
    case "microphone":
      (recorder as? LocalRecorder)?.setMicrophone(arguments["enabled"] as? Bool ?? false)
      result(nil)
    case "stop":
      guard let recorder = recorder as? LocalRecorder else {
        result(nil)
        return
      }
      self.recorder = nil
      recorder.stop { error in
        DispatchQueue.main.async { result(error.map(self.flutterError)) }
      }
    case "reveal":
      if let path = arguments["path"] as? String {
        NSWorkspace.shared.activateFileViewerSelecting([URL(fileURLWithPath: path)])
      }
      result(nil)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  @available(macOS 13.0, *)
  private func start(_ arguments: [String: Any], _ result: @escaping FlutterResult) {
    guard recorder == nil else {
      result(flutterError(RecorderError.busy))
      return
    }
    guard let path = arguments["path"] as? String, let window = registrar.view?.window else {
      result(flutterError(RecorderError.failed("no meeting window")))
      return
    }
    let recorder = LocalRecorder()
    self.recorder = recorder
    recorder.onEnded = { [weak self, weak recorder] error in
      DispatchQueue.main.async {
        guard let self = self, let recorder = recorder, self.recorder === recorder else { return }
        self.recorder = nil
        self.channel.invokeMethod("ended", arguments: error?.localizedDescription)
      }
    }
    // Here, not in the task: a mute that arrives next must come after it.
    recorder.setMicrophone(arguments["microphone"] as? Bool ?? false)
    Task { @MainActor in
      do {
        try await recorder.start(window: window, url: URL(fileURLWithPath: path))
        result(nil)
      } catch {
        if self.recorder === recorder { self.recorder = nil }
        result(self.flutterError(error))
      }
    }
  }

  private func flutterError(_ error: Error) -> FlutterError {
    FlutterError(
      code: (error as? RecorderError)?.code ?? "failed", message: error.localizedDescription, details: nil)
  }
}

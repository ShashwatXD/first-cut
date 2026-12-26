import Flutter
import UIKit

/// Asks iOS to let the app finish its work after the user leaves it.
final class BackgroundTime {
  private let channel: FlutterMethodChannel
  private var task = UIBackgroundTaskIdentifier.invalid

  init(messenger: FlutterBinaryMessenger) {
    channel = FlutterMethodChannel(
      name: "first_cut/background_time",
      binaryMessenger: messenger
    )
    channel.setMethodCallHandler { [weak self] call, result in
      switch call.method {
      case "begin":
        self?.begin()
        result(nil)
      case "end":
        self?.end()
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  private func begin() {
    guard task == .invalid else { return }
    task = UIApplication.shared.beginBackgroundTask(withName: "Making a cut") { [weak self] in
      self?.timeUp()
    }
  }

  private func timeUp() {
    let expired = task
    channel.invokeMethod("timeUp", arguments: nil) { [weak self] _ in self?.end(expired) }
    // iOS closes an app that keeps its task too long, so do not wait for an answer.
    DispatchQueue.main.asyncAfter(deadline: .now() + 1) { [weak self] in self?.end(expired) }
  }

  private func end() {
    end(task)
  }

  private func end(_ ended: UIBackgroundTaskIdentifier) {
    guard ended != .invalid, ended == task else { return }
    task = .invalid
    UIApplication.shared.endBackgroundTask(ended)
  }
}

import Flutter
import UIKit

/// Tells Flutter how far the phone is folded (lib/app/hinge.dart): "closed",
/// "half" or "open"; "none" on a phone without a hinge.
final class HingeChannel: NSObject, FlutterStreamHandler {
  static let shared = HingeChannel()

  private var sink: FlutterEventSink?
  private var state = "none"
  private var watching = false

  /// A phone that folds may turn every way; the others stay portrait.
  var folds: Bool { state != "none" }

  func attach(_ messenger: FlutterBinaryMessenger) {
    FlutterEventChannel(name: "run4share/hinge", binaryMessenger: messenger)
      .setStreamHandler(self)
  }

  func onListen(
    withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink
  ) -> FlutterError? {
    sink = events
    events(state)
    watch()
    return nil
  }

  func onCancel(withArguments arguments: Any?) -> FlutterError? {
    sink = nil
    return nil
  }

  /// The hinge belongs to the window, which may come after Flutter starts.
  private func watch(triesLeft: Int = 50) {
    guard !watching, #available(iOS 27.1, *) else { return }
    let window = UIApplication.shared.connectedScenes
      .compactMap { ($0 as? UIWindowScene)?.windows.first }.first
    guard let view = window?.rootViewController?.view else {
      guard triesLeft > 0 else { return }
      DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { [weak self] in
        self?.watch(triesLeft: triesLeft - 1)
      }
      return
    }
    watching = true
    view.addInteraction(
      UIHingeInteraction { [weak self] _, update in
        self?.changed(to: Self.name(of: update.hinge))
      })
  }

  @available(iOS 27.1, *)
  private static func name(of hinge: UIHinge?) -> String {
    switch hinge?.status {
    case .closed: return "closed"
    case .partiallyOpen: return "half"
    case .fullyOpen: return "open"
    default: return "none"
    }
  }

  private func changed(to next: String) {
    guard next != state else { return }
    state = next
    sink?(next)
  }
}

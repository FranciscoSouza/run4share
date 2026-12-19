import Flutter
import UIKit
import UserNotifications

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private var videoChannel: VideoChannel?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // Both before launching ends: iOS may be starting the app for a tapped
    // notification, or in the background for a new workout.
    UNUserNotificationCenter.current().delegate = self
    WorkoutReminder.shared.watch()
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  /// Info.plist allows portrait only, for the launch screen too. A phone that
  /// folds turns every way once it's running; Flutter decides which of these
  /// it uses (lib/app/hinge.dart).
  override func application(
    _ application: UIApplication,
    supportedInterfaceOrientationsFor window: UIWindow?
  ) -> UIInterfaceOrientationMask {
    HingeChannel.shared.folds ? .all : .portrait
  }

  override func userNotificationCenter(
    _ center: UNUserNotificationCenter,
    didReceive response: UNNotificationResponse,
    withCompletionHandler completionHandler: @escaping () -> Void
  ) {
    if WorkoutReminder.shared.tapped(response) {
      completionHandler()
    } else {
      super.userNotificationCenter(
        center, didReceive: response, withCompletionHandler: completionHandler)
    }
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    guard let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "Run4shareSystem")
    else { return }
    videoChannel = VideoChannel(messenger: registrar.messenger())
    WorkoutReminder.shared.attach(registrar.messenger())
    HingeChannel.shared.attach(registrar.messenger())
    let subjects = FlutterMethodChannel(
      name: "run4share/subject",
      binaryMessenger: registrar.messenger()
    )
    subjects.setMethodCallHandler { call, result in
      guard call.method == "find", let args = call.arguments as? [String: Any],
        let rgba = (args["rgba"] as? FlutterStandardTypedData)?.data,
        let width = args["width"] as? Int, let height = args["height"] as? Int
      else {
        result(FlutterMethodNotImplemented)
        return
      }
      DispatchQueue.global(qos: .userInitiated).async {
        let answer: Any?
        do {
          answer = try SubjectFinder.find(rgba: rgba, width: width, height: height)
            .map { FlutterStandardTypedData(bytes: $0) }
        } catch {
          answer = FlutterError(
            code: "failed", message: error.localizedDescription, details: nil)
        }
        DispatchQueue.main.async { result(answer) }
      }
    }
    // Same channel as Android's MainActivity (lib/app/system.dart and
    // lib/features/share/share_actions.dart).
    let channel = FlutterMethodChannel(
      name: "run4share/system",
      binaryMessenger: registrar.messenger()
    )
    channel.setMethodCallHandler { call, result in
      switch call.method {
      // The sticker-only PNG onto the pasteboard, to paste into a story.
      case "copyImage":
        guard let args = call.arguments as? [String: Any],
          let path = args["path"] as? String,
          let data = FileManager.default.contents(atPath: path)
        else {
          result(false)
          return
        }
        UIPasteboard.general.setData(data, forPasteboardType: "public.png")
        result(true)
      // Custom app icons (Pro): "standard" or an id from
      // lib/features/app_icon/app_icon.dart, whose icon set is
      // AppIcon-<Id> (tool/icon/app_icons.py).
      case "appIcon":
        let name = UIApplication.shared.alternateIconName
        result(name.map { String($0.dropFirst("AppIcon-".count)).lowercased() } ?? "standard")
      case "setAppIcon":
        guard UIApplication.shared.supportsAlternateIcons,
          let id = call.arguments as? String
        else {
          result(false)
          return
        }
        let name: String? =
          id == "standard" ? nil : "AppIcon-" + id.prefix(1).uppercased() + id.dropFirst()
        // iOS shows its own short message once the icon has changed.
        UIApplication.shared.setAlternateIconName(name) { error in
          DispatchQueue.main.async { result(error == nil) }
        }
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }
}

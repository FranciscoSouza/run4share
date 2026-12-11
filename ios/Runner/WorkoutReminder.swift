import Flutter
import HealthKit
import UIKit
import UserNotifications

/// "Your workout is ready": Apple Health wakes the app when a workout is
/// saved, and the app shows one notification for it. Everything happens on
/// the phone. The Dart side is lib/features/reminders/.
final class WorkoutReminder {
  static let shared = WorkoutReminder()

  private enum Key {
    static let on = "reminder.on"
    static let since = "reminder.since"
    static let texts = "reminder.texts"
    static let seen = "reminder.seen"
    static let opened = "reminder.opened"
  }

  /// A workout that reaches the phone later than this isn't news.
  private static let newest: TimeInterval = 24 * 60 * 60
  private static let workoutInfo = "workout"

  private let store = HKHealthStore()
  private let defaults = UserDefaults.standard
  private var observer: HKObserverQuery?
  private var channel: FlutterMethodChannel?

  private init() {}

  func attach(_ messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: "run4share/reminder", binaryMessenger: messenger)
    channel.setMethodCallHandler { [weak self] call, result in
      self?.handle(call, result) ?? result(nil)
    }
    self.channel = channel
  }

  private func handle(_ call: FlutterMethodCall, _ result: @escaping FlutterResult) {
    let args = call.arguments as? [String: Any]
    switch call.method {
    case "askPermission":
      UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) {
        granted, _ in
        DispatchQueue.main.async { result(granted) }
      }
    case "allowed":
      UNUserNotificationCenter.current().getNotificationSettings { settings in
        let allowed = [.authorized, .provisional, .ephemeral]
          .contains(settings.authorizationStatus)
        DispatchQueue.main.async { result(allowed) }
      }
    case "canWake":
      // iOS wakes apps for Health only with Background App Refresh on.
      result(UIApplication.shared.backgroundRefreshStatus == .available)
    case "start":
      defaults.set(args?["texts"] as? String, forKey: Key.texts)
      if !defaults.bool(forKey: Key.on) {
        // Only workouts finished from now on.
        defaults.set(Date(), forKey: Key.since)
        defaults.set(true, forKey: Key.on)
      }
      watch()
      result(nil)
    case "stop":
      stop()
      result(nil)
    case "seen":
      markSeen(args?["ids"] as? [String] ?? [])
      result(nil)
    case "takeOpened":
      let id = defaults.string(forKey: Key.opened)
      defaults.removeObject(forKey: Key.opened)
      result(id)
    case "openSettings":
      if let url = URL(string: UIApplication.openSettingsURLString) {
        UIApplication.shared.open(url)
      }
      result(nil)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  /// Called at every launch: iOS starts the app in the background for a new
  /// workout and expects the query to be running again.
  func watch() {
    guard defaults.bool(forKey: Key.on), observer == nil,
      HKHealthStore.isHealthDataAvailable()
    else { return }
    let type = HKObjectType.workoutType()
    let query = HKObserverQuery(sampleType: type, predicate: nil) { [weak self] _, done, error in
      guard let self, error == nil else {
        done()
        return
      }
      self.check(then: done)
    }
    observer = query
    store.execute(query)
    store.enableBackgroundDelivery(for: type, frequency: .immediate) { _, error in
      if let error { NSLog("run4share reminder: %@", error.localizedDescription) }
    }
  }

  private func stop() {
    defaults.set(false, forKey: Key.on)
    if let observer { store.stop(observer) }
    observer = nil
    store.disableBackgroundDelivery(for: HKObjectType.workoutType()) { _, _ in }
    UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
  }

  private func check(then done: @escaping () -> Void) {
    let since = max(
      defaults.object(forKey: Key.since) as? Date ?? Date(),
      Date(timeIntervalSinceNow: -Self.newest))
    let query = HKSampleQuery(
      sampleType: .workoutType(),
      predicate: HKQuery.predicateForSamples(
        withStart: since, end: nil, options: .strictEndDate),
      limit: 20,
      sortDescriptors: [NSSortDescriptor(key: HKSampleSortIdentifierEndDate, ascending: true)]
    ) { [weak self] _, samples, _ in
      DispatchQueue.main.async {
        defer { done() }
        guard let self, self.defaults.bool(forKey: Key.on) else { return }
        let seen = self.defaults.stringArray(forKey: Key.seen) ?? []
        let new = (samples as? [HKWorkout] ?? []).filter {
          $0.endDate > since && !seen.contains($0.uuid.uuidString)
        }
        self.markSeen(new.map(\.uuid.uuidString))
        // With the app on screen the workout simply appears on Home.
        guard UIApplication.shared.applicationState == .background else { return }
        for workout in new { self.notify(workout) }
      }
    }
    store.execute(query)
  }

  private func markSeen(_ ids: [String]) {
    var seen = defaults.stringArray(forKey: Key.seen) ?? []
    for id in ids where !seen.contains(id) { seen.append(id) }
    defaults.set(Array(seen.suffix(100)), forKey: Key.seen)
  }

  private func notify(_ workout: HKWorkout) {
    guard let body = sentence(for: workout) else { return }
    let content = UNMutableNotificationContent()
    content.body = body
    content.sound = .default
    content.userInfo = [Self.workoutInfo: workout.uuid.uuidString]
    UNUserNotificationCenter.current().add(
      UNNotificationRequest(
        identifier: workout.uuid.uuidString, content: content, trigger: nil))
  }

  /// "Your 10.02 km morning run is ready to share.", from the sentences
  /// the app left in its language.
  private func sentence(for workout: HKWorkout) -> String? {
    guard let json = defaults.string(forKey: Key.texts)?.data(using: .utf8),
      let texts = try? JSONSerialization.jsonObject(with: json) as? [String: Any],
      let sentences = texts["sentences"] as? [String: String],
      let metresPerUnit = texts["metresPerUnit"] as? Double,
      let unit = texts["unit"] as? String,
      let decimal = texts["decimal"] as? String
    else { return nil }
    let hour = Calendar.current.component(.hour, from: workout.startDate)
    let key = "\(sport(workout.workoutActivityType)).\(Self.part(of: hour))"
    let distance = metres(workout) / metresPerUnit
    // Too short to read as a distance: 0.00.
    guard distance >= 0.01 else { return sentences["\(key).plain"] }
    let number = String(format: "%.2f", locale: Locale(identifier: "en_US_POSIX"), distance)
      .replacingOccurrences(of: ".", with: decimal)
    return sentences["\(key).distance"]?
      .replacingOccurrences(of: "{distance}", with: "\(number)\u{00A0}\(unit)")
  }

  private func sport(_ type: HKWorkoutActivityType) -> String {
    switch type {
    case .running: return "run"
    case .cycling: return "ride"
    case .hiking: return "hike"
    case .walking: return "walk"
    default: return "workout"
    }
  }

  /// As run4share names workouts (_hubName in activity_repository.dart).
  private static func part(of hour: Int) -> String {
    switch hour {
    case 5..<12: return "morning"
    case 12..<14: return "lunch"
    case 14..<18: return "afternoon"
    case 18..<22: return "evening"
    default: return "night"
    }
  }

  private func metres(_ workout: HKWorkout) -> Double {
    if let total = workout.totalDistance { return total.doubleValue(for: .meter()) }
    guard #available(iOS 16.0, *) else { return 0 }
    let type: HKQuantityTypeIdentifier =
      workout.workoutActivityType == .cycling ? .distanceCycling : .distanceWalkingRunning
    return workout.statistics(for: HKQuantityType(type))?.sumQuantity()?
      .doubleValue(for: .meter()) ?? 0
  }

  /// A tapped notification; false when it isn't a reminder.
  func tapped(_ response: UNNotificationResponse) -> Bool {
    let info = response.notification.request.content.userInfo
    guard let id = info[Self.workoutInfo] as? String else { return false }
    defaults.set(id, forKey: Key.opened)
    channel?.invokeMethod("opened", arguments: nil)
    return true
  }
}

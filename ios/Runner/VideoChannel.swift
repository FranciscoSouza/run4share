import Flutter
import UIKit

/// Answers lib/features/video/video_exporter.dart; Android's twin is
/// VideoExporter.kt.
final class VideoChannel {
  private let channel: FlutterMethodChannel
  private let queue = DispatchQueue(label: "run4share.video", qos: .userInitiated)
  private var running: VideoExporter?
  private var frames: FrameWriter?

  init(messenger: FlutterBinaryMessenger) {
    channel = FlutterMethodChannel(name: "run4share/video", binaryMessenger: messenger)
    channel.setMethodCallHandler { [weak self] call, result in
      self?.handle(call, result)
    }
  }

  private func handle(_ call: FlutterMethodCall, _ result: @escaping FlutterResult) {
    let args = call.arguments as? [String: Any] ?? [:]
    switch call.method {
    case "info":
      guard let path = args["path"] as? String else {
        result(FlutterError(code: "unreadable", message: nil, details: nil))
        return
      }
      queue.async {
        do {
          let info = try VideoExporter.info(URL(fileURLWithPath: path))
          DispatchQueue.main.async { result(info) }
        } catch {
          DispatchQueue.main.async { result(Self.flutterError(error)) }
        }
      }
    case "thumbnails":
      guard let path = args["path"] as? String, let times = args["timesMs"] as? [Int],
        let height = args["height"] as? Int, let exact = args["exact"] as? Bool
      else {
        result(FlutterError(code: "failed", message: "arguments", details: nil))
        return
      }
      // Not on the export queue: they would wait for a running export.
      DispatchQueue.global(qos: .userInitiated).async {
        do {
          let pictures = try VideoExporter.thumbnails(
            URL(fileURLWithPath: path), times: times.map { Double($0) / 1000 },
            height: height, exact: exact)
          DispatchQueue.main.async {
            result(pictures.map { FlutterStandardTypedData(bytes: $0) })
          }
        } catch {
          DispatchQueue.main.async { result(Self.flutterError(error)) }
        }
      }
    case "export":
      guard running == nil else {
        result(FlutterError(code: "busy", message: nil, details: nil))
        return
      }
      guard let job = Self.job(args) else {
        result(FlutterError(code: "failed", message: "arguments", details: nil))
        return
      }
      let exporter = VideoExporter()
      running = exporter
      // A long export shouldn't be stopped by the screen going dark.
      UIApplication.shared.isIdleTimerDisabled = true
      queue.async { [weak self] in
        var failure: Error?
        var told = 0.0
        do {
          try exporter.export(job) { done in
            // At most every 2 %.
            guard done - told >= 0.02 || done == 1 else { return }
            told = done
            DispatchQueue.main.async { self?.channel.invokeMethod("progress", arguments: done) }
          }
        } catch {
          failure = error
        }
        DispatchQueue.main.async {
          self?.running = nil
          UIApplication.shared.isIdleTimerDisabled = false
          result(failure.map(Self.flutterError))
        }
      }
    case "framesStart":
      guard let output = args["output"] as? String, let width = args["width"] as? Int,
        let height = args["height"] as? Int
      else {
        result(FlutterError(code: "failed", message: "arguments", details: nil))
        return
      }
      UIApplication.shared.isIdleTimerDisabled = true
      onQueue(result) { [weak self] in
        self?.frames?.cancel()
        self?.frames = try FrameWriter(
          output: URL(fileURLWithPath: output), width: width, height: height)
      }
    case "frame":
      let data = (call.arguments as? FlutterStandardTypedData)?.data
      onQueue(result) { [weak self] in
        guard let data, let frames = self?.frames else { throw VideoExportError.failed }
        try frames.add(rgba: data)
      }
    case "framesEnd":
      UIApplication.shared.isIdleTimerDisabled = false
      onQueue(result) { [weak self] in
        guard let frames = self?.frames else { throw VideoExportError.failed }
        try frames.finish()
        self?.frames = nil
      }
    case "framesCancel":
      UIApplication.shared.isIdleTimerDisabled = false
      onQueue(result) { [weak self] in
        self?.frames?.cancel()
        self?.frames = nil
      }
    case "cancel":
      running?.cancel()
      result(nil)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private func onQueue(_ result: @escaping FlutterResult, _ work: @escaping () throws -> Void) {
    queue.async {
      do {
        try work()
        DispatchQueue.main.async { result(nil) }
      } catch {
        DispatchQueue.main.async { result(Self.flutterError(error)) }
      }
    }
  }

  private static func job(_ args: [String: Any]) -> VideoExportJob? {
    guard let input = args["input"] as? String,
      let output = args["output"] as? String,
      let overlays = args["overlays"] as? [String],
      let overlayStarts = args["overlayStartsMs"] as? [Int],
      overlayStarts.count == overlays.count,
      let fade = args["fadeMs"] as? Int,
      let behindClouds = args["behindClouds"] as? Bool,
      let width = args["width"] as? Int,
      let height = args["height"] as? Int,
      let start = args["startMs"] as? Int,
      let end = args["endMs"] as? Int,
      let left = args["left"] as? Double,
      let top = args["top"] as? Double,
      let cropWidth = args["cropWidth"] as? Double,
      let cropHeight = args["cropHeight"] as? Double,
      let sound = args["sound"] as? Bool
    else { return nil }
    return VideoExportJob(
      input: URL(fileURLWithPath: input),
      output: URL(fileURLWithPath: output),
      overlays: zip(overlays, overlayStarts).map {
        VideoOverlay(file: URL(fileURLWithPath: $0), start: Double($1) / 1000)
      },
      fade: Double(fade) / 1000,
      behindClouds: behindClouds,
      width: width,
      height: height,
      start: Double(start) / 1000,
      end: Double(end) / 1000,
      crop: CGRect(x: left, y: top, width: cropWidth, height: cropHeight),
      sound: sound)
  }

  private static func flutterError(_ error: Error) -> FlutterError {
    let code = (error as? VideoExportError)?.rawValue ?? "failed"
    return FlutterError(code: code, message: "\(error)", details: nil)
  }
}

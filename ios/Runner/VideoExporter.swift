import AVFoundation
import CoreImage

/// A PNG of the output's size, shown from `start` seconds into the video.
struct VideoOverlay {
  let file: URL
  let start: Double
}

/// One export: part of a clip, cropped to the format, with transparent
/// pictures (the stickers, drawn by Flutter) over it.
struct VideoExportJob {
  let input: URL
  let output: URL
  /// Each until the next one's turn, the last one until the end.
  let overlays: [VideoOverlay]
  /// Seconds they take to become visible, from the first one's turn.
  let fade: Double
  /// Bright, pale parts of the clip pass in front of them.
  let behindClouds: Bool
  let width: Int
  let height: Int
  let start: Double
  let end: Double
  /// The part of the upright clip to keep, as fractions from its top left.
  let crop: CGRect
  let sound: Bool
}

enum VideoExportError: String, Error {
  case unreadable
  case noVideo
  case failed
  case cancelled
}

/// The overlay for a moment. Only the current one is kept: each is 8 MB.
private final class OverlayTrack {
  private let overlays: [VideoOverlay]
  private let fade: Double
  private let lock = NSLock()
  private var index = 0
  private var picture: CIImage

  init?(_ overlays: [VideoOverlay], fade: Double) {
    guard let first = overlays.first, let picture = CIImage(contentsOf: first.file),
      overlays.allSatisfy({ FileManager.default.fileExists(atPath: $0.file.path) })
    else { return nil }
    self.overlays = overlays
    self.fade = fade
    self.picture = picture
  }

  /// Nil before the first one's turn.
  func at(_ time: Double) -> CIImage? {
    // Frame times are rounded: one a hair early belongs to the next.
    let seconds = time + 0.001
    guard let wanted = overlays.lastIndex(where: { $0.start <= seconds }) else { return nil }
    lock.lock()
    defer { lock.unlock() }
    if wanted != index, let next = CIImage(contentsOf: overlays[wanted].file) {
      picture = next
      index = wanted
    }
    let seen = fade > 0 ? min((time - overlays[0].start) / fade, 1) : 1
    guard seen < 1 else { return picture }
    return picture.applyingFilter(
      "CIColorMatrix", parameters: ["inputAVector": CIVector(x: 0, y: 0, z: 0, w: max(seen, 0))])
  }
}

/// "Behind the clouds": how much of a pixel comes in front of the stickers.
/// The same numbers as in lib/features/video/video_motion.dart.
private enum Clouds {
  static let weights = (red: 0.5, green: 0.2, blue: 0.3)
  static let dull = 0.74
  static let pale = 0.92

  static func over(_ stickers: CIImage, _ picture: CIImage) -> CIImage {
    let k = 1 / (pale - dull)
    let grey = CIVector(x: weights.red * k, y: weights.green * k, z: weights.blue * k, w: 0)
    let bias = -dull * k
    let mask =
      picture
      .applyingFilter(
        "CIColorMatrix",
        parameters: [
          "inputRVector": grey, "inputGVector": grey, "inputBVector": grey,
          "inputBiasVector": CIVector(x: bias, y: bias, z: bias, w: 0),
        ])
      .applyingFilter("CIColorClamp")
    return picture.applyingFilter(
      "CIBlendWithMask",
      parameters: [kCIInputBackgroundImageKey: stickers, kCIInputMaskImageKey: mask])
  }
}

/// Writes an H.264 MP4 at 30 fps in SDR (Rec. 709), on the phone. Only
/// Apple frameworks and no Flutter, so tool/video/check_export.sh can
/// compile and run it on a Mac.
final class VideoExporter {
  static let frameRate: Int32 = 30
  /// 1080 x 1920; other sizes in proportion.
  static let bitRate = 10_000_000.0

  /// Core Image blends in linear light by default, which makes shadows and
  /// see-through backings lighter than Flutter draws them in the editor.
  /// With a gamma-encoded working space both blend the same way.
  private static let context = CIContext(options: [
    .workingColorSpace: CGColorSpace(name: CGColorSpace.sRGB)!,
    .cacheIntermediates: false,
  ])

  private let lock = NSLock()
  private var stopped = false
  private var reader: AVAssetReader?

  var isCancelled: Bool {
    lock.lock()
    defer { lock.unlock() }
    return stopped
  }

  func cancel() {
    lock.lock()
    stopped = true
    let current = reader
    lock.unlock()
    current?.cancelReading()
  }

  /// The clip as it is seen: upright size, length, HDR or not, sound.
  static func info(_ url: URL) throws -> [String: Any] {
    let asset = AVURLAsset(url: url)
    guard let track = asset.tracks(withMediaType: .video).first else {
      throw VideoExportError.noVideo
    }
    let size = track.naturalSize.applying(track.preferredTransform)
    return [
      "width": Int(abs(size.width).rounded()),
      "height": Int(abs(size.height).rounded()),
      "durationMs": Int((asset.duration.seconds * 1000).rounded()),
      "frameRate": Double(track.nominalFrameRate),
      "hdr": track.hasMediaCharacteristic(.containsHDRVideo),
      "sound": audioTrack(of: asset) != nil,
    ]
  }

  /// Upright JPEGs of the clip at [times] (seconds), at most [height] high.
  /// A frame that can't be read repeats the one before it. [exact] gives
  /// the very frame; otherwise one close by, much faster.
  static func thumbnails(_ url: URL, times: [Double], height: Int, exact: Bool) throws -> [Data] {
    let generator = AVAssetImageGenerator(asset: AVURLAsset(url: url))
    generator.appliesPreferredTrackTransform = true
    // Wide enough for any clip: the height decides.
    generator.maximumSize = CGSize(width: height * 4, height: height)
    if exact {
      generator.requestedTimeToleranceBefore = .zero
      generator.requestedTimeToleranceAfter = .zero
    }
    var pictures: [Data?] = []
    for time in times {
      let at = CMTime(seconds: time, preferredTimescale: 600)
      let picture = autoreleasepool { () -> Data? in
        guard let frame = try? generator.copyCGImage(at: at, actualTime: nil) else { return nil }
        return context.jpegRepresentation(
          of: CIImage(cgImage: frame), colorSpace: CGColorSpace(name: CGColorSpace.sRGB)!)
      }
      pictures.append(picture ?? pictures.last ?? nil)
    }
    guard let first = pictures.compactMap({ $0 }).first else { throw VideoExportError.unreadable }
    return pictures.map { $0 ?? first }
  }

  /// iPhone 16 and later add a spatial track beside the stereo one: take
  /// the one that plays by default.
  private static func audioTrack(of asset: AVAsset) -> AVAssetTrack? {
    let tracks = asset.tracks(withMediaType: .audio)
    return tracks.first { $0.isEnabled && $0.isPlayable } ?? tracks.first { $0.isPlayable }
  }

  /// Blocks until the file is written: call it off the main thread.
  func export(_ job: VideoExportJob, progress: @escaping (Double) -> Void) throws {
    // Precise timing, or the first frames of a trim can be off.
    let asset = AVURLAsset(
      url: job.input, options: [AVURLAssetPreferPreciseDurationAndTimingKey: true])
    guard let video = asset.tracks(withMediaType: .video).first else {
      throw VideoExportError.noVideo
    }
    guard let overlays = OverlayTrack(job.overlays, fade: job.fade) else {
      throw VideoExportError.unreadable
    }
    try? FileManager.default.removeItem(at: job.output)

    let frame = CGRect(x: 0, y: 0, width: job.width, height: job.height)
    let range = CMTimeRange(
      start: CMTime(seconds: job.start, preferredTimescale: 600),
      end: CMTimeMinimum(CMTime(seconds: job.end, preferredTimescale: 600), asset.duration))
    guard range.duration.seconds > 0 else { throw VideoExportError.unreadable }

    let composition = AVMutableVideoComposition(asset: asset) { request in
      // Upright already; Core Image counts from the bottom left.
      let source = request.sourceImage
      let full = source.extent
      let part = CGRect(
        x: full.minX + job.crop.minX * full.width,
        y: full.maxY - job.crop.maxY * full.height,
        width: job.crop.width * full.width,
        height: job.crop.height * full.height)
      let picture =
        source
        .clampedToExtent()
        .transformed(by: CGAffineTransform(translationX: -part.minX, y: -part.minY))
        .transformed(
          by: CGAffineTransform(
            scaleX: frame.width / part.width, y: frame.height / part.height),
          highQualityDownsample: true)
        .cropped(to: frame)
      var result = picture
      if let overlay = overlays.at((request.compositionTime - range.start).seconds) {
        result = overlay.composited(over: picture)
        if job.behindClouds { result = Clouds.over(result, picture) }
      }
      request.finish(with: result, context: Self.context)
    }
    composition.renderSize = frame.size
    composition.frameDuration = CMTime(value: 1, timescale: Self.frameRate)
    // Otherwise the clip's own frame times win and 60 fps stays 60.
    composition.sourceTrackIDForFrameTiming = kCMPersistentTrackID_Invalid
    // Rec. 709 here is what makes AVFoundation tone map HDR clips.
    composition.colorPrimaries = AVVideoColorPrimaries_ITU_R_709_2
    composition.colorTransferFunction = AVVideoTransferFunction_ITU_R_709_2
    composition.colorYCbCrMatrix = AVVideoYCbCrMatrix_ITU_R_709_2

    let reader = try AVAssetReader(asset: asset)
    reader.timeRange = range
    lock.lock()
    self.reader = reader
    lock.unlock()

    let videoOut = AVAssetReaderVideoCompositionOutput(
      videoTracks: [video],
      videoSettings: [
        kCVPixelBufferPixelFormatTypeKey as String:
          kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange
      ])
    videoOut.videoComposition = composition
    videoOut.alwaysCopiesSampleData = false
    reader.add(videoOut)

    let writer = try AVAssetWriter(outputURL: job.output, fileType: .mp4)
    writer.shouldOptimizeForNetworkUse = true
    let rate = Self.bitRate * Double(job.width * job.height) / Double(1080 * 1920)
    let videoIn = AVAssetWriterInput(
      mediaType: .video,
      outputSettings: [
        AVVideoCodecKey: AVVideoCodecType.h264,
        AVVideoWidthKey: job.width,
        AVVideoHeightKey: job.height,
        AVVideoColorPropertiesKey: [
          AVVideoColorPrimariesKey: AVVideoColorPrimaries_ITU_R_709_2,
          AVVideoTransferFunctionKey: AVVideoTransferFunction_ITU_R_709_2,
          AVVideoYCbCrMatrixKey: AVVideoYCbCrMatrix_ITU_R_709_2,
        ],
        AVVideoCompressionPropertiesKey: [
          AVVideoAverageBitRateKey: Int(rate),
          AVVideoProfileLevelKey: AVVideoProfileLevelH264HighAutoLevel,
          AVVideoExpectedSourceFrameRateKey: Int(Self.frameRate),
        ],
      ])
    videoIn.expectsMediaDataInRealTime = false
    writer.add(videoIn)

    var pairs: [(AVAssetReaderOutput, AVAssetWriterInput)] = [(videoOut, videoIn)]
    if job.sound, let audio = Self.audioTrack(of: asset) {
      let audioOut = AVAssetReaderTrackOutput(
        track: audio,
        outputSettings: [
          AVFormatIDKey: kAudioFormatLinearPCM,
          AVSampleRateKey: 44_100,
          AVNumberOfChannelsKey: 2,
          AVLinearPCMBitDepthKey: 16,
          AVLinearPCMIsFloatKey: false,
          AVLinearPCMIsBigEndianKey: false,
          AVLinearPCMIsNonInterleaved: false,
        ])
      let audioIn = AVAssetWriterInput(
        mediaType: .audio,
        outputSettings: [
          AVFormatIDKey: kAudioFormatMPEG4AAC,
          AVSampleRateKey: 44_100,
          AVNumberOfChannelsKey: 2,
          AVEncoderBitRateKey: 128_000,
        ])
      audioIn.expectsMediaDataInRealTime = false
      if reader.canAdd(audioOut), writer.canAdd(audioIn) {
        reader.add(audioOut)
        writer.add(audioIn)
        pairs.append((audioOut, audioIn))
      }
    }

    if isCancelled { throw VideoExportError.cancelled }
    guard reader.startReading() else { throw reader.error ?? VideoExportError.failed }
    guard writer.startWriting() else {
      reader.cancelReading()
      throw writer.error ?? VideoExportError.failed
    }
    writer.startSession(atSourceTime: range.start)

    let group = DispatchGroup()
    for (output, input) in pairs {
      group.enter()
      let isVideo = input === videoIn
      let queue = DispatchQueue(label: "run4share.video.\(isVideo ? "picture" : "sound")")
      var done = false
      input.requestMediaDataWhenReady(on: queue) {
        while input.isReadyForMoreMediaData, !done {
          if let sample = output.copyNextSampleBuffer(), input.append(sample) {
            if isVideo {
              let at = CMSampleBufferGetPresentationTimeStamp(sample) - range.start
              progress(min(max(at.seconds / range.duration.seconds, 0), 1))
            }
          } else {
            done = true
            input.markAsFinished()
            group.leave()
          }
        }
      }
    }
    group.wait()

    if isCancelled || reader.status != .completed || writer.status != .writing {
      let error = reader.error ?? writer.error
      reader.cancelReading()
      writer.cancelWriting()
      try? FileManager.default.removeItem(at: job.output)
      if isCancelled { throw VideoExportError.cancelled }
      throw error ?? VideoExportError.failed
    }
    writer.endSession(atSourceTime: range.end)
    let finished = DispatchSemaphore(value: 0)
    writer.finishWriting { finished.signal() }
    finished.wait()
    guard writer.status == .completed else {
      try? FileManager.default.removeItem(at: job.output)
      throw writer.error ?? VideoExportError.failed
    }
    progress(1)
  }
}

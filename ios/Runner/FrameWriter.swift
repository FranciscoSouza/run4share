import AVFoundation
import Accelerate

/// Pictures drawn by Flutter (the video templates), one after another, into
/// an H.264 MP4 at 30 fps. Android's twin is FrameWriter.kt. No Flutter
/// here, like VideoExporter.swift.
final class FrameWriter {
  private let writer: AVAssetWriter
  private let input: AVAssetWriterInput
  private let adaptor: AVAssetWriterInputPixelBufferAdaptor
  private let width: Int
  private let height: Int
  private var count: Int64 = 0

  init(output: URL, width: Int, height: Int) throws {
    try? FileManager.default.removeItem(at: output)
    self.width = width
    self.height = height
    writer = try AVAssetWriter(outputURL: output, fileType: .mp4)
    writer.shouldOptimizeForNetworkUse = true
    let rate = VideoExporter.bitRate * Double(width * height) / Double(1080 * 1920)
    input = AVAssetWriterInput(
      mediaType: .video,
      outputSettings: [
        AVVideoCodecKey: AVVideoCodecType.h264,
        AVVideoWidthKey: width,
        AVVideoHeightKey: height,
        AVVideoColorPropertiesKey: [
          AVVideoColorPrimariesKey: AVVideoColorPrimaries_ITU_R_709_2,
          AVVideoTransferFunctionKey: AVVideoTransferFunction_ITU_R_709_2,
          AVVideoYCbCrMatrixKey: AVVideoYCbCrMatrix_ITU_R_709_2,
        ],
        AVVideoCompressionPropertiesKey: [
          AVVideoAverageBitRateKey: Int(rate),
          AVVideoProfileLevelKey: AVVideoProfileLevelH264HighAutoLevel,
          AVVideoExpectedSourceFrameRateKey: Int(VideoExporter.frameRate),
        ],
      ])
    input.expectsMediaDataInRealTime = false
    adaptor = AVAssetWriterInputPixelBufferAdaptor(
      assetWriterInput: input,
      sourcePixelBufferAttributes: [
        kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
        kCVPixelBufferWidthKey as String: width,
        kCVPixelBufferHeightKey as String: height,
        kCVPixelBufferIOSurfacePropertiesKey as String: [String: Any](),
      ])
    writer.add(input)
    guard writer.startWriting() else { throw writer.error ?? VideoExportError.failed }
    writer.startSession(atSourceTime: .zero)
  }

  /// Blocks until the encoder has taken the frame.
  func add(rgba: Data) throws {
    guard rgba.count == width * height * 4, let pool = adaptor.pixelBufferPool else {
      throw writer.error ?? VideoExportError.failed
    }
    var made: CVPixelBuffer?
    CVPixelBufferPoolCreatePixelBuffer(nil, pool, &made)
    guard let buffer = made else { throw VideoExportError.failed }
    // What the numbers mean, so the encoder converts them to Rec. 709.
    if let space = CGColorSpace(name: CGColorSpace.sRGB) {
      CVBufferSetAttachment(buffer, kCVImageBufferCGColorSpaceKey, space, .shouldPropagate)
    }
    CVBufferSetAttachment(
      buffer, kCVImageBufferColorPrimariesKey, kCVImageBufferColorPrimaries_ITU_R_709_2,
      .shouldPropagate)
    CVBufferSetAttachment(
      buffer, kCVImageBufferTransferFunctionKey, kCVImageBufferTransferFunction_sRGB,
      .shouldPropagate)
    CVPixelBufferLockBaseAddress(buffer, [])
    rgba.withUnsafeBytes { bytes in
      var from = vImage_Buffer(
        data: UnsafeMutableRawPointer(mutating: bytes.baseAddress!),
        height: vImagePixelCount(height), width: vImagePixelCount(width), rowBytes: width * 4)
      var to = vImage_Buffer(
        data: CVPixelBufferGetBaseAddress(buffer)!,
        height: vImagePixelCount(height), width: vImagePixelCount(width),
        rowBytes: CVPixelBufferGetBytesPerRow(buffer))
      vImagePermuteChannels_ARGB8888(&from, &to, [2, 1, 0, 3], vImage_Flags(kvImageNoFlags))
    }
    CVPixelBufferUnlockBaseAddress(buffer, [])
    while !input.isReadyForMoreMediaData {
      guard writer.status == .writing else { throw writer.error ?? VideoExportError.failed }
      usleep(2000)
    }
    let time = CMTime(value: count, timescale: VideoExporter.frameRate)
    guard adaptor.append(buffer, withPresentationTime: time) else {
      throw writer.error ?? VideoExportError.failed
    }
    count += 1
  }

  func finish() throws {
    input.markAsFinished()
    writer.endSession(atSourceTime: CMTime(value: count, timescale: VideoExporter.frameRate))
    let done = DispatchSemaphore(value: 0)
    writer.finishWriting { done.signal() }
    done.wait()
    guard writer.status == .completed else { throw writer.error ?? VideoExportError.failed }
  }

  /// Stops and deletes the unfinished file.
  func cancel() {
    if writer.status == .writing { writer.cancelWriting() }
    if writer.status != .completed { try? FileManager.default.removeItem(at: writer.outputURL) }
  }
}

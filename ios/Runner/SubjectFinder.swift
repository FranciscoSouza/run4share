import CoreImage
import Foundation
import Vision

/// Finds who or what stands out in a picture, with Apple's Vision on the
/// phone (Depth). Answers lib/features/depth/subject_segmenter.dart;
/// Android's twin is SubjectFinder.kt.
enum SubjectFinder {
  /// Less of the picture than this is noise, not a subject.
  static let least = 0.003

  /// How much each pixel of [rgba] belongs to a subject (0–255), row by
  /// row; nil when there's none. Every subject counts: group photos.
  static func find(rgba: Data, width: Int, height: Int) throws -> Data? {
    guard rgba.count == width * height * 4,
      let provider = CGDataProvider(data: rgba as CFData),
      let image = CGImage(
        width: width, height: height, bitsPerComponent: 8, bitsPerPixel: 32,
        bytesPerRow: width * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!,
        bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.noneSkipLast.rawValue),
        provider: provider, decode: nil, shouldInterpolate: false, intent: .defaultIntent)
    else { throw CocoaError(.coderInvalidValue) }

    let handler = VNImageRequestHandler(cgImage: image)
    let mask: CVPixelBuffer
    if #available(iOS 17.0, macOS 14.0, *) {
      // People, shoes, a bike: whatever stands in front.
      let request = VNGenerateForegroundInstanceMaskRequest()
      try handler.perform([request])
      guard let found = request.results?.first, !found.allInstances.isEmpty else { return nil }
      mask = try found.generateScaledMaskForImage(forInstances: found.allInstances, from: handler)
    } else {
      // iOS 15 and 16 know people only.
      let request = VNGeneratePersonSegmentationRequest()
      request.qualityLevel = .accurate
      request.outputPixelFormat = kCVPixelFormatType_OneComponent8
      try handler.perform([request])
      guard let found = request.results?.first else { return nil }
      mask = found.pixelBuffer
    }
    return bytes(mask, width: width, height: height)
  }

  /// [mask] at the picture's size; nil when it's as good as empty.
  private static func bytes(_ mask: CVPixelBuffer, width: Int, height: Int) -> Data? {
    let found = CIImage(cvPixelBuffer: mask, options: [.colorSpace: NSNull()])
    let scaled = found.clampedToExtent().transformed(
      by: CGAffineTransform(
        scaleX: Double(width) / found.extent.width, y: Double(height) / found.extent.height))
    var out = Data(count: width * height)
    let context = CIContext(options: [.workingColorSpace: NSNull()])
    out.withUnsafeMutableBytes { buffer in
      context.render(
        scaled, toBitmap: buffer.baseAddress!, rowBytes: width,
        bounds: CGRect(x: 0, y: 0, width: width, height: height), format: .R8, colorSpace: nil)
    }
    let covered = out.reduce(0) { $0 + Int($1) }
    return Double(covered) / 255 < Double(width * height) * least ? nil : out
  }
}

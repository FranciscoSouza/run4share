import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

// For each picture: how long the cut-out takes, and a PNG with the subject
// on magenta.
let out = URL(fileURLWithPath: CommandLine.arguments[1])
for path in CommandLine.arguments.dropFirst(2) {
  let url = URL(fileURLWithPath: path)
  guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
    let photo = CGImageSourceCreateImageAtIndex(source, 0, nil)
  else { print("\(path): unreadable"); continue }
  let width = 1080
  let height = width * photo.height / photo.width
  var rgba = Data(count: width * height * 4)
  rgba.withUnsafeMutableBytes { b in
    CGContext(
      data: b.baseAddress, width: width, height: height, bitsPerComponent: 8,
      bytesPerRow: width * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!,
      bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
      .draw(photo, in: CGRect(x: 0, y: 0, width: width, height: height))
  }
  let start = Date()
  let mask = try SubjectFinder.find(rgba: rgba, width: width, height: height)
  let took = String(format: "%.2f s", Date().timeIntervalSince(start))
  guard let mask else { print("\(url.lastPathComponent): nothing found, \(took)"); continue }
  for i in 0..<(width * height) {
    let a = Int(mask[i])
    for (c, back) in [255, 0, 255].enumerated() {
      rgba[i * 4 + c] = UInt8((Int(rgba[i * 4 + c]) * a + back * (255 - a)) / 255)
    }
  }
  let cut = rgba.withUnsafeMutableBytes { b in
    CGContext(
      data: b.baseAddress, width: width, height: height, bitsPerComponent: 8,
      bytesPerRow: width * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!,
      bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!.makeImage()!
  }
  let file = out.appendingPathComponent(
    url.deletingPathExtension().lastPathComponent + "-cut.png")
  let png = CGImageDestinationCreateWithURL(
    file as CFURL, UTType.png.identifier as CFString, 1, nil)!
  CGImageDestinationAddImage(png, cut, nil)
  CGImageDestinationFinalize(png)
  print("\(url.lastPathComponent): found, \(took)")
}

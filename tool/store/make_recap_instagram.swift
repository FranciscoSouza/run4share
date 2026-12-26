// The Instagram post and reel for 2.7.0 (the recap), cut from a screen
// recording of the app, in the look of the earlier sets:
//   swiftc -O tool/store/make_recap_instagram.swift -o build/recap_insta
//   build/recap_insta <recording.mp4> <repo> <out dir> [posts|reel]
// Only the recap's own picture (or the screen below the status bar) is taken
// from the recording. Times are seconds in that recording. No sound: a track
// is added in Instagram.
import AVFoundation
import AppKit

let args = CommandLine.arguments
let repo = args[2], out = args[3], only = args.count > 4 ? args[4] : "both"
let asset = AVURLAsset(url: URL(fileURLWithPath: args[1]))
let frames = AVAssetImageGenerator(asset: asset)
frames.appliesPreferredTrackTransform = true
frames.requestedTimeToleranceBefore = .zero
frames.requestedTimeToleranceAfter = .zero
let srgb = CGColorSpace(name: CGColorSpace.sRGB)!
for f in ["BarlowCondensed-ExtraBoldItalic", "Inter-Medium"] {
  CTFontManagerRegisterFontsForURL(
    URL(fileURLWithPath: "\(repo)/assets/fonts/\(f).ttf") as CFURL, .process, nil)
}
func font(_ file: String, _ size: CGFloat) -> CTFont {
  let d = CTFontManagerCreateFontDescriptorsFromURL(
    URL(fileURLWithPath: "\(repo)/assets/fonts/\(file).ttf") as CFURL) as! [CTFontDescriptor]
  return CTFontCreateWithFontDescriptor(d[0], size, nil)
}
let icon = NSBitmapImageRep(
  data: try! Data(contentsOf: URL(fileURLWithPath: "\(repo)/assets/icon/icon.png")))!.cgImage!

func rgb(_ v: Int, _ a: CGFloat = 1) -> CGColor {
  CGColor(colorSpace: srgb, components: [
    CGFloat(v >> 16 & 255) / 255, CGFloat(v >> 8 & 255) / 255, CGFloat(v & 255) / 255, a])!
}
func span(_ t: Double, _ a: Double, _ b: Double) -> CGFloat { CGFloat(min(max((t - a) / (b - a), 0), 1)) }
func ease(_ x: CGFloat) -> CGFloat { 1 - pow(1 - x, 3) }

/// The recap's picture, and the app's screen under the status bar.
let picture = CGRect(x: 108, y: 340, width: 910, height: 1618)
let screen = CGRect(x: 0, y: 165, width: 1126, height: 2165)
func grab(_ t: Double, _ part: CGRect = picture) -> CGImage {
  try! frames.copyCGImage(at: CMTime(seconds: t, preferredTimescale: 6000), actualTime: nil)
    .cropping(to: part)!
}

/// A canvas with its origin at the top left.
final class Board {
  let c: CGContext, w: CGFloat = 1080, h: CGFloat
  init(_ height: Int, _ data: UnsafeMutableRawPointer? = nil, _ row: Int = 0) {
    h = CGFloat(height)
    c = CGContext(
      data: data, width: 1080, height: height, bitsPerComponent: 8, bytesPerRow: row, space: srgb,
      bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue)!
    c.interpolationQuality = .high
  }
  func glow(_ colour: Int) {
    c.setFillColor(rgb(0x060A12)); c.fill(CGRect(x: 0, y: 0, width: w, height: h))
    let g = CGGradient(colorsSpace: srgb, colors: [rgb(colour), rgb(0x060A12)] as CFArray, locations: [0, 1])!
    let at = CGPoint(x: w / 2, y: h * 0.38)
    c.drawRadialGradient(g, startCenter: at, startRadius: 0, endCenter: at, endRadius: h * 0.55, options: [])
  }
  func text(_ s: String, top: CGFloat, size: CGFloat, bright: Bool = false, alpha: CGFloat = 1, inter: Bool = false) {
    func line(_ z: CGFloat) -> CTLine {
      CTLineCreateWithAttributedString(NSAttributedString(string: s, attributes: [
        .init(kCTFontAttributeName as String): font(inter ? "Inter-Medium" : "BarlowCondensed-ExtraBoldItalic", z),
        .init(kCTForegroundColorAttributeName as String): rgb(0xFFFFFF)]))
    }
    var z = size, l = line(z)
    let wide = CTLineGetTypographicBounds(l, nil, nil, nil)
    if wide > 960 { z *= 960 / wide; l = line(z) }
    let width = CGFloat(CTLineGetTypographicBounds(l, nil, nil, nil))
    let x = (w - width) / 2, base = h - top - size * 0.86
    c.saveGState(); c.setAlpha(alpha); c.textPosition = CGPoint(x: x, y: base)
    if bright {
      c.setTextDrawingMode(.clip); CTLineDraw(l, c)
      let g = CGGradient(colorsSpace: srgb, colors: [rgb(0xC6FF4D), rgb(0x54E3C2), rgb(0x3FB8FF)] as CFArray, locations: [0, 0.55, 1])!
      c.drawLinearGradient(g, start: CGPoint(x: x, y: 0), end: CGPoint(x: x + width, y: 0), options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
    } else { c.setTextDrawingMode(.fill); CTLineDraw(l, c) }
    c.restoreGState()
  }
  func headline(_ a: String, _ b: String, top: CGFloat, size: CGFloat, t: Double = 9, brightFirst: Bool = false) {
    let p = ease(span(t, 0, 0.3)), q = ease(span(t, 0.08, 0.4))
    text(a, top: top + 40 * (1 - p), size: size, bright: brightFirst, alpha: p)
    text(b, top: top + size + 40 * (1 - q), size: size, bright: !brightFirst, alpha: q)
  }
  func card(_ image: CGImage, x: CGFloat, y: CGFloat, width: CGFloat, turn: CGFloat = 0, alpha: CGFloat = 1) {
    let tall = width * CGFloat(image.height) / CGFloat(image.width)
    let box = CGRect(x: -width / 2, y: -tall / 2, width: width, height: tall)
    let r = width * 0.07, edge = max(6, width * 0.018)
    c.saveGState(); c.setAlpha(alpha); c.translateBy(x: x, y: h - y); c.rotate(by: -turn)
    c.saveGState()
    c.setShadow(offset: CGSize(width: 0, height: -24), blur: 60, color: rgb(0, 0.65))
    c.setFillColor(rgb(0x0B0D11))
    c.addPath(CGPath(roundedRect: box.insetBy(dx: -edge, dy: -edge), cornerWidth: r + edge, cornerHeight: r + edge, transform: nil))
    c.fillPath(); c.restoreGState()
    c.addPath(CGPath(roundedRect: box, cornerWidth: r, cornerHeight: r, transform: nil)); c.clip()
    c.draw(image, in: box); c.restoreGState()
  }
  func mark(y: CGFloat, side: CGFloat) {
    let box = CGRect(x: (w - side) / 2, y: h - y - side / 2, width: side, height: side)
    c.saveGState()
    c.addPath(CGPath(roundedRect: box, cornerWidth: side * 0.22, cornerHeight: side * 0.22, transform: nil)); c.clip()
    c.draw(icon, in: box); c.restoreGState()
  }
  func save(_ name: String) {
    let rep = NSBitmapImageRep(cgImage: c.makeImage()!)
    try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: "\(out)/\(name)"))
  }
}

let amber = 0x8A5A16, violet = 0x3A1F8F, green = 0x0F6A58, plum = 0x7A1F4A, blue = 0x0F4E8A

// ------------------------------------------------------------------ the post
func posts() {
  let mid: CGFloat = 860
  func slide(_ n: Int, _ colour: Int, _ a: String, _ b: String, _ draw: (Board) -> Void) {
    let s = Board(1350); s.glow(colour); draw(s)
    s.headline(a, b, top: 60, size: 150)
    s.save("post-\(n).png")
  }
  slide(1, amber, "YOUR 2026,", "IN 10 SECONDS!") {
    $0.card(grab(11.4), x: 235, y: mid + 40, width: 330, turn: -0.1)
    $0.card(grab(38.6), x: 845, y: mid + 40, width: 330, turn: 0.1)
    $0.card(grab(84.9), x: 540, y: mid + 10, width: 470)
  }
  slide(2, plum, "EVERY WORKOUT,", "ONE VIDEO!") {
    for (i, t) in [79.5, 82.0, 87.0].enumerated() {
      $0.card(grab(t), x: 195 + CGFloat(i) * 345, y: mid + 60 - CGFloat(i) * 40, width: 315)
    }
  }
  slide(3, violet, "6 STYLES,", "PICK YOURS!") {
    for (i, t) in [11.4, 76.9, 82.5, 38.6, 102.0, 122.0].enumerated() {
      $0.card(grab(t), x: 540 + CGFloat(i % 3 - 1) * 320, y: 625 + CGFloat(i / 3) * 460, width: 238)
    }
  }
  slide(4, blue, "YOUR YEAR", "IN NUMBERS!") {
    $0.card(grab(104.3), x: 235, y: mid + 40, width: 340, turn: -0.08)
    $0.card(grab(106.5), x: 845, y: mid + 40, width: 340, turn: 0.08)
    $0.card(grab(102.0), x: 540, y: mid + 10, width: 430)
  }
  slide(5, green, "YOUR MONTH", "IS FREE!") {
    $0.card(grab(12.1, screen), x: 540, y: mid + 10, width: 480)
  }
  let s = Board(1350); s.glow(violet); s.mark(y: 430, side: 280)
  s.headline("UPDATE", "NOW!", top: 630, size: 180, brightFirst: true)
  s.text("App Store · Google Play", top: 1050, size: 42, inter: true)
  s.save("post-6.png")
}

// ------------------------------------------------------------------ the reel
/// Cuts fall on half seconds, so a 120 bpm track lands on them.
let cuts: [(String, Double, Double, Int)] = [ // style, time, speed, glow
  ("CALENDAR", 9.4, 2, green), ("MONTHS", 74.5, 2.5, amber), ("FLY-THROUGH", 25.5, 2, green),
  ("BLOOM", 37.9, 1, violet), ("REPORT", 101.6, 1, amber), ("FLASHBACK", 121.4, 2, amber),
]
let reelSeconds = 16.0
func reel(_ s: Board, _ t: Double) {
  let y: CGFloat = 1130, wide: CGFloat = 640, top: CGFloat = 215, size: CGFloat = 145
  func pop(_ x: Double) -> CGFloat { 0.94 + 0.06 * ease(span(x, 0, 0.25)) }
  switch t {
  case ..<4:
    s.glow(amber)
    s.card(grab(min(79.05 + t * 2, 87.0)), x: 540, y: y, width: wide)
    s.headline("YOUR 2026,", "IN 10 SECONDS!", top: top, size: size, t: t + 0.4)
  case ..<6.5:
    let u = t - 4; s.glow(plum)
    s.card(grab(min(69.8 + u * 3, 77.0)), x: 540, y: y, width: wide * pop(u))
    s.headline("EVERY WORKOUT,", "ONE VIDEO!", top: top, size: size, t: u)
  case ..<11:
    let u = t - 6.5, i = min(Int(u / 0.75), 5), v = u - Double(i) * 0.75, (name, at, speed, colour) = cuts[i]
    s.glow(colour)
    s.card(grab(at + v * speed), x: 540, y: y, width: wide * pop(v))
    s.text("6 STYLES", top: top, size: size, alpha: ease(span(u, 0, 0.3)))
    s.text(name, top: top + size, size: size, bright: true, alpha: 0.4 + 0.6 * ease(span(v, 0, 0.15)))
  case ..<13.5:
    let u = t - 11; s.glow(green)
    s.card(grab(4.6 + u * 2.9), x: 540, y: y, width: wide * pop(u))
    s.headline("YOUR MONTH", "IS FREE!", top: top, size: size, t: u)
  default:
    let u = t - 13.5; s.glow(violet)
    s.mark(y: 700, side: 280 * (0.8 + 0.2 * ease(span(u, 0, 0.35))))
    s.headline("UPDATE", "NOW!", top: 900, size: 180, t: u, brightFirst: true)
    s.text("App Store · Google Play", top: 1320, size: 44, alpha: ease(span(u, 0.3, 0.6)), inter: true)
  }
}
func makeReel() {
  let url = URL(fileURLWithPath: "\(out)/reel-recap.mp4")
  try? FileManager.default.removeItem(at: url)
  let writer = try! AVAssetWriter(outputURL: url, fileType: .mp4)
  writer.shouldOptimizeForNetworkUse = true
  let input = AVAssetWriterInput(mediaType: .video, outputSettings: [
    AVVideoCodecKey: AVVideoCodecType.h264, AVVideoWidthKey: 1080, AVVideoHeightKey: 1920,
    AVVideoColorPropertiesKey: [
      AVVideoColorPrimariesKey: AVVideoColorPrimaries_ITU_R_709_2,
      AVVideoTransferFunctionKey: AVVideoTransferFunction_ITU_R_709_2,
      AVVideoYCbCrMatrixKey: AVVideoYCbCrMatrix_ITU_R_709_2],
    AVVideoCompressionPropertiesKey: [
      AVVideoAverageBitRateKey: 16_000_000, AVVideoProfileLevelKey: AVVideoProfileLevelH264HighAutoLevel]])
  let adaptor = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: input, sourcePixelBufferAttributes: [
    kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
    kCVPixelBufferWidthKey as String: 1080, kCVPixelBufferHeightKey as String: 1920])
  writer.add(input); writer.startWriting(); writer.startSession(atSourceTime: .zero)
  for f in 0..<Int(reelSeconds * 30) {
    autoreleasepool {
      var b: CVPixelBuffer?
      CVPixelBufferPoolCreatePixelBuffer(nil, adaptor.pixelBufferPool!, &b)
      for (k, v) in [
        (kCVImageBufferColorPrimariesKey, kCVImageBufferColorPrimaries_ITU_R_709_2),
        (kCVImageBufferTransferFunctionKey, kCVImageBufferTransferFunction_ITU_R_709_2),
        (kCVImageBufferYCbCrMatrixKey, kCVImageBufferYCbCrMatrix_ITU_R_709_2)] {
        CVBufferSetAttachment(b!, k, v, .shouldPropagate)
      }
      CVPixelBufferLockBaseAddress(b!, [])
      reel(Board(1920, CVPixelBufferGetBaseAddress(b!), CVPixelBufferGetBytesPerRow(b!)), Double(f) / 30)
      CVPixelBufferUnlockBaseAddress(b!, [])
      while !input.isReadyForMoreMediaData { usleep(1000) }
      adaptor.append(b!, withPresentationTime: CMTime(value: Int64(f), timescale: 30))
    }
  }
  input.markAsFinished()
  let done = DispatchSemaphore(value: 0)
  writer.finishWriting { done.signal() }; done.wait()
  if writer.status != .completed { print("failed", writer.error as Any); exit(1) }
}
if only != "reel" { posts() }
if only != "posts" { makeReel() }

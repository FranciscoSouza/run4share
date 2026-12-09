// Makes test clips and runs the iPhone exporter on them, on a Mac.
// See check_export.sh.
import AVFoundation
import AppKit
import CoreImage

struct Clip {
  let name: String
  let width: Int
  let height: Int
  let fps: Int32
  var transform = CGAffineTransform.identity
  var hdr = false
  var sound = true
  var seconds = 18.0
}

let folder = URL(fileURLWithPath: CommandLine.arguments[1])
let space709 = CGColorSpace(name: CGColorSpace.itur_709)!
let spaceHLG = CGColorSpace(name: CGColorSpace.itur_2100_HLG)!
let srgb = CGColorSpace(name: CGColorSpace.sRGB)!

/// Stored pixels: red top left, green top right, blue bottom left, grey
/// bottom right, with a white bar that moves one screen in 6 seconds.
func picture(_ c: Clip, _ t: Double) -> CIImage {
  let w = Double(c.width)
  let h = Double(c.height)
  func box(_ r: Double, _ g: Double, _ b: Double, _ rect: CGRect) -> CIImage {
    CIImage(color: CIColor(red: r, green: g, blue: b, colorSpace: srgb)!).cropped(to: rect)
  }
  let bar = box(1, 1, 1, CGRect(x: (t / 6).truncatingRemainder(dividingBy: 1) * w, y: h * 0.48,
                               width: w * 0.04, height: h * 0.04))
  return bar
    .composited(over: box(0.8, 0.1, 0.1, CGRect(x: 0, y: h / 2, width: w / 2, height: h / 2)))
    .composited(over: box(0.1, 0.7, 0.2, CGRect(x: w / 2, y: h / 2, width: w / 2, height: h / 2)))
    .composited(over: box(0.1, 0.2, 0.8, CGRect(x: 0, y: 0, width: w / 2, height: h / 2)))
    .composited(over: box(0.5, 0.5, 0.5, CGRect(x: w / 2, y: 0, width: w / 2, height: h / 2)))
}

func make(_ c: Clip) throws -> URL {
  let url = folder.appendingPathComponent("in-\(c.name).mov")
  try? FileManager.default.removeItem(at: url)
  let writer = try AVAssetWriter(outputURL: url, fileType: .mov)
  var settings: [String: Any] = [
    AVVideoCodecKey: c.hdr ? AVVideoCodecType.hevc : AVVideoCodecType.h264,
    AVVideoWidthKey: c.width, AVVideoHeightKey: c.height,
    AVVideoColorPropertiesKey: c.hdr
      ? [AVVideoColorPrimariesKey: AVVideoColorPrimaries_ITU_R_2020,
         AVVideoTransferFunctionKey: AVVideoTransferFunction_ITU_R_2100_HLG,
         AVVideoYCbCrMatrixKey: AVVideoYCbCrMatrix_ITU_R_2020]
      : [AVVideoColorPrimariesKey: AVVideoColorPrimaries_ITU_R_709_2,
         AVVideoTransferFunctionKey: AVVideoTransferFunction_ITU_R_709_2,
         AVVideoYCbCrMatrixKey: AVVideoYCbCrMatrix_ITU_R_709_2],
  ]
  if c.hdr {
    settings[AVVideoCompressionPropertiesKey] = [
      AVVideoProfileLevelKey: "HEVC_Main10_AutoLevel"
    ]
  }
  let input = AVAssetWriterInput(mediaType: .video, outputSettings: settings)
  input.transform = c.transform
  let format = c.hdr ? kCVPixelFormatType_420YpCbCr10BiPlanarVideoRange : kCVPixelFormatType_32BGRA
  let adaptor = AVAssetWriterInputPixelBufferAdaptor(
    assetWriterInput: input,
    sourcePixelBufferAttributes: [
      kCVPixelBufferPixelFormatTypeKey as String: format,
      kCVPixelBufferWidthKey as String: c.width, kCVPixelBufferHeightKey as String: c.height,
    ])
  writer.add(input)
  let audio = AVAssetWriterInput(mediaType: .audio, outputSettings: [
    AVFormatIDKey: kAudioFormatMPEG4AAC, AVSampleRateKey: 48_000,
    AVNumberOfChannelsKey: 1, AVEncoderBitRateKey: 96_000,
  ])
  if c.sound { writer.add(audio) }
  guard writer.startWriting() else { throw writer.error! }
  writer.startSession(atSourceTime: .zero)
  let context = CIContext()
  let group = DispatchGroup()
  group.enter()
  var i: Int64 = 0
  let frames = Int64(c.seconds * Double(c.fps))
  input.requestMediaDataWhenReady(on: DispatchQueue(label: "v")) {
    while input.isReadyForMoreMediaData {
      if i >= frames { input.markAsFinished(); group.leave(); return }
      var buffer: CVPixelBuffer?
      CVPixelBufferPoolCreatePixelBuffer(nil, adaptor.pixelBufferPool!, &buffer)
      if c.hdr {
        CVBufferSetAttachment(buffer!, kCVImageBufferColorPrimariesKey, kCVImageBufferColorPrimaries_ITU_R_2020, .shouldPropagate)
        CVBufferSetAttachment(buffer!, kCVImageBufferTransferFunctionKey, kCVImageBufferTransferFunction_ITU_R_2100_HLG, .shouldPropagate)
        CVBufferSetAttachment(buffer!, kCVImageBufferYCbCrMatrixKey, kCVImageBufferYCbCrMatrix_ITU_R_2020, .shouldPropagate)
      }
      context.render(picture(c, Double(i) / Double(c.fps)), to: buffer!,
                     bounds: CGRect(x: 0, y: 0, width: c.width, height: c.height),
                     colorSpace: c.hdr ? spaceHLG : space709)
      adaptor.append(buffer!, withPresentationTime: CMTime(value: i, timescale: c.fps))
      i += 1
    }
  }
  if c.sound {
    group.enter()
    var asbd = AudioStreamBasicDescription(
      mSampleRate: 48_000, mFormatID: kAudioFormatLinearPCM,
      mFormatFlags: kAudioFormatFlagIsSignedInteger | kAudioFormatFlagIsPacked,
      mBytesPerPacket: 2, mFramesPerPacket: 1, mBytesPerFrame: 2, mChannelsPerFrame: 1,
      mBitsPerChannel: 16, mReserved: 0)
    var desc: CMAudioFormatDescription?
    CMAudioFormatDescriptionCreate(allocator: nil, asbd: &asbd, layoutSize: 0, layout: nil,
      magicCookieSize: 0, magicCookie: nil, extensions: nil, formatDescriptionOut: &desc)
    var n = 0
    let total = Int(c.seconds * 48_000)
    audio.requestMediaDataWhenReady(on: DispatchQueue(label: "a")) {
      while audio.isReadyForMoreMediaData {
        if n >= total { audio.markAsFinished(); group.leave(); return }
        let count = min(4800, total - n)
        let pcm = (0..<count).map { Int16(9000 * sin(2 * .pi * 440 * Double(n + $0) / 48_000)) }
        var block: CMBlockBuffer?
        CMBlockBufferCreateWithMemoryBlock(allocator: nil, memoryBlock: nil, blockLength: count * 2,
          blockAllocator: nil, customBlockSource: nil, offsetToData: 0, dataLength: count * 2,
          flags: kCMBlockBufferAssureMemoryNowFlag, blockBufferOut: &block)
        _ = pcm.withUnsafeBytes { CMBlockBufferReplaceDataBytes(with: $0.baseAddress!, blockBuffer: block!, offsetIntoDestination: 0, dataLength: count * 2) }
        var sample: CMSampleBuffer?
        CMAudioSampleBufferCreateReadyWithPacketDescriptions(allocator: nil, dataBuffer: block!,
          formatDescription: desc!, sampleCount: count,
          presentationTimeStamp: CMTime(value: Int64(n), timescale: 48_000),
          packetDescriptions: nil, sampleBufferOut: &sample)
        audio.append(sample!)
        n += count
      }
    }
  }
  group.wait()
  let s = DispatchSemaphore(value: 0)
  writer.finishWriting { s.signal() }
  s.wait()
  if writer.status != .completed { throw writer.error! }
  return url
}

/// A white "box" in the middle and a half-clear one low down.
func makeOverlay(_ w: Int, _ h: Int) -> URL {
  let url = folder.appendingPathComponent("overlay-\(w)x\(h).png")
  let ctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0,
    space: srgb, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
  ctx.setFillColor(CGColor(srgbRed: 1, green: 0.7, blue: 0, alpha: 1))
  ctx.fill(CGRect(x: w / 10, y: h * 3 / 4, width: w / 5, height: h / 10))
  ctx.setFillColor(CGColor(srgbRed: 0, green: 0, blue: 0, alpha: 0.5))
  ctx.fill(CGRect(x: w * 6 / 10, y: h / 10, width: w / 4, height: h / 10))
  let rep = NSBitmapImageRep(cgImage: ctx.makeImage()!)
  try! rep.representation(using: .png, properties: [:])!.write(to: url)
  return url
}

/// The colours at a few points (x, y from the top left) at [t] seconds.
func colours(_ url: URL, _ t: Double, _ points: [(Double, Double)], save: URL?) throws -> [[Int]] {
  let gen = AVAssetImageGenerator(asset: AVURLAsset(url: url))
  gen.appliesPreferredTrackTransform = true
  gen.requestedTimeToleranceBefore = .zero
  gen.requestedTimeToleranceAfter = CMTime(value: 1, timescale: 15)
  let image = try gen.copyCGImage(at: CMTime(seconds: t, preferredTimescale: 600), actualTime: nil)
  if let save {
    try NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:])!.write(to: save)
  }
  var data = [UInt8](repeating: 0, count: image.width * image.height * 4)
  let ctx = CGContext(data: &data, width: image.width, height: image.height, bitsPerComponent: 8,
    bytesPerRow: image.width * 4, space: srgb, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
  ctx.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
  return points.map { p in
    let i = (Int(p.1 * Double(image.height)) * image.width + Int(p.0 * Double(image.width))) * 4
    return [Int(data[i]), Int(data[i + 1]), Int(data[i + 2])]
  }
}

func quarter(_ h: Int) -> CGAffineTransform {
  // Stored landscape, shown portrait: how iPhones store upright clips.
  CGAffineTransform(a: 0, b: 1, c: -1, d: 0, tx: CGFloat(h), ty: 0)
}

let clips = [
  Clip(name: "portrait", width: 1080, height: 1920, fps: 30),
  Clip(name: "rotated", width: 1920, height: 1080, fps: 30, transform: quarter(1080)),
  Clip(name: "landscape", width: 1920, height: 1080, fps: 30),
  Clip(name: "4k60", width: 3840, height: 2160, fps: 60, transform: quarter(2160)),
  Clip(name: "hdr", width: 1920, height: 1080, fps: 30, transform: quarter(1080), hdr: true),
  Clip(name: "small-silent", width: 480, height: 848, fps: 24, sound: false),
]
for c in clips {
  do {
    let input = try make(c)
    let info = try VideoExporter.info(input)
    let w = info["width"] as! Int, h = info["height"] as! Int
    for (ow, oh) in c.name == "landscape" ? [(1080, 1920), (1080, 1350), (1080, 1080)] : [(1080, 1920)] {
      // The middle of the clip that fills the format.
      let ratio = Double(ow) / Double(oh), source = Double(w) / Double(h)
      let cw = min(1, ratio / source), ch = min(1, source / ratio)
      let out = folder.appendingPathComponent("out-\(c.name)-\(oh).mp4")
      let t0 = Date()
      var last = 0.0
      try VideoExporter().export(
        VideoExportJob(input: input, output: out, overlays: [VideoOverlay(file: makeOverlay(ow, oh), start: 0)], fade: 0, behindClouds: false, width: ow, height: oh,
          start: 1.5, end: 16.5, crop: CGRect(x: (1 - cw) / 2, y: (1 - ch) / 2, width: cw, height: ch),
          sound: true)) { last = $0 }
      let took = Date().timeIntervalSince(t0)
      let result = try VideoExporter.info(out)
      let mb = Double((try FileManager.default.attributesOfItem(atPath: out.path)[.size] as! NSNumber).intValue) / 1e6
      print("\n\(c.name) \(w)x\(h) hdr=\(info["hdr"]!) → \(result) \(String(format: "%.1f MB, %.1f s", mb, took)) progress \(last)")
      let points = [(0.05, 0.05), (0.95, 0.05), (0.05, 0.95), (0.95, 0.95), (0.2, 0.2), (0.72, 0.85)]
      print("  corners TL TR BL BR, overlay amber, overlay shade")
      print("  in ", try colours(input, 4.5, points, save: nil))
      print("  out", try colours(out, 3, points, save: folder.appendingPathComponent("out-\(c.name)-\(oh).png")))
    }
  } catch { print("\(c.name) FAILED: \(error)") }
}

// Counting up: another overlay every second, here one grey step each.
func step(_ i: Int) -> URL {
  let url = folder.appendingPathComponent("step-\(i).png")
  let ctx = CGContext(data: nil, width: 1080, height: 1920, bitsPerComponent: 8, bytesPerRow: 0,
    space: srgb, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
  ctx.setFillColor(CGColor(srgbRed: 0.1 * Double(i + 1), green: 0, blue: 0, alpha: 1))
  ctx.fill(CGRect(x: 0, y: 1440, width: 540, height: 480))
  let rep = NSBitmapImageRep(cgImage: ctx.makeImage()!)
  try! rep.representation(using: .png, properties: [:])!.write(to: url)
  return url
}
do {
  let out = folder.appendingPathComponent("out-steps.mp4")
  let began = Date()
  try VideoExporter().export(
    VideoExportJob(input: folder.appendingPathComponent("in-portrait.mov"), output: out,
      overlays: (0..<8).map { VideoOverlay(file: step($0), start: Double($0)) }, fade: 0,
      behindClouds: false, width: 1080, height: 1920, start: 2.3,
      end: 10.3, crop: CGRect(x: 0, y: 0, width: 1, height: 1), sound: true)) { _ in }
  print("\nsteps in \(Date().timeIntervalSince(began)) s; red goes up by about 26 a second")
  for t in [0, 0.95, 1.02, 1.95, 2.02, 6.5, 7.9] {
    print("  \(t) s", try colours(out, t, [(0.2, 0.1)], save: nil)[0])
  }
} catch { print("steps FAILED: \(error)") }

// Motion: nothing before 1 s, half visible at 1.5 s, all there from 2 s. The
// stickers here cover the whole picture: with clouds, only the clip's moving
// white box comes in front (out-motion-true.png).
do {
  let sheet = folder.appendingPathComponent("sheet.png")
  let ctx = CGContext(data: nil, width: 1080, height: 1920, bitsPerComponent: 8, bytesPerRow: 0,
    space: srgb, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
  ctx.setFillColor(CGColor(srgbRed: 1, green: 0, blue: 1, alpha: 1))
  ctx.fill(CGRect(x: 0, y: 0, width: 1080, height: 1920))
  try NSBitmapImageRep(cgImage: ctx.makeImage()!).representation(using: .png, properties: [:])!
    .write(to: sheet)
  for clouds in [false, true] {
    let out = folder.appendingPathComponent("out-motion-\(clouds).mp4")
    try VideoExporter().export(
      VideoExportJob(input: folder.appendingPathComponent("in-portrait.mov"), output: out,
        overlays: [VideoOverlay(file: sheet, start: 1)], fade: 1, behindClouds: clouds,
        width: 1080, height: 1920, start: 2.3, end: 6.3,
        crop: CGRect(x: 0, y: 0, width: 1, height: 1), sound: true)) { _ in }
    print("\nfade to magenta from 1 s to 2 s, clouds \(clouds): red, green, blue, grey corner")
    for t in [0.5, 0.95, 1.5, 2.1, 3.5] {
      print("  \(t) s", try colours(out, t, [(0.05, 0.05), (0.95, 0.05), (0.05, 0.95), (0.95, 0.95)],
        save: t == 3.5 ? folder.appendingPathComponent("out-motion-\(clouds).png") : nil))
    }
  }
} catch { print("motion FAILED: \(error)") }

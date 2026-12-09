// Packs render_test.dart's raw frames (540 x 960 RGBA, 30 fps) into an MP4:
//   swiftc -O -o encode encode.swift && ./encode frames.rgba scene.mp4
import AVFoundation
import CoreVideo

let w = 540, h = 960
do {
  let raw = URL(fileURLWithPath: CommandLine.arguments[1])
  let out = URL(fileURLWithPath: CommandLine.arguments[2])
  let data = try Data(contentsOf: raw, options: .mappedIfSafe)
  try? FileManager.default.removeItem(at: out)
  let writer = try AVAssetWriter(outputURL: out, fileType: .mp4)
  writer.shouldOptimizeForNetworkUse = true
  let input = AVAssetWriterInput(mediaType: .video, outputSettings: [
    AVVideoCodecKey: AVVideoCodecType.h264, AVVideoWidthKey: w, AVVideoHeightKey: h,
    AVVideoCompressionPropertiesKey: [
      AVVideoAverageBitRateKey: 1_800_000,
      AVVideoProfileLevelKey: AVVideoProfileLevelH264HighAutoLevel,
    ],
  ])
  let adaptor = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: input, sourcePixelBufferAttributes: [
    kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
    kCVPixelBufferWidthKey as String: w, kCVPixelBufferHeightKey as String: h,
  ])
  writer.add(input)
  writer.startWriting()
  writer.startSession(atSourceTime: .zero)
  for f in 0..<(data.count / (w * h * 4)) {
    while !input.isReadyForMoreMediaData { usleep(1000) }
    var buffer: CVPixelBuffer?
    CVPixelBufferPoolCreatePixelBuffer(nil, adaptor.pixelBufferPool!, &buffer)
    CVPixelBufferLockBaseAddress(buffer!, [])
    let to = CVPixelBufferGetBaseAddress(buffer!)!.assumingMemoryBound(to: UInt8.self)
    let stride = CVPixelBufferGetBytesPerRow(buffer!)
    data.withUnsafeBytes { all in
      let from = all.baseAddress!.assumingMemoryBound(to: UInt8.self) + f * w * h * 4
      for y in 0..<h {
        for x in 0..<w {
          let a = from + (y * w + x) * 4, b = to + y * stride + x * 4
          b[0] = a[2]; b[1] = a[1]; b[2] = a[0]; b[3] = 255
        }
      }
    }
    CVPixelBufferUnlockBaseAddress(buffer!, [])
    adaptor.append(buffer!, withPresentationTime: CMTime(value: Int64(f), timescale: 30))
  }
  // The biggest changes from one frame to the next: a scene that jumps.
  data.withUnsafeBytes { all in
    let px = all.baseAddress!.assumingMemoryBound(to: UInt8.self)
    let size = w * h * 4
    var jumps: [(Int, Int)] = []
    for f in 1..<(data.count / size) {
      var sum = 0
      for i in stride(from: 0, to: size, by: 404) {
        sum += abs(Int(px[f * size + i]) - Int(px[(f - 1) * size + i]))
      }
      jumps.append((sum * 404 * 10 / size, f))
    }
    let sorted = jumps.sorted { $0.0 > $1.0 }
    print("  median", sorted[sorted.count / 2].0, "top", sorted.prefix(4).map { "\($0.0)@\($0.1)" })
  }
  input.markAsFinished()
  let done = DispatchSemaphore(value: 0)
  writer.finishWriting { done.signal() }
  done.wait()
  print(out.lastPathComponent, writer.status == .completed ? "ok" : "\(String(describing: writer.error))")
}

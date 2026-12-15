// Reads raw RGBA frames (30 fps) from a file or pipe and writes an MP4:
//   swiftc -O -o encode tool/store/encode.swift && ./encode <in> <out.mp4> <w> <h>
import AVFoundation

let a = CommandLine.arguments, w = Int(a[3])!, h = Int(a[4])!
let input = FileHandle(forReadingAtPath: a[1])!
let out = URL(fileURLWithPath: a[2])
try? FileManager.default.removeItem(at: out)
let writer = try! AVAssetWriter(outputURL: out, fileType: .mp4)
let track = AVAssetWriterInput(mediaType: .video, outputSettings: [
  AVVideoCodecKey: AVVideoCodecType.h264, AVVideoWidthKey: w, AVVideoHeightKey: h,
  AVVideoCompressionPropertiesKey: [AVVideoAverageBitRateKey: 11_000_000,
                                    AVVideoProfileLevelKey: AVVideoProfileLevelH264HighAutoLevel]])
let adaptor = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: track, sourcePixelBufferAttributes: [
  kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
  kCVPixelBufferWidthKey as String: w, kCVPixelBufferHeightKey as String: h])
writer.add(track); writer.startWriting(); writer.startSession(atSourceTime: .zero)
var f: Int64 = 0
while true {
  var frame = Data()
  while frame.count < w * h * 4 {
    guard let part = try! input.read(upToCount: w * h * 4 - frame.count), !part.isEmpty else { break }
    frame.append(part)
  }
  if frame.count < w * h * 4 { break }
  while !track.isReadyForMoreMediaData { usleep(1000) }
  autoreleasepool {
    var b: CVPixelBuffer?
    CVPixelBufferPoolCreatePixelBuffer(nil, adaptor.pixelBufferPool!, &b)
    CVPixelBufferLockBaseAddress(b!, [])
    let to = CVPixelBufferGetBaseAddress(b!)!.assumingMemoryBound(to: UInt8.self), row = CVPixelBufferGetBytesPerRow(b!)
    frame.withUnsafeBytes { p in
      let from = p.bindMemory(to: UInt8.self).baseAddress!
      for y in 0..<h { for x in 0..<w {
        let s = from + (y * w + x) * 4, d = to + y * row + x * 4
        d[0] = s[2]; d[1] = s[1]; d[2] = s[0]; d[3] = 255
      } }
    }
    CVPixelBufferUnlockBaseAddress(b!, [])
    adaptor.append(b!, withPresentationTime: CMTime(value: f, timescale: 30))
  }
  f += 1
}
track.markAsFinished()
let done = DispatchSemaphore(value: 0); writer.finishWriting { done.signal() }; done.wait()
print(f, "frames", writer.status == .completed ? "ok" : "\(String(describing: writer.error))")

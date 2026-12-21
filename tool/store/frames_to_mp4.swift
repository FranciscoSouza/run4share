// Raw RGBA frames on stdin to an H.264 MP4, for the Instagram pieces when
// ffmpeg isn't installed:
//   swiftc -O tool/store/frames_to_mp4.swift -o build/frames_to_mp4
//   ... | build/frames_to_mp4 <width> <height> <fps> <out.mp4>
// Frames are tagged and encoded as Rec. 709 throughout, so the encoder
// converts no colours (as ffmpeg does).
import AVFoundation
import Accelerate

let args = CommandLine.arguments
guard args.count == 5, let width = Int(args[1]), let height = Int(args[2]),
  let fps = Int32(args[3])
else {
  FileHandle.standardError.write("usage: frames_to_mp4 w h fps out.mp4\n".data(using: .utf8)!)
  exit(2)
}
let url = URL(fileURLWithPath: args[4])
try? FileManager.default.removeItem(at: url)

let writer = try AVAssetWriter(outputURL: url, fileType: .mp4)
writer.shouldOptimizeForNetworkUse = true
let colour: [String: Any] = [
  AVVideoColorPrimariesKey: AVVideoColorPrimaries_ITU_R_709_2,
  AVVideoTransferFunctionKey: AVVideoTransferFunction_ITU_R_709_2,
  AVVideoYCbCrMatrixKey: AVVideoYCbCrMatrix_ITU_R_709_2,
]
let input = AVAssetWriterInput(
  mediaType: .video,
  outputSettings: [
    AVVideoCodecKey: AVVideoCodecType.h264,
    AVVideoWidthKey: width,
    AVVideoHeightKey: height,
    AVVideoColorPropertiesKey: colour,
    AVVideoCompressionPropertiesKey: [
      AVVideoAverageBitRateKey: 16_000_000,
      AVVideoProfileLevelKey: AVVideoProfileLevelH264HighAutoLevel,
      AVVideoExpectedSourceFrameRateKey: fps,
    ],
  ])
input.expectsMediaDataInRealTime = false
let adaptor = AVAssetWriterInputPixelBufferAdaptor(
  assetWriterInput: input,
  sourcePixelBufferAttributes: [
    kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
    kCVPixelBufferWidthKey as String: width,
    kCVPixelBufferHeightKey as String: height,
  ])
writer.add(input)
writer.startWriting()
writer.startSession(atSourceTime: .zero)

let frameBytes = width * height * 4
let stdin = FileHandle.standardInput
var frame: Int64 = 0
var pending = Data()
while true {
  while pending.count < frameBytes {
    let chunk = stdin.readData(ofLength: frameBytes - pending.count)
    if chunk.isEmpty { break }
    pending.append(chunk)
  }
  if pending.count < frameBytes { break }
  var buffer: CVPixelBuffer?
  CVPixelBufferPoolCreatePixelBuffer(nil, adaptor.pixelBufferPool!, &buffer)
  let pixels = buffer!
  CVBufferSetAttachment(pixels, kCVImageBufferColorPrimariesKey, kCVImageBufferColorPrimaries_ITU_R_709_2, .shouldPropagate)
  CVBufferSetAttachment(pixels, kCVImageBufferTransferFunctionKey, kCVImageBufferTransferFunction_ITU_R_709_2, .shouldPropagate)
  CVBufferSetAttachment(pixels, kCVImageBufferYCbCrMatrixKey, kCVImageBufferYCbCrMatrix_ITU_R_709_2, .shouldPropagate)
  CVPixelBufferLockBaseAddress(pixels, [])
  pending.withUnsafeMutableBytes { raw in
    var src = vImage_Buffer(
      data: raw.baseAddress, height: vImagePixelCount(height),
      width: vImagePixelCount(width), rowBytes: width * 4)
    var dst = vImage_Buffer(
      data: CVPixelBufferGetBaseAddress(pixels), height: vImagePixelCount(height),
      width: vImagePixelCount(width), rowBytes: CVPixelBufferGetBytesPerRow(pixels))
    // RGBA → BGRA
    vImagePermuteChannels_ARGB8888(&src, &dst, [2, 1, 0, 3], vImage_Flags(kvImageNoFlags))
  }
  CVPixelBufferUnlockBaseAddress(pixels, [])
  while !input.isReadyForMoreMediaData { usleep(1000) }
  adaptor.append(pixels, withPresentationTime: CMTime(value: frame, timescale: fps))
  frame += 1
  pending.removeAll(keepingCapacity: true)
}
input.markAsFinished()
let done = DispatchSemaphore(value: 0)
writer.finishWriting { done.signal() }
done.wait()
if writer.status != .completed {
  FileHandle.standardError.write("failed: \(String(describing: writer.error))\n".data(using: .utf8)!)
  exit(1)
}

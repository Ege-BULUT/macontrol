// swift movie.swift <raw frames> <columns> <rows> <fps> <film.mp4> <film.gif> <poster.png>
// Turns movie.mjs's frames into a film for the site, a GIF for the README (every third frame) and a still.
import AVFoundation
import ImageIO
import UniformTypeIdentifiers

let arguments = CommandLine.arguments
let raw = try Data(contentsOf: URL(fileURLWithPath: arguments[1]), options: .alwaysMapped)
let columns = Int(arguments[2])!, rows = Int(arguments[3])!, fps = Int(arguments[4])!
let urls = arguments[5...7].map { URL(fileURLWithPath: $0) }
let frameBytes = columns * rows * 4, count = raw.count / frameBytes
let colors = CGColorSpace(name: CGColorSpace.sRGB)!

/// A frame with every dot drawn `scale` pixels wide, so that no browser blurs it.
func image(_ index: Int, scale: Int) -> CGImage {
    let bytes = raw.subdata(in: index * frameBytes..<(index + 1) * frameBytes)
    let small = CGImage(width: columns, height: rows, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: columns * 4, space: colors,
                        bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.noneSkipLast.rawValue), provider: CGDataProvider(data: bytes as CFData)!,
                        decode: nil, shouldInterpolate: false, intent: .defaultIntent)!
    let context = CGContext(data: nil, width: columns * scale, height: rows * scale, bitsPerComponent: 8, bytesPerRow: 0, space: colors,
                            bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
    context.interpolationQuality = .none
    context.draw(small, in: CGRect(x: 0, y: 0, width: columns * scale, height: rows * scale))
    return context.makeImage()!
}

try? FileManager.default.removeItem(at: urls[0])
let writer = try AVAssetWriter(outputURL: urls[0], fileType: .mp4)
let size = (width: columns * 3, height: rows * 3)
let input = AVAssetWriterInput(mediaType: .video, outputSettings: [
    AVVideoCodecKey: AVVideoCodecType.h264, AVVideoWidthKey: size.width, AVVideoHeightKey: size.height,
    AVVideoCompressionPropertiesKey: [AVVideoAverageBitRateKey: 1_300_000, AVVideoProfileLevelKey: AVVideoProfileLevelH264HighAutoLevel],
])
input.expectsMediaDataInRealTime = false
let adaptor = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: input, sourcePixelBufferAttributes: [
    kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
    kCVPixelBufferWidthKey as String: size.width, kCVPixelBufferHeightKey as String: size.height,
])
writer.shouldOptimizeForNetworkUse = true
writer.add(input)
guard writer.startWriting() else { fatalError("\(String(describing: writer.error))") }
writer.startSession(atSourceTime: .zero)
for index in 0..<count {
    while !input.isReadyForMoreMediaData { usleep(2000) }
    var buffer: CVPixelBuffer?
    CVPixelBufferPoolCreatePixelBuffer(nil, adaptor.pixelBufferPool!, &buffer)
    CVPixelBufferLockBaseAddress(buffer!, [])
    CGContext(data: CVPixelBufferGetBaseAddress(buffer!), width: size.width, height: size.height, bitsPerComponent: 8,
              bytesPerRow: CVPixelBufferGetBytesPerRow(buffer!), space: colors,
              bitmapInfo: CGImageAlphaInfo.noneSkipFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue)!
        .draw(image(index, scale: 3), in: CGRect(x: 0, y: 0, width: size.width, height: size.height))
    CVPixelBufferUnlockBaseAddress(buffer!, [])
    adaptor.append(buffer!, withPresentationTime: CMTime(value: Int64(index), timescale: Int32(fps)))
}
input.markAsFinished()
await writer.finishWriting()
guard writer.status == .completed else { fatalError("\(String(describing: writer.error))") }

let gif = CGImageDestinationCreateWithURL(urls[1] as CFURL, UTType.gif.identifier as CFString, (count + 2) / 3, nil)!
CGImageDestinationSetProperties(gif, [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFLoopCount: 0]] as CFDictionary)
for index in stride(from: 0, to: count, by: 3) {
    CGImageDestinationAddImage(gif, image(index, scale: 2), [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFUnclampedDelayTime: 3 / Double(fps)]] as CFDictionary)
}
guard CGImageDestinationFinalize(gif) else { fatalError("no GIF") }

let still = CGImageDestinationCreateWithURL(urls[2] as CFURL, UTType.png.identifier as CFString, 1, nil)!
CGImageDestinationAddImage(still, image(0, scale: 3), nil)
guard CGImageDestinationFinalize(still) else { fatalError("no still") }

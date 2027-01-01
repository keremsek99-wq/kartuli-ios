import AVFoundation
import UIKit

/// Turns a name card into files to share. Everything happens on the device; the files live in the temporary folder.
enum NameCardExport {
    static let framesPerSecond: Int32 = 30

    enum Failure: Error { case writer }

    /// One folder per card, so a card that is still being cancelled cannot touch the next one's files. What earlier
    /// cards left behind goes when a new card starts.
    private static func file(_ name: String, for scene: NameCardScene) throws -> URL {
        let files = FileManager.default
        let all = files.temporaryDirectory.appendingPathComponent("name-card", isDirectory: true)
        let folder = all.appendingPathComponent(scene.id.uuidString, isDirectory: true)
        if !files.fileExists(atPath: folder.path) {
            try? files.removeItem(at: all)
            try files.createDirectory(at: folder, withIntermediateDirectories: true)
        }
        let url = folder.appendingPathComponent(name)
        try? FileManager.default.removeItem(at: url)
        return url
    }

    /// The finished card, as a 1080 x 1920 PNG.
    static func image(_ scene: NameCardScene) throws -> URL {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        format.preferredRange = .standard
        let data = UIGraphicsImageRenderer(size: NameCardScene.size, format: format).pngData { context in
            scene.draw(in: context.cgContext, at: scene.duration)
        }
        let url = try file("kvi-name-card.png", for: scene)
        try data.write(to: url)
        return url
    }

    /// The whole animation as a silent 1080 x 1920 H.264 MP4. `progress` is called off the main thread, 0 to 1.
    static func video(_ scene: NameCardScene, progress: @escaping @Sendable (Double) -> Void) async throws -> URL {
        let url = try file("kvi-name-card.mp4", for: scene)
        let writer = try AVAssetWriter(outputURL: url, fileType: .mp4)
        let width = Int(NameCardScene.size.width), height = Int(NameCardScene.size.height)
        let input = AVAssetWriterInput(mediaType: .video, outputSettings: [
            AVVideoCodecKey: AVVideoCodecType.h264,
            AVVideoWidthKey: width,
            AVVideoHeightKey: height,
            AVVideoCompressionPropertiesKey: [
                AVVideoAverageBitRateKey: 10_000_000,
                AVVideoProfileLevelKey: AVVideoProfileLevelH264HighAutoLevel,
            ],
            AVVideoColorPropertiesKey: [
                AVVideoColorPrimariesKey: AVVideoColorPrimaries_ITU_R_709_2,
                AVVideoTransferFunctionKey: AVVideoTransferFunction_ITU_R_709_2,
                AVVideoYCbCrMatrixKey: AVVideoYCbCrMatrix_ITU_R_709_2,
            ],
        ])
        input.expectsMediaDataInRealTime = false
        let adaptor = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: input, sourcePixelBufferAttributes: [
            kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
            kCVPixelBufferWidthKey as String: width,
            kCVPixelBufferHeightKey as String: height,
        ])
        guard writer.canAdd(input) else { throw Failure.writer }
        writer.add(input)
        guard writer.startWriting() else { throw writer.error ?? Failure.writer }
        writer.startSession(atSourceTime: .zero)

        let frames = Int((scene.duration * Double(framesPerSecond)).rounded())
        do {
            for frame in 0..<frames {
                try Task.checkCancellation()
                while !input.isReadyForMoreMediaData {
                    guard writer.status == .writing else { throw writer.error ?? Failure.writer }
                    try await Task.sleep(for: .milliseconds(4))
                }
                try autoreleasepool {
                    let buffer = try pixelBuffer(scene, at: Double(frame) / Double(framesPerSecond), pool: adaptor.pixelBufferPool)
                    guard adaptor.append(buffer, withPresentationTime: CMTime(value: CMTimeValue(frame), timescale: framesPerSecond)) else {
                        throw writer.error ?? Failure.writer
                    }
                }
                if frame % 6 == 0 { progress(Double(frame) / Double(frames)) }
            }
        } catch {
            writer.cancelWriting()
            throw error
        }
        input.markAsFinished()
        writer.endSession(atSourceTime: CMTime(value: CMTimeValue(frames), timescale: framesPerSecond))
        await writer.finishWriting()
        guard writer.status == .completed else { throw writer.error ?? Failure.writer }
        progress(1)
        return url
    }

    private static func pixelBuffer(_ scene: NameCardScene, at time: Double, pool: CVPixelBufferPool?) throws -> CVPixelBuffer {
        guard let pool else { throw Failure.writer }
        var made: CVPixelBuffer?
        CVPixelBufferPoolCreatePixelBuffer(nil, pool, &made)
        guard let buffer = made else { throw Failure.writer }
        CVPixelBufferLockBaseAddress(buffer, [])
        defer { CVPixelBufferUnlockBaseAddress(buffer, []) }
        guard let space = CGColorSpace(name: CGColorSpace.sRGB),
              let context = CGContext(
                data: CVPixelBufferGetBaseAddress(buffer),
                width: CVPixelBufferGetWidth(buffer),
                height: CVPixelBufferGetHeight(buffer),
                bitsPerComponent: 8,
                bytesPerRow: CVPixelBufferGetBytesPerRow(buffer),
                space: space,
                bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue
              ) else { throw Failure.writer }
        // Core Graphics counts from the bottom left; the card is drawn from the top left.
        context.translateBy(x: 0, y: NameCardScene.size.height)
        context.scaleBy(x: 1, y: -1)
        scene.draw(in: context, at: time)
        return buffer
    }
}

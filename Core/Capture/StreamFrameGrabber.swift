import CoreMedia
@preconcurrency import ScreenCaptureKit
import VideoToolbox

/// Fallback macOS 13: jalankan `SCStream`, ambil satu frame utuh, lalu hentikan.
/// Sekali pakai: satu instance untuk satu frame.
final class StreamFrameGrabber: NSObject, SCStreamOutput, SCStreamDelegate, @unchecked Sendable {
    private let queue = DispatchQueue(label: "com.redactsnap.app.frame")
    /// Hanya diakses di `queue`.
    private var continuation: CheckedContinuation<CGImage, Error>?

    func grab(filter: SCContentFilter, configuration: SCStreamConfiguration) async throws -> CGImage {
        let stream = SCStream(filter: filter, configuration: configuration, delegate: self)
        try stream.addStreamOutput(self, type: .screen, sampleHandlerQueue: queue)

        let result: Result<CGImage, Error>
        do {
            let image: CGImage = try await withCheckedThrowingContinuation { continuation in
                queue.async {
                    self.continuation = continuation
                    stream.startCapture { error in
                        if let error {
                            self.queue.async { self.finish(.failure(error)) }
                        }
                    }
                    self.queue.asyncAfter(deadline: .now() + 3) {
                        self.finish(.failure(CaptureError.noFrame))
                    }
                }
            }
            result = .success(image)
        } catch {
            result = .failure(error)
        }
        try? await stream.stopCapture()
        return try result.get()
    }

    func stream(_ stream: SCStream, didOutputSampleBuffer sampleBuffer: CMSampleBuffer, of type: SCStreamOutputType) {
        guard type == .screen, continuation != nil, isComplete(sampleBuffer),
              let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
        var image: CGImage?
        VTCreateCGImageFromCVPixelBuffer(pixelBuffer, options: nil, imageOut: &image)
        if let image {
            finish(.success(image))
        }
    }

    func stream(_ stream: SCStream, didStopWithError error: Error) {
        queue.async { self.finish(.failure(error)) }
    }

    /// Frame idle/blank tidak berisi piksel baru.
    private func isComplete(_ sampleBuffer: CMSampleBuffer) -> Bool {
        let attachments = CMSampleBufferGetSampleAttachmentsArray(sampleBuffer, createIfNecessary: false)
        guard let info = (attachments as? [[SCStreamFrameInfo: Any]])?.first,
              let rawStatus = info[.status] as? Int else { return false }
        return SCFrameStatus(rawValue: rawStatus) == .complete
    }

    private func finish(_ result: Result<CGImage, Error>) {
        continuation?.resume(with: result)
        continuation = nil
    }
}

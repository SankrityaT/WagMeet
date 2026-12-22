import CoreImage.CIFilterBuiltins
import SwiftUI
import VisionKit

struct QRCode: View {
    let text: String
    @State private var image: UIImage?

    var body: some View {
        Group {
            if let image {
                Image(uiImage: image).interpolation(.none).resizable().scaledToFit()
            } else {
                Color.clear
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .task(id: text) { image = Self.draw(text) }
    }

    private static func draw(_ text: String) -> UIImage? {
        let filter = CIFilter.qrCodeGenerator()
        filter.message = Data(text.utf8)
        filter.correctionLevel = "L"
        guard let output = filter.outputImage, let picture = CIContext().createCGImage(output, from: output.extent) else { return nil }
        return UIImage(cgImage: picture)
    }
}

/// The camera, looking for one thing only. Nothing is recorded or kept.
struct TagCamera: UIViewControllerRepresentable {
    let found: (String) -> Void

    static var isPossible: Bool { DataScannerViewController.isSupported }

    func makeCoordinator() -> Coordinator { Coordinator(found: found) }

    func makeUIViewController(context: Context) -> DataScannerViewController {
        let camera = DataScannerViewController(recognizedDataTypes: [.barcode(symbologies: [.qr])], qualityLevel: .balanced,
                                               recognizesMultipleItems: false, isHighFrameRateTrackingEnabled: false, isHighlightingEnabled: true)
        camera.delegate = context.coordinator
        return camera
    }

    func updateUIViewController(_ camera: DataScannerViewController, context: Context) {
        context.coordinator.found = found
        if !camera.isScanning { try? camera.startScanning() }
    }

    static func dismantleUIViewController(_ camera: DataScannerViewController, coordinator: Coordinator) { camera.stopScanning() }

    final class Coordinator: NSObject, DataScannerViewControllerDelegate {
        var found: (String) -> Void
        init(found: @escaping (String) -> Void) { self.found = found }

        func dataScanner(_ scanner: DataScannerViewController, didAdd added: [RecognizedItem], allItems: [RecognizedItem]) {
            for case let .barcode(code) in added {
                if let text = code.payloadStringValue { found(text) }
            }
        }
    }
}

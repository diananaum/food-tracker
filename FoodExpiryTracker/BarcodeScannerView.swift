import SwiftUI

#if os(iOS)
import UIKit
import Vision
import VisionKit

@available(iOS 16.0, *)
struct BarcodeScannerView: UIViewControllerRepresentable {
    let onBarcodeScanned: (String) -> Void

    func makeUIViewController(context: Context) -> DataScannerViewController {
        let viewController = DataScannerViewController(
            recognizedDataTypes: [
                .barcode(symbologies: [.ean13, .ean8, .upce, .code128])
            ],
            qualityLevel: .balanced,
            recognizesMultipleItems: false,
            isHighFrameRateTrackingEnabled: true,
            isPinchToZoomEnabled: true,
            isGuidanceEnabled: true,
            isHighlightingEnabled: true
        )
        viewController.delegate = context.coordinator

        do {
            try viewController.startScanning()
        } catch {
            print("Barcode scanner start error: \(error)")
        }

        return viewController
    }

    func updateUIViewController(_ uiViewController: DataScannerViewController, context: Context) {
        if !uiViewController.isScanning {
            try? uiViewController.startScanning()
        }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(onBarcodeScanned: onBarcodeScanned)
    }

    final class Coordinator: NSObject, DataScannerViewControllerDelegate {
        private let onBarcodeScanned: (String) -> Void
        private var didScanBarcode = false

        init(onBarcodeScanned: @escaping (String) -> Void) {
            self.onBarcodeScanned = onBarcodeScanned
        }

        func dataScanner(
            _ dataScanner: DataScannerViewController,
            didAdd addedItems: [RecognizedItem],
            allItems: [RecognizedItem]
        ) {
            scanFirstBarcode(in: addedItems, dataScanner: dataScanner)
        }

        func dataScanner(
            _ dataScanner: DataScannerViewController,
            didTapOn item: RecognizedItem
        ) {
            scanFirstBarcode(in: [item], dataScanner: dataScanner)
        }

        private func scanFirstBarcode(
            in items: [RecognizedItem],
            dataScanner: DataScannerViewController
        ) {
            guard !didScanBarcode else {
                return
            }

            for item in items {
                guard case .barcode(let barcode) = item,
                      let payload = barcode.payloadStringValue,
                      !payload.isEmpty else {
                    continue
                }

                didScanBarcode = true
                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                dataScanner.stopScanning()
                onBarcodeScanned(payload)
                break
            }
        }
    }
}

struct BarcodeScannerSheet: View {
    @Environment(\.dismiss) private var dismiss
    let l10n: L10n
    let onBarcodeScanned: (String) -> Void

    var body: some View {
        NavigationStack {
            Group {
                if #available(iOS 16.0, *),
                   DataScannerViewController.isSupported,
                   DataScannerViewController.isAvailable {
                    BarcodeScannerView { barcode in
                        onBarcodeScanned(barcode)
                        dismiss()
                    }
                    .ignoresSafeArea()
                    .overlay(alignment: .center) {
                        ScannerOverlay()
                    }
                } else {
                    ContentUnavailableView(
                        l10n.t("scanner.unavailable"),
                        systemImage: "barcode.viewfinder",
                        description: Text(l10n.t("scanner.unavailable.description"))
                    )
                }
            }
            .navigationTitle(l10n.t("scan"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(l10n.t("done")) {
                        dismiss()
                    }
                }
            }
        }
    }
}

private struct ScannerOverlay: View {
    var body: some View {
        RoundedRectangle(cornerRadius: 8)
            .stroke(.white, lineWidth: 3)
            .frame(width: 280, height: 160)
            .shadow(radius: 6)
            .overlay {
                Rectangle()
                    .fill(.white.opacity(0.9))
                    .frame(height: 2)
                    .padding(.horizontal, 18)
            }
            .accessibilityHidden(true)
    }
}
#endif

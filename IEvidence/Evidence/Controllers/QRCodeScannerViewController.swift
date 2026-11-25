
import UIKit
import AVFoundation

final class QRCodeScannerViewController: UIViewController {

    // MARK: - Properties

    private var captureSession: AVCaptureSession?
    private var previewLayer: AVCaptureVideoPreviewLayer?

    private let messageLabel = UILabel()

    private var hasScanned = false

    // MARK: - View Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()

        title = "Scan Evidence QR"

        setupUI()
        setupCamera()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()

        previewLayer?.frame = view.bounds
    }

    // MARK: - Camera Setup

    private func setupCamera() {

        let status = AVCaptureDevice.authorizationStatus(for: .video)

        switch status {

        case .authorized:
            configureCamera()

        case .notDetermined:

            AVCaptureDevice.requestAccess(for: .video) { [weak self] granted in

                DispatchQueue.main.async {

                    guard let self = self else { return }

                    if granted {
                        self.configureCamera()
                    } else {
                        self.messageLabel.text = "Camera permission denied."
                    }
                }
            }

        default:
            messageLabel.text = "Please allow camera access in Settings."
        }
    }

    private func configureCamera() {

        let session = AVCaptureSession()

        guard let device = AVCaptureDevice.default(for: .video) else {

            messageLabel.text = "Camera is not available."
            return
        }

        do {

            let input = try AVCaptureDeviceInput(device: device)

            guard session.canAddInput(input) else {

                messageLabel.text = "Cannot access camera input."
                return
            }

            session.addInput(input)

            let output = AVCaptureMetadataOutput()

            guard session.canAddOutput(output) else {

                messageLabel.text = "Cannot configure QR scanner."
                return
            }

            session.addOutput(output)

            output.setMetadataObjectsDelegate(
                self,
                queue: DispatchQueue.main
            )

            output.metadataObjectTypes = [.qr]

            captureSession = session

            let preview = AVCaptureVideoPreviewLayer(session: session)

            preview.videoGravity = .resizeAspectFill
            preview.frame = view.bounds

            view.layer.insertSublayer(preview, at: 0)

            previewLayer = preview

            DispatchQueue.global(qos: .userInitiated).async {
                session.startRunning()
            }

        } catch {

            messageLabel.text = "Camera error: \(error.localizedDescription)"
        }
    }

    // MARK: - User Interface

    private func setupUI() {

        view.backgroundColor = .black

        messageLabel.text = "Point your camera at an iEvidence QR code"
        messageLabel.textColor = .white
        messageLabel.font = .boldSystemFont(ofSize: 17)
        messageLabel.textAlignment = .center
        messageLabel.numberOfLines = 0
        messageLabel.translatesAutoresizingMaskIntoConstraints = false

        view.addSubview(messageLabel)

        NSLayoutConstraint.activate([

            messageLabel.topAnchor.constraint(
                equalTo: view.safeAreaLayoutGuide.topAnchor,
                constant: 20
            ),

            messageLabel.leadingAnchor.constraint(
                equalTo: view.leadingAnchor,
                constant: 20
            ),

            messageLabel.trailingAnchor.constraint(
                equalTo: view.trailingAnchor,
                constant: -20
            )
        ])
    }

    // MARK: - QR Verification

    private func verifyQRCode(_ scannedValue: String) {

        let lines = scannedValue.components(separatedBy: .newlines)

        func getValue(for key: String) -> String? {

            for line in lines {

                let parts = line.split(
                    separator: ":",
                    maxSplits: 1
                )

                guard parts.count == 2 else {
                    continue
                }

                let scannedKey = parts[0]
                    .trimmingCharacters(in: .whitespacesAndNewlines)

                if scannedKey == key {

                    return String(parts[1])
                        .trimmingCharacters(in: .whitespacesAndNewlines)
                }
            }

            return nil
        }

        // Extract QR information

        guard
            let evidenceIDString = getValue(for: "Evidence ID"),
            let evidenceID = UUID(uuidString: evidenceIDString),
            let scannedHash = getValue(for: "SHA-256 Hash"),
            scannedHash.range(
                of: "^[0-9a-fA-F]{64}$",
                options: .regularExpression
            ) != nil

        else {

            showVerificationAlert(
                title: "Invalid QR Code",
                message: "The QR code does not contain valid iEvidence information."
            )

            return
        }

        // Find evidence using its ID

        guard let storedEvidence = EvidenceStorage.shared
            .fetchEvidence(withID: evidenceID) else {

            showVerificationAlert(
                title: "Evidence Not Found",
                message: "No matching evidence record was found on this device."
            )

            return
        }

        // Compare SHA-256 hashes

        let hashIsValid = storedEvidence.sha256Hash
            .caseInsensitiveCompare(scannedHash) == .orderedSame

        // Verify actual evidence file

        do {

            let fileIsValid = try EvidenceStorage.shared
                .verifyIntegrity(of: storedEvidence)

            let isValid = hashIsValid && fileIsValid

            if isValid {

                ChainOfCustodyStorage.shared.recordEvent(
                    evidence: storedEvidence,
                    action: "QR Code Verified",
                    performedBy: "Investigator",
                    details: "Evidence ID, SHA-256 hash, and actual evidence file integrity verified."
                )

                showVerificationAlert(
                    title: "Evidence Verified",
                    message: """
                    Evidence ID: Verified

                    SHA-256 Hash: Verified

                    File Integrity: Verified
                    """
                )

            } else {

                ChainOfCustodyStorage.shared.recordEvent(
                    evidence: storedEvidence,
                    action: "QR Code Verification Failed",
                    performedBy: "Investigator",
                    details: "QR hash or actual evidence file integrity did not match."
                )

                showVerificationAlert(
                    title: "Verification Failed",
                    message: """
                    One or more verification checks failed.

                    The evidence hash or actual file integrity does not match.
                    """
                )
            }

        } catch {

            showVerificationAlert(
                title: "Verification Error",
                message: error.localizedDescription
            )
        }
    }

    // MARK: - Verification Alert

    private func showVerificationAlert(
        title: String,
        message: String
    ) {

        let alert = UIAlertController(
            title: title,
            message: message,
            preferredStyle: .alert
        )

        alert.addAction(
            UIAlertAction(title: "OK", style: .default) { [weak self] _ in

                guard let self = self else { return }

                self.navigationController?.popViewController(animated: true)
            }
        )

        present(alert, animated: true)
    }
}

// MARK: - QR Scanner Delegate

extension QRCodeScannerViewController: AVCaptureMetadataOutputObjectsDelegate {

    func metadataOutput(
        _ output: AVCaptureMetadataOutput,
        didOutput metadataObjects: [AVMetadataObject],
        from connection: AVCaptureConnection
    ) {

        guard !hasScanned else { return }

        guard
            let metadataObject = metadataObjects.first
                as? AVMetadataMachineReadableCodeObject,
            metadataObject.type == .qr,
            let scannedValue = metadataObject.stringValue
        else {
            return
        }

        hasScanned = true

        captureSession?.stopRunning()

        verifyQRCode(scannedValue)
    }
}

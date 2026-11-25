
import UIKit
import AVFoundation

final class ReportQRCodeVerificationViewController: UIViewController,
    AVCaptureMetadataOutputObjectsDelegate {

    // MARK: - Properties

    var caseDetails: CaseModel!
    var evidenceList: [EvidenceModel] = []

    private var captureSession: AVCaptureSession?
    private var previewLayer: AVCaptureVideoPreviewLayer?
    private var hasScanned = false

    private let messageLabel: UILabel = {
        let label = UILabel()
        label.text = "Scan the QR code from the PDF report"
        label.textColor = .white
        label.textAlignment = .center
        label.font = .systemFont(ofSize: 17, weight: .semibold)
        label.numberOfLines = 0
        return label
    }()

    // MARK: - View Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()

        title = "Verify PDF Report"
        view.backgroundColor = .black

        setupMessageLabel()
        setupScanner()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        previewLayer?.frame = view.bounds
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        captureSession?.stopRunning()
    }

    // MARK: - Message Label

    private func setupMessageLabel() {
        view.addSubview(messageLabel)
        messageLabel.translatesAutoresizingMaskIntoConstraints = false

        NSLayoutConstraint.activate([
            messageLabel.leadingAnchor.constraint(
                equalTo: view.leadingAnchor,
                constant: 25
            ),
            messageLabel.trailingAnchor.constraint(
                equalTo: view.trailingAnchor,
                constant: -25
            ),
            messageLabel.bottomAnchor.constraint(
                equalTo: view.safeAreaLayoutGuide.bottomAnchor,
                constant: -35
            )
        ])
    }

    // MARK: - Camera Permission

    private func setupScanner() {

        let status = AVCaptureDevice.authorizationStatus(for: .video)

        switch status {

        case .authorized:
            configureScanner()

        case .notDetermined:

            AVCaptureDevice.requestAccess(for: .video) { [weak self] granted in

                DispatchQueue.main.async {
                    guard let self = self else { return }

                    if granted {
                        self.configureScanner()
                    } else {
                        self.showError(
                            "Camera permission was denied. Please allow camera access in Settings."
                        )
                    }
                }
            }

        case .denied, .restricted:
            showError(
                "Camera access is required. Please enable camera permission in Settings."
            )

        @unknown default:
            showError("Unable to determine camera permission.")
        }
    }

    // MARK: - QR Scanner Setup

    private func configureScanner() {

        let session = AVCaptureSession()

        guard let videoCaptureDevice = AVCaptureDevice.default(for: .video) else {
            showError("Camera is unavailable.")
            return
        }

        do {

            let videoInput = try AVCaptureDeviceInput(
                device: videoCaptureDevice
            )

            guard session.canAddInput(videoInput) else {
                showError("Cannot access camera input.")
                return
            }

            session.addInput(videoInput)

            let metadataOutput = AVCaptureMetadataOutput()

            guard session.canAddOutput(metadataOutput) else {
                showError("QR scanner could not be configured.")
                return
            }

            session.addOutput(metadataOutput)

            metadataOutput.setMetadataObjectsDelegate(
                self,
                queue: DispatchQueue.main
            )

            guard metadataOutput.availableMetadataObjectTypes.contains(.qr) else {
                showError("QR code scanning is not supported.")
                return
            }

            metadataOutput.metadataObjectTypes = [.qr]

            let layer = AVCaptureVideoPreviewLayer(session: session)
            layer.videoGravity = .resizeAspectFill
            layer.frame = view.bounds

            view.layer.insertSublayer(layer, at: 0)

            previewLayer = layer
            captureSession = session

            DispatchQueue.global(qos: .userInitiated).async {
                session.startRunning()
            }

        } catch {

            showError(
                "Camera error: \(error.localizedDescription)"
            )
        }
    }

    // MARK: - QR Scanner Delegate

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
            let scannedText = metadataObject.stringValue
        else {
            return
        }

        hasScanned = true
        captureSession?.stopRunning()

        verifyReportQRCode(scannedText)
    }

    // MARK: - Convert JSON Array Safely

    private func stringArray(from value: Any?) -> [String]? {

        guard let values = value as? [Any] else {
            return nil
        }

        let strings = values.compactMap {
            $0 as? String
        }

        guard strings.count == values.count else {
            return nil
        }

        return strings
    }

    // MARK: - Validate SHA-256 Hash

    private func isValidSHA256(_ hash: String) -> Bool {

        return hash.range(
            of: "^[0-9a-fA-F]{64}$",
            options: .regularExpression
        ) != nil
    }

    // MARK: - Verify PDF Report QR

    private func verifyReportQRCode(_ scannedText: String) {

        guard
            let caseDetails = caseDetails
        else {
            showResult(
                title: "Verification Error",
                message: "Case information is unavailable.",
                isVerified: false
            )
            return
        }

        guard
            let data = scannedText.data(using: .utf8),
            let qrData = try? JSONSerialization.jsonObject(
                with: data
            ) as? [String: Any]
        else {
            showResult(
                title: "Invalid QR Code",
                message: "The scanned QR code does not contain valid report data.",
                isVerified: false
            )
            return
        }

        // Read Report Information

        guard
            let reportID = qrData["reportID"] as? String,
            UUID(uuidString: reportID) != nil,
            let scannedCaseNumber = qrData["caseNumber"] as? String,
            let evidenceIDs = stringArray(
                from: qrData["evidenceIDs"]
            ),
            let hashes = stringArray(
                from: qrData["sha256Hashes"]
            )
        else {
            showResult(
                title: "Invalid Report",
                message: "Required report information is missing or has an invalid format.",
                isVerified: false
            )
            return
        }

        // Check Case Number

        let reportCaseNumber = scannedCaseNumber
            .trimmingCharacters(in: .whitespacesAndNewlines)

        let localCaseNumber = caseDetails.caseNumber
            .trimmingCharacters(in: .whitespacesAndNewlines)

        guard reportCaseNumber.caseInsensitiveCompare(
            localCaseNumber
        ) == .orderedSame else {

            showResult(
                title: "Case Number Mismatch",
                message: "This report belongs to a different case.",
                isVerified: false
            )
            return
        }

        // Check Evidence ID and Hash Counts

        guard evidenceIDs.count == hashes.count else {

            showResult(
                title: "Verification Failed",
                message: "Evidence IDs and SHA-256 hashes do not match in count.",
                isVerified: false
            )
            return
        }

        // Check Duplicate Evidence IDs

        let normalizedIDs = evidenceIDs.map {
            $0.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        }

        guard Set(normalizedIDs).count == normalizedIDs.count else {

            showResult(
                title: "Verification Failed",
                message: "Duplicate evidence IDs were found in the report.",
                isVerified: false
            )
            return
        }

        // Create Local Evidence Lookup

        let localEvidence = evidenceList.reduce(
            into: [String: EvidenceModel]()
        ) { result, evidence in

            result[evidence.id.uuidString.lowercased()] = evidence
        }

        // Verify Each Evidence Record

        for index in evidenceIDs.indices {

            let evidenceID = evidenceIDs[index]
                .trimmingCharacters(in: .whitespacesAndNewlines)
                .lowercased()

            let reportHash = hashes[index]
                .trimmingCharacters(in: .whitespacesAndNewlines)
                .lowercased()

            // Validate Evidence ID

            guard UUID(uuidString: evidenceID) != nil else {

                showResult(
                    title: "Invalid Evidence ID",
                    message: "An invalid evidence ID was found in the report.",
                    isVerified: false
                )
                return
            }

            // Validate SHA-256 Hash

            guard isValidSHA256(reportHash) else {

                showResult(
                    title: "Invalid Hash",
                    message: "An invalid SHA-256 hash was found in the report.",
                    isVerified: false
                )
                return
            }

            // Find Evidence in Local Records

            guard let localRecord = localEvidence[evidenceID] else {

                showResult(
                    title: "Evidence Not Found",
                    message: """
                    Evidence ID:

                    \(evidenceIDs[index])

                    was not found in local records.
                    """,
                    isVerified: false
                )
                return
            }

            // Compare Stored SHA-256 Hash

            let localHash = localRecord.sha256Hash.lowercased()

            guard localHash == reportHash else {

                showResult(
                    title: "Hash Mismatch",
                    message: """
                    The SHA-256 hash for this evidence does not match.

                    Evidence ID:

                    \(evidenceIDs[index])
                    """,
                    isVerified: false
                )
                return
            }

            // Verify Actual Evidence File Integrity

            do {

                let fileVerified = try EvidenceStorage.shared
                    .verifyIntegrity(of: localRecord)

                guard fileVerified else {

                    showResult(
                        title: "File Integrity Failed",
                        message: """
                        The stored evidence file failed integrity verification.

                        Evidence ID:

                        \(evidenceIDs[index])
                        """,
                        isVerified: false
                    )
                    return
                }

            } catch {

                showResult(
                    title: "File Verification Error",
                    message: """
                    Unable to verify the actual evidence file.

                    \(error.localizedDescription)
                    """,
                    isVerified: false
                )
                return
            }
        }

        // Final Verification Result

        showResult(
            title: "Report QR Verified",
            message: """
            Report ID:

            \(reportID)

            Case Number:

            Matched

            Evidence Records:

            \(evidenceIDs.count)

            SHA-256 Hashes:

            Matched

            Actual Evidence Files:

            Verified

            The scanned report data matches the available local evidence records, and the stored evidence files passed integrity checks.
            """,
            isVerified: true
        )
    }

    // MARK: - Verification Result

    private func showResult(
        title: String,
        message: String,
        isVerified: Bool
    ) {

        DispatchQueue.main.async {

            let alert = UIAlertController(
                title: title,
                message: message,
                preferredStyle: .alert
            )

            alert.addAction(
                UIAlertAction(title: "OK", style: .default) { [weak self] _ in

                    self?.navigationController?.popViewController(
                        animated: true
                    )
                }
            )

            self.present(alert, animated: true)
        }
    }

    // MARK: - Scanner Error

    private func showError(_ message: String) {

        DispatchQueue.main.async {

            let alert = UIAlertController(
                title: "Scanner Error",
                message: message,
                preferredStyle: .alert
            )

            alert.addAction(
                UIAlertAction(title: "OK", style: .default) { [weak self] _ in

                    self?.navigationController?.popViewController(
                        animated: true
                    )
                }
            )

            self.present(alert, animated: true)
        }
    }
}

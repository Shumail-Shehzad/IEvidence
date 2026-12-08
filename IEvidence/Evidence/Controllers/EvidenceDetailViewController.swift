
import UIKit
import QuickLook
import CoreImage
import CoreImage.CIFilterBuiltins
import AVFoundation
import MapKit

class EvidenceDetailViewController: UIViewController {

    var evidence: EvidenceModel!

    private let detailsLabel = UILabel()
    private let verifyButton = UIButton(type: .system)
    private let shareButton = UIButton(type: .system)
    private let scrollView = UIScrollView()
    private let contentView = UIView()
    private let copyHashButton = UIButton(type: .system)
    private let previewButton = UIButton(type: .system)
    private let qrCodeButton = UIButton(type: .system)
    private let scanQRButton = UIButton(type: .system)
    private let viewLocationButton = UIButton(type: .system)
    private let copyLocationButton = UIButton(type: .system)
    private let integrityStatusLabel = UILabel()
    private let reviewStatusButton = UIButton(type: .system)

    private let context = CIContext()
    private let qrFilter = CIFilter.qrCodeGenerator()

    private var generatedQRImage: UIImage?
    private var decryptedPreviewURL: URL?
    private var decryptedShareURL: URL?

    override func viewDidLoad() {
        super.viewDidLoad()

        setupScreen()
        setupUI()
        displayEvidenceDetails()

        navigationItem.rightBarButtonItems = [
            UIBarButtonItem(
                title: "AI Analysis",
                style: .plain,
                target: self,
                action: #selector(aiAnalysisTapped)
            ),
            UIBarButtonItem(
                title: "Blockchain",
                style: .plain,
                target: self,
                action: #selector(blockchainTapped)
            )
        ]
    }

    // MARK: - Screen Setup

    private func setupScreen() {
        view.backgroundColor = .systemGroupedBackground
        title = "Evidence Details"
    }

    // MARK: - UI Setup

    private func setupUI() {

        scrollView.translatesAutoresizingMaskIntoConstraints = false
        contentView.translatesAutoresizingMaskIntoConstraints = false

        view.addSubview(scrollView)
        scrollView.addSubview(contentView)

        detailsLabel.numberOfLines = 0
        detailsLabel.font = .systemFont(ofSize: 16)
        detailsLabel.backgroundColor = .secondarySystemGroupedBackground
        detailsLabel.layer.cornerRadius = 12
        detailsLabel.clipsToBounds = true
        detailsLabel.translatesAutoresizingMaskIntoConstraints = false

        reviewStatusButton.setTitle(
            "Update Review Status",
            for: .normal
        )
        reviewStatusButton.titleLabel?.font = .boldSystemFont(ofSize: 16)
        reviewStatusButton.backgroundColor = .systemPurple
        reviewStatusButton.setTitleColor(.white, for: .normal)
        reviewStatusButton.layer.cornerRadius = 10
        reviewStatusButton.addTarget(
            self,
            action: #selector(updateReviewStatusTapped),
            for: .touchUpInside
        )

        verifyButton.setTitle("Verify Integrity", for: .normal)
        verifyButton.backgroundColor = .systemGreen
        verifyButton.setTitleColor(.white, for: .normal)
        verifyButton.layer.cornerRadius = 10
        verifyButton.addTarget(
            self,
            action: #selector(verifyTapped),
            for: .touchUpInside
        )

        shareButton.setTitle("Share / Export Evidence", for: .normal)
        shareButton.backgroundColor = .systemBlue
        shareButton.setTitleColor(.white, for: .normal)
        shareButton.layer.cornerRadius = 10
        shareButton.addTarget(
            self,
            action: #selector(shareTapped),
            for: .touchUpInside
        )

        previewButton.setTitle("Preview Evidence", for: .normal)
        previewButton.titleLabel?.font = .boldSystemFont(ofSize: 16)
        previewButton.backgroundColor = .systemBlue
        previewButton.setTitleColor(.white, for: .normal)
        previewButton.layer.cornerRadius = 10
        previewButton.addTarget(
            self,
            action: #selector(previewTapped),
            for: .touchUpInside
        )

        copyHashButton.setTitle("Copy SHA-256 Hash", for: .normal)
        copyHashButton.titleLabel?.font = .boldSystemFont(ofSize: 16)
        copyHashButton.backgroundColor = .systemIndigo
        copyHashButton.setTitleColor(.white, for: .normal)
        copyHashButton.layer.cornerRadius = 10
        copyHashButton.addTarget(
            self,
            action: #selector(copyHashTapped),
            for: .touchUpInside
        )

        integrityStatusLabel.font = .boldSystemFont(ofSize: 16)
        integrityStatusLabel.textAlignment = .center
        integrityStatusLabel.text = "Integrity: Not Checked"
        integrityStatusLabel.textColor = .secondaryLabel
        integrityStatusLabel.numberOfLines = 0
        integrityStatusLabel.backgroundColor = .secondarySystemGroupedBackground
        integrityStatusLabel.layer.cornerRadius = 10
        integrityStatusLabel.clipsToBounds = true
        integrityStatusLabel.translatesAutoresizingMaskIntoConstraints = false

        qrCodeButton.setTitle("Generate QR Code", for: .normal)
        qrCodeButton.titleLabel?.font = .boldSystemFont(ofSize: 16)
        qrCodeButton.backgroundColor = .systemTeal
        qrCodeButton.setTitleColor(.white, for: .normal)
        qrCodeButton.layer.cornerRadius = 10
        qrCodeButton.addTarget(
            self,
            action: #selector(qrCodeTapped),
            for: .touchUpInside
        )

        scanQRButton.setTitle("Scan QR Code", for: .normal)
        scanQRButton.titleLabel?.font = .boldSystemFont(ofSize: 16)
        scanQRButton.backgroundColor = .systemOrange
        scanQRButton.setTitleColor(.white, for: .normal)
        scanQRButton.layer.cornerRadius = 10
        scanQRButton.addTarget(
            self,
            action: #selector(scanQRTapped),
            for: .touchUpInside
        )

        viewLocationButton.setTitle("View Location on Map", for: .normal)
        viewLocationButton.titleLabel?.font = .boldSystemFont(ofSize: 16)
        viewLocationButton.backgroundColor = .systemGreen
        viewLocationButton.setTitleColor(.white, for: .normal)
        viewLocationButton.layer.cornerRadius = 10
        viewLocationButton.addTarget(
            self,
            action: #selector(viewLocationTapped),
            for: .touchUpInside
        )

        copyLocationButton.setTitle("Copy GPS Coordinates", for: .normal)
        copyLocationButton.titleLabel?.font = .boldSystemFont(ofSize: 16)
        copyLocationButton.backgroundColor = .systemIndigo
        copyLocationButton.setTitleColor(.white, for: .normal)
        copyLocationButton.layer.cornerRadius = 10
        copyLocationButton.addTarget(
            self,
            action: #selector(copyLocationTapped),
            for: .touchUpInside
        )

        let stackView = UIStackView(
            arrangedSubviews: [
                detailsLabel,
                reviewStatusButton,
                integrityStatusLabel,
                previewButton,
                copyHashButton,
                qrCodeButton,
                scanQRButton,
                verifyButton,
                shareButton,
                viewLocationButton,
                copyLocationButton
            ]
        )

        stackView.axis = .vertical
        stackView.spacing = 20
        stackView.translatesAutoresizingMaskIntoConstraints = false

        contentView.addSubview(stackView)

        NSLayoutConstraint.activate([

            scrollView.topAnchor.constraint(
                equalTo: view.safeAreaLayoutGuide.topAnchor
            ),
            scrollView.leadingAnchor.constraint(
                equalTo: view.leadingAnchor
            ),
            scrollView.trailingAnchor.constraint(
                equalTo: view.trailingAnchor
            ),
            scrollView.bottomAnchor.constraint(
                equalTo: view.safeAreaLayoutGuide.bottomAnchor
            ),

            contentView.topAnchor.constraint(
                equalTo: scrollView.contentLayoutGuide.topAnchor
            ),
            contentView.leadingAnchor.constraint(
                equalTo: scrollView.contentLayoutGuide.leadingAnchor
            ),
            contentView.trailingAnchor.constraint(
                equalTo: scrollView.contentLayoutGuide.trailingAnchor
            ),
            contentView.bottomAnchor.constraint(
                equalTo: scrollView.contentLayoutGuide.bottomAnchor
            ),
            contentView.widthAnchor.constraint(
                equalTo: scrollView.frameLayoutGuide.widthAnchor
            ),

            stackView.topAnchor.constraint(
                equalTo: contentView.topAnchor,
                constant: 25
            ),
            stackView.leadingAnchor.constraint(
                equalTo: contentView.leadingAnchor,
                constant: 20
            ),
            stackView.trailingAnchor.constraint(
                equalTo: contentView.trailingAnchor,
                constant: -20
            ),
            stackView.bottomAnchor.constraint(
                equalTo: contentView.bottomAnchor,
                constant: -25
            ),

            reviewStatusButton.heightAnchor.constraint(equalToConstant: 50),
            previewButton.heightAnchor.constraint(equalToConstant: 50),
            copyHashButton.heightAnchor.constraint(equalToConstant: 50),
            verifyButton.heightAnchor.constraint(equalToConstant: 50),
            shareButton.heightAnchor.constraint(equalToConstant: 50),
            qrCodeButton.heightAnchor.constraint(equalToConstant: 50),
            scanQRButton.heightAnchor.constraint(equalToConstant: 50),
            viewLocationButton.heightAnchor.constraint(equalToConstant: 50),
            copyLocationButton.heightAnchor.constraint(equalToConstant: 50),

            integrityStatusLabel.heightAnchor.constraint(
                greaterThanOrEqualToConstant: 45
            )
        ])
    }

    // MARK: - Update Review Status

    @objc private func updateReviewStatusTapped() {

        let alert = UIAlertController(
            title: "Update Review Status",
            message: "Select the new review status for this evidence.",
            preferredStyle: .actionSheet
        )

        let statuses = [
            "Pending Review",
            "Under Review",
            "Verified",
            "Flagged"
        ]

        for status in statuses {

            alert.addAction(
                UIAlertAction(
                    title: status,
                    style: .default
                ) { [weak self] _ in

                    self?.saveReviewStatus(status)
                }
            )
        }

        alert.addAction(
            UIAlertAction(
                title: "Cancel",
                style: .cancel
            )
        )

        if let popover = alert.popoverPresentationController {
            popover.sourceView = reviewStatusButton
            popover.sourceRect = reviewStatusButton.bounds
        }

        present(alert, animated: true)
    }

    private func saveReviewStatus(_ status: String) {

        do {

            let previousStatus = evidence.currentReviewStatus

            try EvidenceStorage.shared.updateReviewStatus(
                for: evidence,
                status: status
            )

            evidence.reviewStatus = status

            ChainOfCustodyStorage.shared.recordEvent(
                evidence: evidence,
                action: "Evidence Review Status Updated",
                performedBy: "Investigator",
                details: "Review status changed from \(previousStatus) to \(status)."
            )

            displayEvidenceDetails()

            showAlert(
                title: "Status Updated",
                message: "Evidence review status successfully changed to \(status)."
            )

        } catch {

            showAlert(
                title: "Status Update Failed",
                message: error.localizedDescription
            )
        }
    }

    // MARK: - QR Scanner

    @objc private func scanQRTapped() {

        let scannerVC = QRCodeScannerViewController()

        navigationController?.pushViewController(
            scannerVC,
            animated: true
        )
    }

    // MARK: - Display Evidence Details

    private func displayEvidenceDetails() {

        let utcFormatter = ISO8601DateFormatter()

        let utcCollectionDate = utcFormatter.string(
            from: evidence.dateCollected
        )

        let formatter = DateFormatter()
        formatter.dateStyle = .full
        formatter.timeStyle = .medium
        formatter.timeZone = .current

        let fileURL = EvidenceStorage.shared.fileURL(for: evidence)

        var fileSizeText = "Unavailable"

        if let attributes = try? FileManager.default.attributesOfItem(
            atPath: fileURL.path
        ),
        let fileSize = attributes[.size] as? Int64 {

            let fileSizeInMB = Double(fileSize) / (1024 * 1024)

            fileSizeText = String(format: "%.2f MB", fileSizeInMB)
        }

        var locationText = "GPS Location: Not Available"

        if let latitude = evidence.latitude,
           let longitude = evidence.longitude {

            let accuracy = evidence.horizontalAccuracy ?? 0

            locationText = """
            GPS Location:

            Latitude: \(latitude)
            Longitude: \(longitude)
            Accuracy: \(accuracy) meters
            """
        }

        let deviceText = """
        Device Name: \(evidence.deviceName ?? "Not Available")
        iOS Version: \(evidence.iOSVersion ?? "Not Available")
        App Version: \(evidence.appVersion ?? "Not Available")
        """

        let reviewStatus = evidence.currentReviewStatus

        let aiHistory = ChainOfCustodyStorage.shared
            .fetchRecords(for: evidence.id)
            .filter {
                $0.action == "AI Analysis Requested"
            }

        let aiStatusText: String

        if let latestAIRequest = aiHistory.last {

            aiStatusText = """
            Requested \(aiHistory.count) time(s)

            Latest Request:
            \(formatter.string(from: latestAIRequest.date))
            """

        } else {

            aiStatusText = "Not Requested"
        }

        let blockchainHistory = ChainOfCustodyStorage.shared
            .fetchRecords(for: evidence.id)
            .filter {
                $0.action == "Blockchain Verification Requested"
            }

        let blockchainStatusText: String

        if let latestBlockchainRequest = blockchainHistory.last {

            blockchainStatusText = """
            Requested \(blockchainHistory.count) time(s)

            Latest Request:
            \(formatter.string(from: latestBlockchainRequest.date))

            Backend Status:
            Not Connected
            """

        } else {

            blockchainStatusText = "Not Requested"
        }

        detailsLabel.text = """

        File Name:
        \(evidence.fileName)

        Evidence Type:
        \(evidence.evidenceType)

        File Size:
        \(fileSizeText)

        Description:
        \(evidence.evidenceDescription)

        Case Number:
        \(evidence.caseNumber)

        Review Status:
        \(reviewStatus)

        Collection Date (Local Time):
        \(formatter.string(from: evidence.dateCollected))

        Collection Date (UTC):
        \(utcCollectionDate)

        \(locationText)

        \(deviceText)

        SHA-256 Hash:
        \(evidence.sha256Hash)

        AI Analysis Status:
        \(aiStatusText)

        Blockchain Verification Status:
        \(blockchainStatusText)

        """

        reviewStatusButton.setTitle(
            "Update Review Status: \(reviewStatus)",
            for: .normal
        )

        detailsLabel.setContentHuggingPriority(
            .defaultLow,
            for: .vertical
        )
    }

    // MARK: - Verify Integrity

    @objc private func verifyTapped() {

        do {

            let isValid = try EvidenceStorage.shared.verifyIntegrity(
                of: evidence
            )

            if isValid {
                integrityStatusLabel.text = "✓ Integrity: Verified"
                integrityStatusLabel.textColor = .systemGreen
            } else {
                integrityStatusLabel.text = "✕ Integrity: Check Failed"
                integrityStatusLabel.textColor = .systemRed
            }

            let action = isValid
                ? "Evidence Verified"
                : "Integrity Check Failed"

            let details = isValid
                ? "SHA-256 integrity verification passed."
                : "SHA-256 integrity verification failed."

            ChainOfCustodyStorage.shared.recordEvent(
                evidence: evidence,
                action: action,
                performedBy: "Investigator",
                details: details
            )

            showAlert(
                title: isValid ? "Evidence Verified" : "Integrity Failed",
                message: isValid
                    ? "Evidence integrity verified successfully."
                    : "Evidence file has been modified."
            )

        } catch {

            integrityStatusLabel.text = "✕ Integrity: Verification Error"
            integrityStatusLabel.textColor = .systemRed

            showAlert(
                title: "Verification Error",
                message: error.localizedDescription
            )
        }
    }

    // MARK: - Share / Export Evidence

    @objc private func shareTapped() {

        BiometricAuth.shared.authenticate { [weak self] success, error in

            guard let self = self else { return }

            guard success else {
                self.showAlert(
                    title: "Authentication Required",
                    message: error ?? "Authentication failed. Evidence export is blocked."
                )
                return
            }

            do {

                let isVerified = try EvidenceStorage.shared.verifyIntegrity(
                    of: self.evidence
                )

                guard isVerified else {

                    ChainOfCustodyStorage.shared.recordEvent(
                        evidence: self.evidence,
                        action: "Evidence Export Blocked",
                        performedBy: "Investigator",
                        details: "SHA-256 verification failed. Export was blocked."
                    )

                    self.showAlert(
                        title: "Integrity Check Failed",
                        message: "This evidence may have been modified. Export is blocked."
                    )

                    return
                }

                let decryptedURL = try EvidenceStorage.shared.decryptedFileURL(
                    for: self.evidence
                )

                self.decryptedShareURL = decryptedURL

                ChainOfCustodyStorage.shared.recordEvent(
                    evidence: self.evidence,
                    action: "Evidence Export Requested",
                    performedBy: "Investigator",
                    details: "Authentication and SHA-256 verification passed before export."
                )

                let activityVC = UIActivityViewController(
                    activityItems: [decryptedURL],
                    applicationActivities: nil
                )

                if let popover = activityVC.popoverPresentationController {
                    popover.sourceView = self.shareButton
                    popover.sourceRect = self.shareButton.bounds
                }

                activityVC.completionWithItemsHandler = {
                    _, completed, _, error in

                    let action = completed
                        ? "Evidence Export Completed"
                        : "Evidence Export Cancelled"

                    let details = error?.localizedDescription
                        ?? (completed
                            ? "Evidence was successfully exported."
                            : "The investigator cancelled the export.")

                    ChainOfCustodyStorage.shared.recordEvent(
                        evidence: self.evidence,
                        action: action,
                        performedBy: "Investigator",
                        details: details
                    )

                    if let url = self.decryptedShareURL {
                        try? FileManager.default.removeItem(at: url)
                        self.decryptedShareURL = nil
                    }
                }

                self.present(activityVC, animated: true)

            } catch {

                self.showAlert(
                    title: "Export Error",
                    message: error.localizedDescription
                )
            }
        }
    }

    // MARK: - Show Alert

    private func showAlert(title: String, message: String) {

        let alert = UIAlertController(
            title: title,
            message: message,
            preferredStyle: .alert
        )

        alert.addAction(
            UIAlertAction(title: "OK", style: .default)
        )

        present(alert, animated: true)
    }

    // MARK: - Preview Evidence

    @objc private func previewTapped() {

        BiometricAuth.shared.authenticate { [weak self] success, error in

            guard let self = self else { return }

            guard success else {
                self.showAlert(
                    title: "Authentication Required",
                    message: error ?? "Authentication failed. Evidence preview is blocked."
                )
                return
            }

            do {

                let isValid = try EvidenceStorage.shared.verifyIntegrity(
                    of: self.evidence
                )

                guard isValid else {

                    self.integrityStatusLabel.text = "✕ Integrity: Check Failed"
                    self.integrityStatusLabel.textColor = .systemRed

                    ChainOfCustodyStorage.shared.recordEvent(
                        evidence: self.evidence,
                        action: "Preview Blocked",
                        performedBy: "Investigator",
                        details: "SHA-256 verification failed. Preview was blocked."
                    )

                    self.showAlert(
                        title: "Integrity Check Failed",
                        message: "This evidence may have been modified. Preview is blocked."
                    )

                    return
                }

                self.integrityStatusLabel.text = "✓ Integrity: Verified"
                self.integrityStatusLabel.textColor = .systemGreen

                let previewURL = try EvidenceStorage.shared.decryptedFileURL(
                    for: self.evidence
                )

                self.decryptedPreviewURL = previewURL

                ChainOfCustodyStorage.shared.recordEvent(
                    evidence: self.evidence,
                    action: "Evidence Previewed",
                    performedBy: "Investigator",
                    details: "Authentication and SHA-256 verification passed before preview."
                )

                let previewController = QLPreviewController()
                previewController.dataSource = self
                previewController.delegate = self

                self.present(previewController, animated: true)

            } catch {

                self.integrityStatusLabel.text = "✕ Integrity: Verification Error"
                self.integrityStatusLabel.textColor = .systemRed

                self.showAlert(
                    title: "Preview Error",
                    message: error.localizedDescription
                )
            }
        }
    }

    // MARK: - Copy Hash

    @objc private func copyHashTapped() {

        UIPasteboard.general.string = evidence.sha256Hash

        ChainOfCustodyStorage.shared.recordEvent(
            evidence: evidence,
            action: "Evidence Hash Copied",
            performedBy: "Investigator",
            details: "SHA-256 hash copied to clipboard."
        )

        showAlert(
            title: "Hash Copied",
            message: "SHA-256 hash copied successfully."
        )
    }

    // MARK: - Generate QR Code

    @objc private func qrCodeTapped() {

        let qrData = """
        iEvidence Evidence Reference

        Evidence ID: \(evidence.id)
        SHA-256 Hash: \(evidence.sha256Hash)
        """

        guard let data = qrData.data(using: .utf8) else {
            showAlert(
                title: "QR Code Error",
                message: "Could not prepare QR code data."
            )
            return
        }

        qrFilter.message = data
        qrFilter.correctionLevel = "H"

        guard let outputImage = qrFilter.outputImage,
              let cgImage = context.createCGImage(
                outputImage,
                from: outputImage.extent
              ) else {

            showAlert(
                title: "QR Code Error",
                message: "Could not generate QR code."
            )
            return
        }

        let qrImage = UIImage(cgImage: cgImage)
        generatedQRImage = qrImage

        ChainOfCustodyStorage.shared.recordEvent(
            evidence: evidence,
            action: "Evidence QR Code Generated",
            performedBy: "Investigator",
            details: "QR code generated containing evidence ID, case number, and SHA-256 hash."
        )

        let imageViewController = UIViewController()
        imageViewController.title = "Evidence QR Code"
        imageViewController.view.backgroundColor = .systemBackground

        let imageView = UIImageView(image: qrImage)
        imageView.translatesAutoresizingMaskIntoConstraints = false
        imageView.contentMode = .scaleAspectFit

        let qrShareButton = UIButton(type: .system)
        qrShareButton.setTitle("Share QR Code", for: .normal)
        qrShareButton.titleLabel?.font = .boldSystemFont(ofSize: 16)
        qrShareButton.backgroundColor = .systemBlue
        qrShareButton.setTitleColor(.white, for: .normal)
        qrShareButton.layer.cornerRadius = 10
        qrShareButton.translatesAutoresizingMaskIntoConstraints = false

        qrShareButton.addTarget(
            self,
            action: #selector(shareQRCodeTapped),
            for: .touchUpInside
        )

        imageViewController.view.addSubview(qrShareButton)
        imageViewController.view.addSubview(imageView)

        NSLayoutConstraint.activate([

            imageView.centerXAnchor.constraint(
                equalTo: imageViewController.view.centerXAnchor
            ),
            imageView.centerYAnchor.constraint(
                equalTo: imageViewController.view.centerYAnchor
            ),
            imageView.widthAnchor.constraint(
                equalTo: imageViewController.view.widthAnchor,
                multiplier: 0.7
            ),
            imageView.heightAnchor.constraint(
                equalTo: imageView.widthAnchor
            ),

            qrShareButton.centerXAnchor.constraint(
                equalTo: imageViewController.view.centerXAnchor
            ),
            qrShareButton.topAnchor.constraint(
                equalTo: imageView.bottomAnchor,
                constant: 30
            ),
            qrShareButton.leadingAnchor.constraint(
                equalTo: imageViewController.view.leadingAnchor,
                constant: 30
            ),
            qrShareButton.trailingAnchor.constraint(
                equalTo: imageViewController.view.trailingAnchor,
                constant: -30
            ),
            qrShareButton.heightAnchor.constraint(
                equalToConstant: 50
            )
        ])

        navigationController?.pushViewController(
            imageViewController,
            animated: true
        )
    }

    // MARK: - Share QR Code

    @objc private func shareQRCodeTapped() {

        guard let qrImage = generatedQRImage else {
            showAlert(
                title: "QR Code Not Found",
                message: "Please generate the QR code first."
            )
            return
        }

        BiometricAuth.shared.authenticate { [weak self] success, error in

            guard let self = self else { return }

            guard success else {
                self.showAlert(
                    title: "Authentication Failed",
                    message: error ?? "Authentication is required to share the QR code."
                )
                return
            }

            let activityVC = UIActivityViewController(
                activityItems: [qrImage],
                applicationActivities: nil
            )

            if let popover = activityVC.popoverPresentationController {
                popover.sourceView = self.view
                popover.sourceRect = CGRect(
                    x: self.view.bounds.midX,
                    y: self.view.bounds.midY,
                    width: 0,
                    height: 0
                )
            }

            activityVC.completionWithItemsHandler = {
                _, completed, _, _ in

                guard completed else { return }

                ChainOfCustodyStorage.shared.recordEvent(
                    evidence: self.evidence,
                    action: "Evidence QR Code Shared",
                    performedBy: "Investigator",
                    details: "Evidence QR code sharing completed."
                )
            }

            self.present(activityVC, animated: true)
        }
    }

    // MARK: - View Location

    @objc private func viewLocationTapped() {

        guard let latitude = evidence.latitude,
              let longitude = evidence.longitude else {

            showAlert(
                title: "Location Unavailable",
                message: "GPS coordinates are not available for this evidence."
            )
            return
        }

        let coordinate = CLLocationCoordinate2D(
            latitude: latitude,
            longitude: longitude
        )

        guard CLLocationCoordinate2DIsValid(coordinate) else {
            showAlert(
                title: "Invalid Location",
                message: "The saved GPS coordinates are invalid."
            )
            return
        }

        BiometricAuth.shared.authenticate { [weak self] success, error in

            guard let self = self else { return }

            guard success else {
                self.showAlert(
                    title: "Authentication Failed",
                    message: error ?? "Authentication is required to view the evidence location."
                )
                return
            }

            let mapVC = EvidenceLocationMapViewController()
            mapVC.evidence = self.evidence

            self.navigationController?.pushViewController(
                mapVC,
                animated: true
            )
        }
    }

    // MARK: - Copy GPS Coordinates

    @objc private func copyLocationTapped() {

        guard let latitude = evidence.latitude,
              let longitude = evidence.longitude else {

            showAlert(
                title: "Location Unavailable",
                message: "GPS coordinates are not available."
            )
            return
        }

        BiometricAuth.shared.authenticate { [weak self] success, error in

            guard let self = self else { return }

            guard success else {
                self.showAlert(
                    title: "Authentication Failed",
                    message: error ?? "Authentication is required to copy GPS coordinates."
                )
                return
            }

            let coordinates = """
            Evidence Location
            Latitude: \(latitude)
            Longitude: \(longitude)
            Accuracy: \(self.evidence.horizontalAccuracy ?? 0) meters
            """

            UIPasteboard.general.string = coordinates

            ChainOfCustodyStorage.shared.recordEvent(
                evidence: self.evidence,
                action: "GPS Coordinates Copied",
                performedBy: "Investigator",
                details: "Evidence GPS coordinates copied to clipboard."
            )

            self.showAlert(
                title: "Coordinates Copied",
                message: "GPS coordinates copied successfully."
            )
        }
    }

    // MARK: - AI Analysis

    @objc private func aiAnalysisTapped() {

        BiometricAuth.shared.authenticate { [weak self] success, error in

            guard let self = self else { return }

            guard success else {
                self.showAlert(
                    title: "Authentication Failed",
                    message: error ?? "Authentication is required."
                )
                return
            }

            do {

                let isValid = try EvidenceStorage.shared.verifyIntegrity(
                    of: self.evidence
                )

                guard isValid else {
                    self.showAlert(
                        title: "Integrity Check Failed",
                        message: "Evidence cannot be analyzed because its integrity check failed."
                    )
                    return
                }

                let analysisVC = AIAnalysisViewController()
                analysisVC.evidence = self.evidence

                self.navigationController?.pushViewController(
                    analysisVC,
                    animated: true
                )

            } catch {

                self.showAlert(
                    title: "Verification Error",
                    message: error.localizedDescription
                )
            }
        }
    }

    // MARK: - Blockchain Verification

    @objc private func blockchainTapped() {

        do {

            let isValid = try EvidenceStorage.shared.verifyIntegrity(
                of: evidence
            )

            guard isValid else {
                showAlert(
                    title: "Integrity Check Failed",
                    message: "This evidence cannot be checked because its integrity verification failed."
                )
                return
            }

            let blockchainVC = BlockchainVerificationViewController()
            blockchainVC.evidence = evidence

            navigationController?.pushViewController(
                blockchainVC,
                animated: true
            )

        } catch {

            showAlert(
                title: "Verification Error",
                message: error.localizedDescription
            )
        }
    }
}

// MARK: - Evidence Location Map

final class EvidenceLocationMapViewController: UIViewController {

    var evidence: EvidenceModel!

    private let mapView = MKMapView()
    private let moreOptionsButton = UIButton(type: .system)

    override func viewDidLoad() {
        super.viewDidLoad()

        setupMap()
        setupMoreOptionsButton()
    }

    // MARK: - Map Setup

    private func setupMap() {

        title = "Evidence Location"
        view.backgroundColor = .systemBackground

        mapView.translatesAutoresizingMaskIntoConstraints = false

        view.addSubview(mapView)

        NSLayoutConstraint.activate([

            mapView.topAnchor.constraint(
                equalTo: view.safeAreaLayoutGuide.topAnchor
            ),
            mapView.leadingAnchor.constraint(
                equalTo: view.leadingAnchor
            ),
            mapView.trailingAnchor.constraint(
                equalTo: view.trailingAnchor
            ),
            mapView.bottomAnchor.constraint(
                equalTo: view.bottomAnchor
            )
        ])

        guard let latitude = evidence.latitude,
              let longitude = evidence.longitude else {
            return
        }

        let coordinate = CLLocationCoordinate2D(
            latitude: latitude,
            longitude: longitude
        )

        let annotation = MKPointAnnotation()
        annotation.coordinate = coordinate
        annotation.title = "Evidence Collection Location"
        annotation.subtitle = """
        Accuracy: \(evidence.horizontalAccuracy ?? 0) meters
        """

        mapView.addAnnotation(annotation)

        let region = MKCoordinateRegion(
            center: coordinate,
            latitudinalMeters: 500,
            longitudinalMeters: 500
        )

        mapView.setRegion(region, animated: false)
    }

    // MARK: - Three-Dot Button

    private func setupMoreOptionsButton() {

        moreOptionsButton.translatesAutoresizingMaskIntoConstraints = false

        moreOptionsButton.setImage(
            UIImage(systemName: "ellipsis"),
            for: .normal
        )

        moreOptionsButton.tintColor = .label
        moreOptionsButton.backgroundColor = .systemBackground

        moreOptionsButton.layer.cornerRadius = 26
        moreOptionsButton.layer.shadowColor = UIColor.black.cgColor
        moreOptionsButton.layer.shadowOpacity = 0.2
        moreOptionsButton.layer.shadowOffset = CGSize(width: 0, height: 2)
        moreOptionsButton.layer.shadowRadius = 4

        moreOptionsButton.accessibilityLabel = "More location options"

        moreOptionsButton.addTarget(
            self,
            action: #selector(moreOptionsTapped),
            for: .touchUpInside
        )

        view.addSubview(moreOptionsButton)

        NSLayoutConstraint.activate([

            moreOptionsButton.trailingAnchor.constraint(
                equalTo: view.safeAreaLayoutGuide.trailingAnchor,
                constant: -20
            ),

            moreOptionsButton.bottomAnchor.constraint(
                equalTo: view.safeAreaLayoutGuide.bottomAnchor,
                constant: -15
            ),

            moreOptionsButton.widthAnchor.constraint(
                equalToConstant: 52
            ),

            moreOptionsButton.heightAnchor.constraint(
                equalToConstant: 52
            )
        ])
    }

    // MARK: - Show Google Maps Options

    @objc private func moreOptionsTapped() {

        let alert = UIAlertController(
            title: "Evidence Location",
            message: "Choose where to open this location.",
            preferredStyle: .actionSheet
        )

        alert.addAction(
            UIAlertAction(
                title: "Open in Google Maps",
                style: .default
            ) { [weak self] _ in

                self?.openInGoogleMaps()
            }
        )

        alert.addAction(
            UIAlertAction(
                title: "Cancel",
                style: .cancel
            )
        )

        if let popover = alert.popoverPresentationController {
            popover.sourceView = moreOptionsButton
            popover.sourceRect = moreOptionsButton.bounds
        }

        present(alert, animated: true)
    }

    // MARK: - Open in Google Maps

    private func openInGoogleMaps() {

        guard let latitude = evidence.latitude,
              let longitude = evidence.longitude else {

            showMapAlert(
                title: "Location Unavailable",
                message: "GPS coordinates are not available."
            )
            return
        }

        let coordinate = CLLocationCoordinate2D(
            latitude: latitude,
            longitude: longitude
        )

        guard CLLocationCoordinate2DIsValid(coordinate) else {

            showMapAlert(
                title: "Invalid Location",
                message: "The saved GPS coordinates are invalid."
            )
            return
        }

        var components = URLComponents(
            string: "https://www.google.com/maps/search/"
        )

        components?.queryItems = [
            URLQueryItem(name: "api", value: "1"),
            URLQueryItem(
                name: "query",
                value: "\(latitude),\(longitude)"
            )
        ]

        guard let url = components?.url else {

            showMapAlert(
                title: "Google Maps Error",
                message: "Could not prepare the Google Maps link."
            )
            return
        }

        ChainOfCustodyStorage.shared.recordEvent(
            evidence: evidence,
            action: "Evidence Location Opened in Google Maps",
            performedBy: "Investigator",
            details: "Saved evidence GPS coordinates opened in Google Maps."
        )

        UIApplication.shared.open(
            url,
            options: [:]
        ) { [weak self] success in

            if !success {
                self?.showMapAlert(
                    title: "Unable to Open Maps",
                    message: "Google Maps could not be opened. Please try again."
                )
            }
        }
    }

    // MARK: - Map Alert

    private func showMapAlert(
        title: String,
        message: String
    ) {

        let alert = UIAlertController(
            title: title,
            message: message,
            preferredStyle: .alert
        )

        alert.addAction(
            UIAlertAction(title: "OK", style: .default)
        )

        present(alert, animated: true)
    }
}

// MARK: - QuickLook Preview

extension EvidenceDetailViewController: QLPreviewControllerDataSource, QLPreviewControllerDelegate {

    func numberOfPreviewItems(
        in controller: QLPreviewController
    ) -> Int {

        return decryptedPreviewURL == nil ? 0 : 1
    }

    func previewController(
        _ controller: QLPreviewController,
        previewItemAt index: Int
    ) -> QLPreviewItem {

        return decryptedPreviewURL! as NSURL
    }

    func previewControllerDidDismiss(
        _ controller: QLPreviewController
    ) {

        if let url = decryptedPreviewURL {
            try? FileManager.default.removeItem(at: url)
            decryptedPreviewURL = nil
        }
    }
}

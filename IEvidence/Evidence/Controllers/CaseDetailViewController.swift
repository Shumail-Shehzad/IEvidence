
import UIKit

class CaseDetailViewController: UIViewController {

    var caseDetails: CaseModel!

    private let detailsLabel = UILabel()

    private let evidenceButton = UIButton(type: .system)
    private let historyButton = UIButton(type: .system)
    private let exportReportButton = UIButton(type: .system)
    private let verifyReportButton = UIButton(type: .system)
    private let caseStatusButton = UIButton(type: .system)

    override func viewDidLoad() {
        super.viewDidLoad()

        setupScreen()
        setupUI()
        displayCaseDetails()
        updateCaseStatusButton()
    }

    // MARK: - Screen Setup

    private func setupScreen() {

        view.backgroundColor = .systemGroupedBackground
        title = "Case Details"
    }

    // MARK: - UI Setup

    private func setupUI() {

        detailsLabel.numberOfLines = 0
        detailsLabel.font = .systemFont(ofSize: 16)
        detailsLabel.backgroundColor = .secondarySystemGroupedBackground
        detailsLabel.layer.cornerRadius = 12
        detailsLabel.clipsToBounds = true

        // Evidence Button

        evidenceButton.setTitle("View Case Evidence", for: .normal)
        evidenceButton.backgroundColor = .systemBlue
        evidenceButton.setTitleColor(.white, for: .normal)
        evidenceButton.layer.cornerRadius = 10

        evidenceButton.addTarget(
            self,
            action: #selector(openEvidence),
            for: .touchUpInside
        )

        // History Button

        historyButton.setTitle("View Audit History", for: .normal)
        historyButton.backgroundColor = .systemGreen
        historyButton.setTitleColor(.white, for: .normal)
        historyButton.layer.cornerRadius = 10

        historyButton.addTarget(
            self,
            action: #selector(openHistory),
            for: .touchUpInside
        )

        // Export PDF Button

        exportReportButton.setTitle("Export PDF Report", for: .normal)

        exportReportButton.titleLabel?.font = .systemFont(
            ofSize: 16,
            weight: .semibold
        )

        exportReportButton.backgroundColor = .systemIndigo
        exportReportButton.setTitleColor(.white, for: .normal)
        exportReportButton.layer.cornerRadius = 10

        exportReportButton.addTarget(
            self,
            action: #selector(exportReportTapped),
            for: .touchUpInside
        )

        // Verify PDF Report Button

        verifyReportButton.setTitle(
            "Verify PDF Report QR",
            for: .normal
        )

        verifyReportButton.titleLabel?.font = .systemFont(
            ofSize: 16,
            weight: .semibold
        )

        verifyReportButton.backgroundColor = .systemPurple
        verifyReportButton.setTitleColor(.white, for: .normal)
        verifyReportButton.layer.cornerRadius = 10

        verifyReportButton.addTarget(
            self,
            action: #selector(verifyReportTapped),
            for: .touchUpInside
        )

        // Close / Reopen Case Button

        caseStatusButton.titleLabel?.font = .systemFont(
            ofSize: 16,
            weight: .semibold
        )

        caseStatusButton.setTitleColor(.white, for: .normal)
        caseStatusButton.layer.cornerRadius = 10

        caseStatusButton.addTarget(
            self,
            action: #selector(caseStatusButtonTapped),
            for: .touchUpInside
        )

        // Scroll View

        let scrollView = UIScrollView()

        scrollView.translatesAutoresizingMaskIntoConstraints = false
        scrollView.alwaysBounceVertical = true

        view.addSubview(scrollView)

        // Stack View

        let stackView = UIStackView(
            arrangedSubviews: [
                detailsLabel,
                evidenceButton,
                historyButton,
                exportReportButton,
                verifyReportButton,
                caseStatusButton
            ]
        )

        stackView.axis = .vertical
        stackView.spacing = 20
        stackView.translatesAutoresizingMaskIntoConstraints = false

        scrollView.addSubview(stackView)

        // Constraints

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

            stackView.topAnchor.constraint(
                equalTo: scrollView.contentLayoutGuide.topAnchor,
                constant: 25
            ),

            stackView.leadingAnchor.constraint(
                equalTo: scrollView.contentLayoutGuide.leadingAnchor,
                constant: 20
            ),

            stackView.trailingAnchor.constraint(
                equalTo: scrollView.contentLayoutGuide.trailingAnchor,
                constant: -20
            ),

            stackView.bottomAnchor.constraint(
                equalTo: scrollView.contentLayoutGuide.bottomAnchor,
                constant: -25
            ),

            stackView.widthAnchor.constraint(
                equalTo: scrollView.frameLayoutGuide.widthAnchor,
                constant: -40
            ),

            evidenceButton.heightAnchor.constraint(
                equalToConstant: 50
            ),

            historyButton.heightAnchor.constraint(
                equalToConstant: 50
            ),

            exportReportButton.heightAnchor.constraint(
                equalToConstant: 50
            ),

            verifyReportButton.heightAnchor.constraint(
                equalToConstant: 50
            ),

            caseStatusButton.heightAnchor.constraint(
                equalToConstant: 50
            )
        ])
    }

    // MARK: - Case Status

    private var isCaseClosed: Bool {

        return caseDetails.status
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .caseInsensitiveCompare("Closed") == .orderedSame
    }

    private func updateCaseStatusButton() {

        if isCaseClosed {

            caseStatusButton.setTitle(
                "Reopen Case",
                for: .normal
            )

            caseStatusButton.backgroundColor = .systemGreen

        } else {

            caseStatusButton.setTitle(
                "Close Case",
                for: .normal
            )

            caseStatusButton.backgroundColor = .systemRed
        }
    }

    // MARK: - Display Case Details

    private func displayCaseDetails() {

        let formatter = DateFormatter()
        formatter.dateStyle = .medium

        detailsLabel.text = """

        Case Number:

        \(caseDetails.caseNumber)

        FIR Number:

        \(caseDetails.firNumber)

        Case Title:

        \(caseDetails.caseTitle)

        Crime Type:

        \(caseDetails.crimeType)

        Description:

        \(caseDetails.caseDescription)

        Incident Date:

        \(formatter.string(from: caseDetails.incidentDate))

        Status:

        \(caseDetails.status)

        """
    }

    // MARK: - Close / Reopen Case

    @objc private func caseStatusButtonTapped() {

        let newStatus = isCaseClosed ? "Active" : "Closed"

        let alertTitle = isCaseClosed
            ? "Reopen Case?"
            : "Close Case?"

        let alertMessage = isCaseClosed
            ? "Are you sure you want to reopen this case? Its status will change to Active."
            : "Are you sure you want to close this case? Its status will change to Closed."

        let actionTitle = isCaseClosed
            ? "Reopen Case"
            : "Close Case"

        let alert = UIAlertController(
            title: alertTitle,
            message: alertMessage,
            preferredStyle: .alert
        )

        alert.addAction(
            UIAlertAction(
                title: "Cancel",
                style: .cancel
            )
        )

        alert.addAction(
            UIAlertAction(
                title: actionTitle,
                style: .destructive
            ) { [weak self] _ in

                guard let self = self else {
                    return
                }

                let updated = CaseStorage.shared.updateCaseStatus(
                    caseNumber: self.caseDetails.caseNumber,
                    newStatus: newStatus
                )

                guard updated else {

                    let errorAlert = UIAlertController(
                        title: "Update Failed",
                        message: "Unable to update the case status. Please try again.",
                        preferredStyle: .alert
                    )

                    errorAlert.addAction(
                        UIAlertAction(
                            title: "OK",
                            style: .default
                        )
                    )

                    self.present(errorAlert, animated: true)

                    return
                }

                // Update the current case details.

                self.caseDetails = CaseModel(
                    caseNumber: self.caseDetails.caseNumber,
                    firNumber: self.caseDetails.firNumber,
                    caseTitle: self.caseDetails.caseTitle,
                    crimeType: self.caseDetails.crimeType,
                    caseDescription: self.caseDetails.caseDescription,
                    incidentDate: self.caseDetails.incidentDate,
                    status: newStatus
                )

                self.displayCaseDetails()
                self.updateCaseStatusButton()

                let successTitle = newStatus == "Closed"
                    ? "Case Closed"
                    : "Case Reopened"

                let successMessage = newStatus == "Closed"
                    ? "The case has been successfully closed."
                    : "The case has been successfully reopened."

                let successAlert = UIAlertController(
                    title: successTitle,
                    message: successMessage,
                    preferredStyle: .alert
                )

                successAlert.addAction(
                    UIAlertAction(
                        title: "OK",
                        style: .default
                    )
                )

                self.present(successAlert, animated: true)
            }
        )

        present(alert, animated: true)
    }

    // MARK: - Open Evidence

    @objc private func openEvidence() {

        BiometricAuth.shared.authenticate { [weak self] success, error in

            guard let self = self else {
                return
            }

            guard success else {

                let alert = UIAlertController(
                    title: "Authentication Failed",
                    message: error ?? "Authentication is required to access case evidence.",
                    preferredStyle: .alert
                )

                alert.addAction(
                    UIAlertAction(title: "OK", style: .default)
                )

                self.present(alert, animated: true)

                return
            }

            let evidenceVC = EvidenceViewController()

            evidenceVC.caseNumber = self.caseDetails.caseNumber

            self.navigationController?.pushViewController(
                evidenceVC,
                animated: true
            )
        }
    }

    // MARK: - Open Audit History

    @objc private func openHistory() {

        let historyVC = EvidenceHistoryViewController()

        historyVC.caseNumber = caseDetails.caseNumber

        navigationController?.pushViewController(
            historyVC,
            animated: true
        )
    }

    // MARK: - Export PDF Report

    @objc private func exportReportTapped() {

        BiometricAuth.shared.authenticate { [weak self] success, error in

            guard let self = self else {
                return
            }

            guard success else {

                let alert = UIAlertController(
                    title: "Authentication Failed",
                    message: error ?? "Authentication is required to export this report.",
                    preferredStyle: .alert
                )

                alert.addAction(
                    UIAlertAction(title: "OK", style: .default)
                )

                self.present(alert, animated: true)

                return
            }

            let evidenceList = EvidenceStorage.shared.fetchEvidence(
                for: self.caseDetails.caseNumber
            )

            EvidenceReportGenerator.shared.generateReport(
                caseDetails: self.caseDetails,
                evidenceList: evidenceList
            ) { [weak self] fileURL in

                guard let self = self else {
                    return
                }

                guard let fileURL = fileURL else {

                    let alert = UIAlertController(
                        title: "Report Failed",
                        message: "Unable to generate the PDF report.",
                        preferredStyle: .alert
                    )

                    alert.addAction(
                        UIAlertAction(title: "OK", style: .default)
                    )

                    self.present(alert, animated: true)

                    return
                }

                let activityVC = UIActivityViewController(
                    activityItems: [fileURL],
                    applicationActivities: nil
                )

                activityVC.popoverPresentationController?.sourceView =
                    self.exportReportButton

                activityVC.popoverPresentationController?.sourceRect =
                    self.exportReportButton.bounds

                self.present(activityVC, animated: true)
            }
        }
    }

    // MARK: - Verify PDF Report QR

    @objc private func verifyReportTapped() {

        let evidenceList = EvidenceStorage.shared.fetchEvidence(
            for: caseDetails.caseNumber
        )

        let scanner = ReportQRCodeVerificationViewController()

        scanner.caseDetails = caseDetails
        scanner.evidenceList = evidenceList

        navigationController?.pushViewController(
            scanner,
            animated: true
        )
    }
}

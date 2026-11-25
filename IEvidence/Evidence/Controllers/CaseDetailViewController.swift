
import UIKit

class CaseDetailViewController: UIViewController {

    var caseDetails: CaseModel!

    private let detailsLabel = UILabel()

    private let evidenceButton = UIButton(type: .system)
    private let historyButton = UIButton(type: .system)
    private let exportReportButton = UIButton(type: .system)
    private let verifyReportButton = UIButton(type: .system)

    override func viewDidLoad() {
        super.viewDidLoad()

        setupScreen()
        setupUI()
        displayCaseDetails()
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
                verifyReportButton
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
            )
        ])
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

    // MARK: - Open Evidence

    @objc private func openEvidence() {

        BiometricAuth.shared.authenticate { [weak self] success, error in

            guard let self = self else { return }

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

        BiometricAuth.shared.authenticate { [weak self] success, error in

            guard let self = self else { return }

            guard success else {

                let alert = UIAlertController(
                    title: "Authentication Failed",
                    message: error ?? "Authentication is required to access audit history.",
                    preferredStyle: .alert
                )

                alert.addAction(
                    UIAlertAction(title: "OK", style: .default)
                )

                self.present(alert, animated: true)
                return
            }

            let historyVC = EvidenceHistoryViewController()

            historyVC.caseNumber = self.caseDetails.caseNumber

            self.navigationController?.pushViewController(
                historyVC,
                animated: true
            )
        }
    }

    // MARK: - Export PDF Report

    @objc private func exportReportTapped() {

        BiometricAuth.shared.authenticate { [weak self] success, error in

            guard let self = self else { return }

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

            // Fetch evidence belonging to this case

            let evidenceList = EvidenceStorage.shared.fetchEvidence(
                for: self.caseDetails.caseNumber
            )

            // Generate PDF Report

            EvidenceReportGenerator.shared.generateReport(
                caseDetails: self.caseDetails,
                evidenceList: evidenceList
            ) { [weak self] fileURL in

                guard let self = self else { return }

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

                // Share Generated PDF

                let activityVC = UIActivityViewController(
                    activityItems: [fileURL],
                    applicationActivities: nil
                )

                activityVC.popoverPresentationController?.sourceView =
                    self.exportReportButton

                activityVC.popoverPresentationController?.sourceRect =
                    self.exportReportButton.bounds

                self.present(
                    activityVC,
                    animated: true
                )
            }
        }
    }

    // MARK: - Verify PDF Report QR

    @objc private func verifyReportTapped() {

        BiometricAuth.shared.authenticate { [weak self] success, error in

            guard let self = self else { return }

            guard success else {

                let alert = UIAlertController(
                    title: "Authentication Failed",
                    message: error ?? "Authentication is required to verify this report.",
                    preferredStyle: .alert
                )

                alert.addAction(
                    UIAlertAction(title: "OK", style: .default)
                )

                self.present(alert, animated: true)
                return
            }

            // Fetch evidence belonging to this case

            let evidenceList = EvidenceStorage.shared.fetchEvidence(
                for: self.caseDetails.caseNumber
            )

            // Open PDF Report QR Scanner

            let scanner = ReportQRCodeVerificationViewController()

            scanner.caseDetails = self.caseDetails
            scanner.evidenceList = evidenceList

            self.navigationController?.pushViewController(
                scanner,
                animated: true
            )
        }
    }
}

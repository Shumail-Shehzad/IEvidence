
import UIKit

final class AIAnalysisViewController: UIViewController {

    // MARK: - Properties

    var evidence: EvidenceModel!

    // MARK: - UI Components

    private let scrollView = UIScrollView()
    private let contentStack = UIStackView()

    private let titleLabel = UILabel()
    private let evidenceLabel = UILabel()
    private let statusLabel = UILabel()

    private let analyzeButton = UIButton(type: .system)

    private let resultLabel = UILabel()

    // MARK: - View Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()

        view.backgroundColor = .systemGroupedBackground
        title = "AI Evidence Analysis"

        setupUI()
        displayEvidence()
        setupHistoryButton()
    }

    // MARK: - History Button

    private func setupHistoryButton() {

        navigationItem.rightBarButtonItem = UIBarButtonItem(
            title: "History",
            style: .plain,
            target: self,
            action: #selector(historyTapped)
        )
    }

    @objc private func historyTapped() {

        BiometricAuth.shared.authenticate { [weak self] success, error in

            guard let self = self else { return }

            guard success else {

                let alert = UIAlertController(
                    title: "Authentication Required",
                    message: error ?? "Authentication failed.",
                    preferredStyle: .alert
                )

                alert.addAction(
                    UIAlertAction(title: "OK", style: .default)
                )

                self.present(alert, animated: true)
                return
            }

            guard let evidence = self.evidence else {
                return
            }

            let historyVC = AIAnalysisHistoryViewController()

            historyVC.evidence = evidence

            self.navigationController?.pushViewController(
                historyVC,
                animated: true
            )
        }
    }

    // MARK: - UI Setup

    private func setupUI() {

        // Scroll View

        scrollView.translatesAutoresizingMaskIntoConstraints = false

        view.addSubview(scrollView)

        // Content Stack

        contentStack.axis = .vertical
        contentStack.spacing = 20
        contentStack.translatesAutoresizingMaskIntoConstraints = false

        scrollView.addSubview(contentStack)

        // Scroll View Constraints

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

            // Content Stack

            contentStack.topAnchor.constraint(
                equalTo: scrollView.contentLayoutGuide.topAnchor,
                constant: 24
            ),

            contentStack.leadingAnchor.constraint(
                equalTo: scrollView.contentLayoutGuide.leadingAnchor,
                constant: 20
            ),

            contentStack.trailingAnchor.constraint(
                equalTo: scrollView.contentLayoutGuide.trailingAnchor,
                constant: -20
            ),

            contentStack.bottomAnchor.constraint(
                equalTo: scrollView.contentLayoutGuide.bottomAnchor,
                constant: -24
            ),

            contentStack.widthAnchor.constraint(
                equalTo: scrollView.frameLayoutGuide.widthAnchor,
                constant: -40
            )
        ])

        // Heading

        titleLabel.text = "AI-Assisted Analysis"

        titleLabel.font = .boldSystemFont(ofSize: 25)

        titleLabel.textColor = .label
        titleLabel.numberOfLines = 0

        // Evidence Information

        evidenceLabel.font = .systemFont(ofSize: 15)

        evidenceLabel.numberOfLines = 0

        evidenceLabel.backgroundColor = .secondarySystemGroupedBackground

        evidenceLabel.layer.cornerRadius = 12
        evidenceLabel.clipsToBounds = true

        evidenceLabel.textColor = .label

        // Status

        statusLabel.text = "AI Service Not Connected"

        statusLabel.font = .systemFont(
            ofSize: 15,
            weight: .medium
        )

        statusLabel.textColor = .systemOrange

        // Analyze Button

        analyzeButton.setTitle(
            "Record AI Analysis Request",
            for: .normal
        )

        analyzeButton.titleLabel?.font = .boldSystemFont(ofSize: 17)

        analyzeButton.backgroundColor = .systemBlue

        analyzeButton.setTitleColor(.white, for: .normal)

        analyzeButton.layer.cornerRadius = 12

        analyzeButton.heightAnchor.constraint(
            equalToConstant: 52
        ).isActive = true

        analyzeButton.addTarget(
            self,
            action: #selector(analyzeTapped),
            for: .touchUpInside
        )

        // Result Information

        resultLabel.text = """

        Analysis Results

        No AI analysis has been performed yet.

        The AI processing service will be connected during backend integration.

        No AI findings are currently available.

        """

        resultLabel.font = .systemFont(ofSize: 15)

        resultLabel.numberOfLines = 0

        resultLabel.backgroundColor = .secondarySystemGroupedBackground

        resultLabel.layer.cornerRadius = 12
        resultLabel.clipsToBounds = true

        resultLabel.textColor = .secondaryLabel

        // Add Components

        contentStack.addArrangedSubview(titleLabel)
        contentStack.addArrangedSubview(evidenceLabel)
        contentStack.addArrangedSubview(statusLabel)
        contentStack.addArrangedSubview(analyzeButton)
        contentStack.addArrangedSubview(resultLabel)
    }

    // MARK: - Display Evidence

    private func displayEvidence() {

        guard let evidence = evidence else {

            evidenceLabel.text = "No evidence selected."

            analyzeButton.isEnabled = false
            analyzeButton.alpha = 0.5

            statusLabel.text = "Evidence Not Available"
            statusLabel.textColor = .systemRed

            return
        }

        evidenceLabel.text = """

        Selected Evidence

        File: \(evidence.fileName)

        Case Number: \(evidence.caseNumber)

        Evidence Type: \(evidence.evidenceType)

        Evidence ID: \(evidence.id)

        SHA-256:

        \(evidence.sha256Hash)

        """

        analyzeButton.isEnabled = true
        analyzeButton.alpha = 1.0
    }

    // MARK: - Record AI Analysis Request

    @objc private func analyzeTapped() {

        guard let evidence = evidence else {

            showMessage(
                title: "Evidence Missing",
                message: "Please select valid evidence before requesting AI analysis."
            )

            return
        }

        // Record Request in Chain of Custody

        ChainOfCustodyStorage.shared.recordEvent(
            evidence: evidence,
            action: "AI Analysis Requested",
            performedBy: "Investigator",
            details: "Investigator requested AI-assisted analysis of the evidence. AI processing service is not yet connected."
        )

        // Update Status

        statusLabel.text = "Analysis Request Recorded"
        statusLabel.textColor = .systemGreen

        // Update Results

        resultLabel.text = """

        Analysis Results

        Your AI analysis request has been recorded successfully.

        The request has been added to the local chain-of-custody history.

        The AI processing engine will be connected during backend integration.

        No AI findings have been generated yet.

        """

        // Confirmation Alert

        showMessage(
            title: "Request Recorded",
            message: "The AI analysis request has been added to the chain of custody."
        )
    }

    // MARK: - Alert

    private func showMessage(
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

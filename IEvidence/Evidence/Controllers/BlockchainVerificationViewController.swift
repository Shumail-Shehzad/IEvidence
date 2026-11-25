
import UIKit

final class BlockchainVerificationViewController: UIViewController {

    // MARK: - Properties

    var evidence: EvidenceModel!

    // MARK: - UI Components

    private let scrollView = UIScrollView()
    private let contentStack = UIStackView()

    private let hashLabel = UILabel()
    private let statusLabel = UILabel()
    private let transactionLabel = UILabel()
    private let blockNumberLabel = UILabel()

    private let verifyButton = UIButton(type: .system)

    // MARK: - View Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()

        title = "Blockchain Verification"
        view.backgroundColor = .systemBackground

        setupUI()
        displayEvidenceDetails()

        navigationItem.rightBarButtonItem = UIBarButtonItem(
            title: "History",
            style: .plain,
            target: self,
            action: #selector(historyTapped)
        )
    }

    // MARK: - UI Setup

    private func setupUI() {

        scrollView.translatesAutoresizingMaskIntoConstraints = false
        contentStack.translatesAutoresizingMaskIntoConstraints = false

        contentStack.axis = .vertical
        contentStack.spacing = 20
        contentStack.alignment = .fill

        view.addSubview(scrollView)
        scrollView.addSubview(contentStack)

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

        let headingLabel = UILabel()

        headingLabel.text = "Blockchain Verification"
        headingLabel.font = .boldSystemFont(ofSize: 25)
        headingLabel.textAlignment = .center
        headingLabel.numberOfLines = 0

        // Description

        let descriptionLabel = UILabel()

        descriptionLabel.text = """
        Review the blockchain verification information for this evidence.
        """

        descriptionLabel.font = .systemFont(ofSize: 15)
        descriptionLabel.textColor = .secondaryLabel
        descriptionLabel.textAlignment = .center
        descriptionLabel.numberOfLines = 0

        // Information Labels

        configureInfoLabel(hashLabel)
        configureInfoLabel(statusLabel)
        configureInfoLabel(transactionLabel)
        configureInfoLabel(blockNumberLabel)

        hashLabel.font = .monospacedSystemFont(
            ofSize: 12,
            weight: .regular
        )

        // Verify Button

        verifyButton.setTitle(
            "Record Blockchain Verification Request",
            for: .normal
        )

        verifyButton.titleLabel?.font = .boldSystemFont(ofSize: 16)

        verifyButton.backgroundColor = .systemBlue
        verifyButton.tintColor = .white

        verifyButton.layer.cornerRadius = 12

        verifyButton.heightAnchor.constraint(
            equalToConstant: 52
        ).isActive = true

        verifyButton.addTarget(
            self,
            action: #selector(verifyTapped),
            for: .touchUpInside
        )

        // Add Components

        contentStack.addArrangedSubview(headingLabel)
        contentStack.addArrangedSubview(descriptionLabel)

        contentStack.addArrangedSubview(
            makeCard(
                title: "Evidence SHA-256 Hash",
                label: hashLabel
            )
        )

        contentStack.addArrangedSubview(
            makeCard(
                title: "Verification Status",
                label: statusLabel
            )
        )

        contentStack.addArrangedSubview(
            makeCard(
                title: "Transaction ID",
                label: transactionLabel
            )
        )

        contentStack.addArrangedSubview(
            makeCard(
                title: "Block Number",
                label: blockNumberLabel
            )
        )

        contentStack.addArrangedSubview(verifyButton)
    }

    // MARK: - Configure Information Labels

    private func configureInfoLabel(_ label: UILabel) {

        label.font = .systemFont(ofSize: 14)
        label.numberOfLines = 0
        label.textColor = .label
    }

    // MARK: - Create Information Card

    private func makeCard(
        title: String,
        label: UILabel
    ) -> UIView {

        let container = UIView()

        container.backgroundColor = .secondarySystemBackground
        container.layer.cornerRadius = 12

        let titleLabel = UILabel()

        titleLabel.text = title
        titleLabel.font = .boldSystemFont(ofSize: 15)
        titleLabel.textColor = .secondaryLabel

        let stack = UIStackView(
            arrangedSubviews: [
                titleLabel,
                label
            ]
        )

        stack.axis = .vertical
        stack.spacing = 10
        stack.translatesAutoresizingMaskIntoConstraints = false

        container.addSubview(stack)

        NSLayoutConstraint.activate([

            stack.topAnchor.constraint(
                equalTo: container.topAnchor,
                constant: 16
            ),

            stack.leadingAnchor.constraint(
                equalTo: container.leadingAnchor,
                constant: 16
            ),

            stack.trailingAnchor.constraint(
                equalTo: container.trailingAnchor,
                constant: -16
            ),

            stack.bottomAnchor.constraint(
                equalTo: container.bottomAnchor,
                constant: -16
            )
        ])

        return container
    }

    // MARK: - Display Evidence Details

    private func displayEvidenceDetails() {

        guard let evidence = evidence else {

            hashLabel.text = "Evidence information unavailable."

            statusLabel.text = "Unavailable"
            transactionLabel.text = "Not available"
            blockNumberLabel.text = "Not available"

            verifyButton.isEnabled = false
            verifyButton.alpha = 0.5

            return
        }

        hashLabel.text = evidence.sha256Hash

        statusLabel.text = "Blockchain Not Connected"
        statusLabel.textColor = .systemOrange

        transactionLabel.text = "Not yet assigned"
        blockNumberLabel.text = "Not yet assigned"

        verifyButton.isEnabled = true
        verifyButton.alpha = 1.0
    }

    // MARK: - Record Blockchain Verification Request

    @objc private func verifyTapped() {

        guard let evidence = evidence else {

            showBlockchainAlert(
                title: "Evidence Unavailable",
                message: "Evidence information could not be found."
            )

            return
        }

        do {

            // Check Evidence Integrity

            let isValid = try EvidenceStorage.shared.verifyIntegrity(
                of: evidence
            )

            guard isValid else {

                showBlockchainAlert(
                    title: "Integrity Check Failed",
                    message: """
                    Evidence integrity verification failed.
                    No blockchain request was recorded.
                    """
                )

                return
            }

            // Record Request in Chain of Custody

            ChainOfCustodyStorage.shared.recordEvent(
                evidence: evidence,
                action: "Blockchain Verification Requested",
                performedBy: "Investigator",
                details: """
                Investigator requested blockchain verification.
                Evidence integrity check passed locally.
                The blockchain backend is not connected yet, so no blockchain transaction was submitted.
                """
            )

            showBlockchainAlert(
                title: "Request Recorded",
                message: """
                Evidence integrity verified successfully.

                Your blockchain verification request has been recorded in the local Chain of Custody history.

                No blockchain transaction has been submitted because the blockchain backend is not connected yet.
                """
            )

        } catch {

            showBlockchainAlert(
                title: "Verification Error",
                message: error.localizedDescription
            )
        }
    }

    // MARK: - History

    @objc private func historyTapped() {

        BiometricAuth.shared.authenticate { [weak self] success, error in

            guard let self = self else { return }

            guard success else {

                let alert = UIAlertController(
                    title: "Authentication Failed",
                    message: error ?? "Authentication is required.",
                    preferredStyle: .alert
                )

                alert.addAction(
                    UIAlertAction(title: "OK", style: .default)
                )

                self.present(alert, animated: true)

                return
            }

            guard let evidence = self.evidence else {

                self.showBlockchainAlert(
                    title: "Evidence Unavailable",
                    message: "Evidence information could not be found."
                )

                return
            }

            let historyVC = BlockchainHistoryViewController()

            historyVC.evidence = evidence

            self.navigationController?.pushViewController(
                historyVC,
                animated: true
            )
        }
    }

    // MARK: - Alert

    private func showBlockchainAlert(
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

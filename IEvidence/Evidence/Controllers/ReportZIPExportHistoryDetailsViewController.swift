import UIKit

final class ReportZIPExportHistoryDetailsViewController: UIViewController {

    // MARK: - Properties

    var record: ReportZIPExportRecord!

    private let scrollView = UIScrollView()
    private let contentStack = UIStackView()

    private let dateFormatter: DateFormatter = {

        let formatter = DateFormatter()
        formatter.dateStyle = .full
        formatter.timeStyle = .medium

        return formatter
    }()

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()

        title = "Export Details"
        view.backgroundColor = .systemGroupedBackground

        setupNavigationBar()
        setupLayout()
        setupDetails()
    }

    // MARK: - Navigation Bar

    private func setupNavigationBar() {

        navigationItem.rightBarButtonItem = UIBarButtonItem(
            title: "Copy",
            style: .plain,
            target: self,
            action: #selector(copyDetails)
        )
    }

    // MARK: - Layout

    private func setupLayout() {

        scrollView.translatesAutoresizingMaskIntoConstraints = false
        contentStack.translatesAutoresizingMaskIntoConstraints = false

        contentStack.axis = .vertical
        contentStack.spacing = 16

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
                equalTo: view.bottomAnchor
            ),

            contentStack.topAnchor.constraint(
                equalTo: scrollView.contentLayoutGuide.topAnchor,
                constant: 20
            ),

            contentStack.leadingAnchor.constraint(
                equalTo: scrollView.frameLayoutGuide.leadingAnchor,
                constant: 16
            ),

            contentStack.trailingAnchor.constraint(
                equalTo: scrollView.frameLayoutGuide.trailingAnchor,
                constant: -16
            ),

            contentStack.bottomAnchor.constraint(
                equalTo: scrollView.contentLayoutGuide.bottomAnchor,
                constant: -20
            )
        ])
    }

    // MARK: - Setup Details

    private func setupDetails() {

        let header = makeHeaderCard()

        contentStack.addArrangedSubview(header)

        addDetailRow(
            title: "ZIP File Name",
            value: record.zipFileName
        )

        addDetailRow(
            title: "Case Number",
            value: record.caseNumber
        )

        addDetailRow(
            title: "Export Date",
            value: dateFormatter.string(from: record.exportDate)
        )

        addDetailRow(
            title: "Reports Included",
            value: "\(record.reportCount)"
        )

        addDetailRow(
            title: "Export Type",
            value: record.exportType
        )

        addDetailRow(
            title: "Export Record ID",
            value: record.id.uuidString
        )
    }

    // MARK: - Header Card

    private func makeHeaderCard() -> UIView {

        let card = UIView()

        card.backgroundColor = .secondarySystemGroupedBackground
        card.layer.cornerRadius = 16

        let imageView = UIImageView(
            image: UIImage(systemName: "doc.zipper")
        )

        imageView.tintColor = .systemBlue
        imageView.contentMode = .scaleAspectFit

        let titleLabel = UILabel()

        titleLabel.text = "ZIP Export Record"
        titleLabel.font = .systemFont(
            ofSize: 20,
            weight: .bold
        )

        titleLabel.textColor = .label

        let subtitleLabel = UILabel()

        subtitleLabel.text = "Export information and record details"
        subtitleLabel.font = .systemFont(
            ofSize: 13,
            weight: .regular
        )

        subtitleLabel.textColor = .secondaryLabel
        subtitleLabel.numberOfLines = 0

        let textStack = UIStackView(
            arrangedSubviews: [
                titleLabel,
                subtitleLabel
            ]
        )

        textStack.axis = .vertical
        textStack.spacing = 5

        let mainStack = UIStackView(
            arrangedSubviews: [
                imageView,
                textStack
            ]
        )

        mainStack.axis = .horizontal
        mainStack.alignment = .center
        mainStack.spacing = 14
        mainStack.translatesAutoresizingMaskIntoConstraints = false

        card.addSubview(mainStack)

        NSLayoutConstraint.activate([

            imageView.widthAnchor.constraint(
                equalToConstant: 46
            ),

            imageView.heightAnchor.constraint(
                equalToConstant: 46
            ),

            mainStack.topAnchor.constraint(
                equalTo: card.topAnchor,
                constant: 18
            ),

            mainStack.leadingAnchor.constraint(
                equalTo: card.leadingAnchor,
                constant: 18
            ),

            mainStack.trailingAnchor.constraint(
                equalTo: card.trailingAnchor,
                constant: -18
            ),

            mainStack.bottomAnchor.constraint(
                equalTo: card.bottomAnchor,
                constant: -18
            )
        ])

        return card
    }

    // MARK: - Detail Row

    private func addDetailRow(
        title: String,
        value: String
    ) {

        let card = UIView()

        card.backgroundColor = .secondarySystemGroupedBackground
        card.layer.cornerRadius = 12

        let titleLabel = UILabel()

        titleLabel.text = title
        titleLabel.font = .systemFont(
            ofSize: 12,
            weight: .medium
        )

        titleLabel.textColor = .secondaryLabel

        let valueLabel = UILabel()

        valueLabel.text = value
        valueLabel.font = .systemFont(
            ofSize: 15,
            weight: .semibold
        )

        valueLabel.textColor = .label
        valueLabel.numberOfLines = 0

        let stack = UIStackView(
            arrangedSubviews: [
                titleLabel,
                valueLabel
            ]
        )

        stack.axis = .vertical
        stack.spacing = 7
        stack.translatesAutoresizingMaskIntoConstraints = false

        card.addSubview(stack)

        NSLayoutConstraint.activate([

            stack.topAnchor.constraint(
                equalTo: card.topAnchor,
                constant: 14
            ),

            stack.leadingAnchor.constraint(
                equalTo: card.leadingAnchor,
                constant: 16
            ),

            stack.trailingAnchor.constraint(
                equalTo: card.trailingAnchor,
                constant: -16
            ),

            stack.bottomAnchor.constraint(
                equalTo: card.bottomAnchor,
                constant: -14
            )
        ])

        contentStack.addArrangedSubview(card)
    }

    // MARK: - Copy Details

    @objc private func copyDetails() {

        let details = """
        ZIP EXPORT DETAILS

        ZIP File Name: \(record.zipFileName)
        Case Number: \(record.caseNumber)
        Export Date: \(dateFormatter.string(from: record.exportDate))
        Reports Included: \(record.reportCount)
        Export Type: \(record.exportType)
        Export Record ID: \(record.id.uuidString)
        """

        UIPasteboard.general.string = details

        let alert = UIAlertController(
            title: "Details Copied",
            message: "ZIP export details have been copied to the clipboard.",
            preferredStyle: .alert
        )

        alert.addAction(
            UIAlertAction(title: "OK", style: .default)
        )

        present(alert, animated: true)
    }
}

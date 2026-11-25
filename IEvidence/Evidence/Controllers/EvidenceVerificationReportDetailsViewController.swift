
import UIKit
import PDFKit

final class EvidenceVerificationReportDetailsViewController: UIViewController {

    // MARK: - Properties

    var pdfURL: URL!
    var caseNumber: String = ""

    private let scrollView = UIScrollView()
    private let contentStack = UIStackView()

    private let fileNameValueLabel = UILabel()
    private let reportIDValueLabel = UILabel()
    private let caseNumberValueLabel = UILabel()
    private let reportTypeValueLabel = UILabel()
    private let dateValueLabel = UILabel()
    private let fileSizeValueLabel = UILabel()
    private let pageCountValueLabel = UILabel()
    private let validationStatusLabel = UILabel()

    private let openPDFButton = UIButton(type: .system)

    private var isPDFValid = false

    private let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter
    }()

    // MARK: - View Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()

        title = "Report Details"
        view.backgroundColor = .systemGroupedBackground

        setupUI()
        loadReportDetails()
    }

    // MARK: - Setup UI

    private func setupUI() {

        scrollView.translatesAutoresizingMaskIntoConstraints = false
        scrollView.alwaysBounceVertical = true

        view.addSubview(scrollView)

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
            )
        ])

        contentStack.axis = .vertical
        contentStack.spacing = 16
        contentStack.translatesAutoresizingMaskIntoConstraints = false

        scrollView.addSubview(contentStack)

        NSLayoutConstraint.activate([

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

        let headingLabel = UILabel()

        headingLabel.text = "PDF Report Information"
        headingLabel.font = .systemFont(
            ofSize: 20,
            weight: .bold
        )
        headingLabel.textColor = .label

        contentStack.addArrangedSubview(headingLabel)

        // Report Filename

        contentStack.addArrangedSubview(
            makeDetailRow(
                title: "Report Filename",
                valueLabel: fileNameValueLabel,
                symbol: "doc.richtext"
            )
        )

        // Report ID

        contentStack.addArrangedSubview(
            makeDetailRow(
                title: "Report ID",
                valueLabel: reportIDValueLabel,
                symbol: "number"
            )
        )

        // Case Number

        contentStack.addArrangedSubview(
            makeDetailRow(
                title: "Case Number",
                valueLabel: caseNumberValueLabel,
                symbol: "folder"
            )
        )

        // Report Type

        contentStack.addArrangedSubview(
            makeDetailRow(
                title: "Report Type",
                valueLabel: reportTypeValueLabel,
                symbol: "doc.text"
            )
        )

        // Date Generated

        contentStack.addArrangedSubview(
            makeDetailRow(
                title: "Date Generated",
                valueLabel: dateValueLabel,
                symbol: "calendar"
            )
        )

        // PDF File Size

        contentStack.addArrangedSubview(
            makeDetailRow(
                title: "PDF File Size",
                valueLabel: fileSizeValueLabel,
                symbol: "externaldrive"
            )
        )

        // Number of Pages

        contentStack.addArrangedSubview(
            makeDetailRow(
                title: "Number of Pages",
                valueLabel: pageCountValueLabel,
                symbol: "doc.text"
            )
        )

        // PDF Validation Status

        contentStack.addArrangedSubview(
            makeDetailRow(
                title: "PDF Validation Status",
                valueLabel: validationStatusLabel,
                symbol: "checkmark.shield"
            )
        )

        setupOpenPDFButton()
    }

    // MARK: - Detail Row

    private func makeDetailRow(
        title: String,
        valueLabel: UILabel,
        symbol: String
    ) -> UIView {

        let container = UIView()

        container.backgroundColor = .secondarySystemGroupedBackground
        container.layer.cornerRadius = 12

        let iconView = UIImageView(
            image: UIImage(systemName: symbol)
        )

        iconView.tintColor = .systemBlue
        iconView.contentMode = .scaleAspectFit
        iconView.translatesAutoresizingMaskIntoConstraints = false

        let titleLabel = UILabel()

        titleLabel.text = title
        titleLabel.font = .systemFont(
            ofSize: 13,
            weight: .medium
        )
        titleLabel.textColor = .secondaryLabel

        valueLabel.font = .systemFont(
            ofSize: 16,
            weight: .semibold
        )

        valueLabel.textColor = .label
        valueLabel.numberOfLines = 0

        let textStack = UIStackView(
            arrangedSubviews: [
                titleLabel,
                valueLabel
            ]
        )

        textStack.axis = .vertical
        textStack.spacing = 5

        let rowStack = UIStackView(
            arrangedSubviews: [
                iconView,
                textStack
            ]
        )

        rowStack.axis = .horizontal
        rowStack.alignment = .center
        rowStack.spacing = 14
        rowStack.translatesAutoresizingMaskIntoConstraints = false

        container.addSubview(rowStack)

        NSLayoutConstraint.activate([

            iconView.widthAnchor.constraint(
                equalToConstant: 25
            ),

            iconView.heightAnchor.constraint(
                equalToConstant: 25
            ),

            rowStack.topAnchor.constraint(
                equalTo: container.topAnchor,
                constant: 16
            ),

            rowStack.leadingAnchor.constraint(
                equalTo: container.leadingAnchor,
                constant: 16
            ),

            rowStack.trailingAnchor.constraint(
                equalTo: container.trailingAnchor,
                constant: -16
            ),

            rowStack.bottomAnchor.constraint(
                equalTo: container.bottomAnchor,
                constant: -16
            )
        ])

        return container
    }

    // MARK: - Open PDF Button

    private func setupOpenPDFButton() {

        openPDFButton.setTitle(
            "Open PDF Report",
            for: .normal
        )

        openPDFButton.setImage(
            UIImage(systemName: "doc.text.magnifyingglass"),
            for: .normal
        )

        openPDFButton.tintColor = .white
        openPDFButton.setTitleColor(.white, for: .normal)

        openPDFButton.titleLabel?.font = .systemFont(
            ofSize: 16,
            weight: .semibold
        )

        openPDFButton.backgroundColor = .systemBlue
        openPDFButton.layer.cornerRadius = 12
        openPDFButton.configuration = nil

        openPDFButton.contentEdgeInsets = UIEdgeInsets(
            top: 16,
            left: 20,
            bottom: 16,
            right: 20
        )

        openPDFButton.addTarget(
            self,
            action: #selector(openPDFTapped),
            for: .touchUpInside
        )

        contentStack.addArrangedSubview(openPDFButton)
    }

    // MARK: - PDF Validation

    private func validatePDF() -> PDFDocument? {

        guard
            let pdfURL,
            FileManager.default.fileExists(atPath: pdfURL.path),
            let document = PDFDocument(url: pdfURL),
            document.pageCount > 0
        else {
            return nil
        }

        return document
    }

    // MARK: - Extract Report ID

    private func extractReportID(from document: PDFDocument) -> String {

        guard let pdfText = document.string else {
            return "Not available"
        }

        let lines = pdfText.components(separatedBy: .newlines)

        for (index, line) in lines.enumerated() {

            let trimmedLine = line.trimmingCharacters(
                in: .whitespacesAndNewlines
            )

            guard trimmedLine.localizedCaseInsensitiveContains("Report ID") else {
                continue
            }

            if let separatorIndex = trimmedLine.firstIndex(of: ":") {

                let extractedValue = String(
                    trimmedLine[trimmedLine.index(after: separatorIndex)...]
                )
                .trimmingCharacters(in: .whitespacesAndNewlines)

                if !extractedValue.isEmpty {
                    return extractedValue
                }
            }

            // Also support a format where the ID is on the next line.

            if lines.indices.contains(index + 1) {

                let nextLine = lines[index + 1].trimmingCharacters(
                    in: .whitespacesAndNewlines
                )

                if !nextLine.isEmpty {
                    return nextLine
                }
            }
        }

        return "Not available"
    }

    // MARK: - Detect Report Type

    private func detectReportType(
        from document: PDFDocument,
        url: URL
    ) -> String {

        let fileName = url.deletingPathExtension().lastPathComponent
        let lowercasedName = fileName.lowercased()
        let lowercasedText = (document.string ?? "").lowercased()

        let isStatisticsReport =
            lowercasedName.contains("statistics") ||
            lowercasedText.contains("verification statistics") ||
            lowercasedText.contains("success rate") ||
            lowercasedText.contains("total records")

        return isStatisticsReport
            ? "Statistics Report"
            : "History Report"
    }

    // MARK: - Load Report Details

    private func loadReportDetails() {

        guard let pdfURL else {
            showInvalidPDF()
            return
        }

        fileNameValueLabel.text =
            pdfURL.deletingPathExtension().lastPathComponent

        caseNumberValueLabel.text = caseNumber.isEmpty
            ? "Unavailable"
            : caseNumber

        let attributes = try? FileManager.default.attributesOfItem(
            atPath: pdfURL.path
        )

        if let creationDate = attributes?[.creationDate] as? Date {

            dateValueLabel.text = dateFormatter.string(
                from: creationDate
            )

        } else {

            dateValueLabel.text = "Unavailable"
        }

        if let fileSize = attributes?[.size] as? NSNumber {

            fileSizeValueLabel.text = ByteCountFormatter.string(
                fromByteCount: fileSize.int64Value,
                countStyle: .file
            )

        } else {

            fileSizeValueLabel.text = "Unavailable"
        }

        if let document = validatePDF() {

            isPDFValid = true

            reportIDValueLabel.text = extractReportID(
                from: document
            )

            reportTypeValueLabel.text = detectReportType(
                from: document,
                url: pdfURL
            )

            pageCountValueLabel.text = "\(document.pageCount) pages"

            validationStatusLabel.text = "Valid PDF"
            validationStatusLabel.textColor = .systemGreen

            openPDFButton.isEnabled = true
            openPDFButton.alpha = 1.0

        } else {

            reportIDValueLabel.text = "Unavailable"
            reportTypeValueLabel.text = "Unavailable"

            showInvalidPDF()
        }
    }

    // MARK: - Invalid PDF

    private func showInvalidPDF() {

        isPDFValid = false

        pageCountValueLabel.text = "Unavailable"

        validationStatusLabel.text = "Invalid PDF"
        validationStatusLabel.textColor = .systemRed

        openPDFButton.isEnabled = false
        openPDFButton.alpha = 0.5
    }

    // MARK: - Open PDF Action

    @objc private func openPDFTapped() {

        guard
            isPDFValid,
            let pdfURL,
            validatePDF() != nil
        else {

            showInvalidPDF()
            return
        }

        let previewController =
            EvidenceVerificationPDFPreviewViewController()

        previewController.pdfURL = pdfURL

        navigationController?.pushViewController(
            previewController,
            animated: true
        )
    }
}

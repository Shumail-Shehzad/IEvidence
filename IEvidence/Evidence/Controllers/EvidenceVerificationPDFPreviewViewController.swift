
import UIKit
import PDFKit

final class EvidenceVerificationPDFPreviewViewController: UIViewController {

    // MARK: - Properties

    var pdfURL: URL!

    private let pdfView = PDFView()

    private var shareButton: UIBarButtonItem?

    // MARK: - View Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()

        title = "PDF Preview"
        view.backgroundColor = .systemBackground

        setupPDFView()
        loadPDF()
        setupShareButton()
    }

    // MARK: - PDF View

    private func setupPDFView() {

        pdfView.translatesAutoresizingMaskIntoConstraints = false

        pdfView.autoScales = true
        pdfView.displayMode = .singlePageContinuous
        pdfView.displayDirection = .vertical
        pdfView.backgroundColor = .secondarySystemBackground

        view.addSubview(pdfView)

        NSLayoutConstraint.activate([

            pdfView.topAnchor.constraint(
                equalTo: view.safeAreaLayoutGuide.topAnchor
            ),

            pdfView.leadingAnchor.constraint(
                equalTo: view.leadingAnchor
            ),

            pdfView.trailingAnchor.constraint(
                equalTo: view.trailingAnchor
            ),

            pdfView.bottomAnchor.constraint(
                equalTo: view.bottomAnchor
            )
        ])
    }

    // MARK: - Load PDF

    private func loadPDF() {

        guard
            let pdfURL = pdfURL,
            FileManager.default.fileExists(atPath: pdfURL.path),
            let document = PDFDocument(url: pdfURL),
            document.pageCount > 0
        else {

            showAlert(
                title: "Preview Failed",
                message: "The verification PDF could not be opened."
            )

            return
        }

        pdfView.document = document
    }

    // MARK: - Share Button

    private func setupShareButton() {

        let button = UIBarButtonItem(
            barButtonSystemItem: .action,
            target: self,
            action: #selector(sharePDFTapped)
        )

        shareButton = button

        navigationItem.rightBarButtonItem = button
    }

    // MARK: - Share PDF

    @objc private func sharePDFTapped() {

        guard
            let pdfURL = pdfURL,
            FileManager.default.fileExists(atPath: pdfURL.path),
            pdfView.document != nil
        else {

            showAlert(
                title: "Sharing Failed",
                message: "The PDF file is unavailable. Please generate the report again."
            )

            return
        }

        shareButton?.isEnabled = false

        let shareItem = PDFShareItemSource(
            pdfURL: pdfURL
        )

        let activityController = UIActivityViewController(
            activityItems: [shareItem],
            applicationActivities: nil
        )

        // MARK: iPad Support

        if let popover = activityController.popoverPresentationController {

            popover.barButtonItem = shareButton
        }

        // MARK: Share Completion

        activityController.completionWithItemsHandler = {
            [weak self] activityType, completed, _, error in

            DispatchQueue.main.async {

                guard let self = self else { return }

                self.shareButton?.isEnabled = true

                if let error = error {

                    self.showAlert(
                        title: "Sharing Failed",
                        message: error.localizedDescription
                    )

                    return
                }

                if completed {

                    self.showAlert(
                        title: "Report Shared",
                        message: "Your verification PDF report was shared successfully."
                    )
                }
            }
        }

        present(
            activityController,
            animated: true
        )
    }

    // MARK: - Alert

    private func showAlert(
        title: String,
        message: String
    ) {

        let alert = UIAlertController(
            title: title,
            message: message,
            preferredStyle: .alert
        )

        alert.addAction(
            UIAlertAction(
                title: "OK",
                style: .default
            )
        )

        present(
            alert,
            animated: true
        )
    }
}

// MARK: - PDF Share Item Source

final class PDFShareItemSource: NSObject, UIActivityItemSource {

    private let pdfURL: URL

    init(pdfURL: URL) {
        self.pdfURL = pdfURL
        super.init()
    }

    func activityViewControllerPlaceholderItem(
        _ activityViewController: UIActivityViewController
    ) -> Any {

        return pdfURL
    }

    func activityViewController(
        _ activityViewController: UIActivityViewController,
        itemForActivityType activityType: UIActivity.ActivityType?
    ) -> Any? {

        return pdfURL
    }

    func activityViewController(
        _ activityViewController: UIActivityViewController,
        subjectForActivityType activityType: UIActivity.ActivityType?
    ) -> String {

        return "iEvidence - Verification Report"
    }
}

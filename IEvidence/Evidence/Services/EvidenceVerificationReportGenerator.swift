
import UIKit

final class EvidenceVerificationReportGenerator {

    static let shared = EvidenceVerificationReportGenerator()

    private init() {}

    // MARK: - Generate Verification PDF

    func generateReport(
        caseNumber: String,
        records: [ChainOfCustodyModel]
    ) -> URL? {

        let reportID = UUID().uuidString

        // Include only verification records belonging to this case.
        let verificationRecords = records
            .filter {
                $0.caseNumber == caseNumber &&
                (
                    $0.action == "Evidence Integrity Verified" ||
                    $0.action == "Evidence Integrity Verification Failed"
                )
            }
            .sorted {
                $0.date > $1.date
            }

        let verifiedCount = verificationRecords.filter {
            $0.action == "Evidence Integrity Verified"
        }.count

        let failedCount = verificationRecords.filter {
            $0.action == "Evidence Integrity Verification Failed"
        }.count

        let pageBounds = CGRect(
            x: 0,
            y: 0,
            width: 595,
            height: 842
        )

        let renderer = UIGraphicsPDFRenderer(
            bounds: pageBounds
        )

        let fileName = "Verification_History_\(reportID).pdf"

        // MARK: - Reports Directory

        guard let documentsURL = FileManager.default.urls(
            for: .documentDirectory,
            in: .userDomainMask
        ).first else {
            return nil
        }

        let reportsDirectory = documentsURL
            .appendingPathComponent("EvidenceVerificationReports")

        do {
            try FileManager.default.createDirectory(
                at: reportsDirectory,
                withIntermediateDirectories: true,
                attributes: nil
            )
        } catch {
            print("PDF directory error: \(error.localizedDescription)")
            return nil
        }

        let fileURL = reportsDirectory.appendingPathComponent(fileName)

        // MARK: - Text Attributes

        let titleAttributes: [NSAttributedString.Key: Any] = [
            .font: UIFont.boldSystemFont(ofSize: 22),
            .foregroundColor: UIColor.black
        ]

        let headingAttributes: [NSAttributedString.Key: Any] = [
            .font: UIFont.boldSystemFont(ofSize: 15),
            .foregroundColor: UIColor.black
        ]

        let bodyAttributes: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 10),
            .foregroundColor: UIColor.darkGray
        ]

        let verifiedAttributes: [NSAttributedString.Key: Any] = [
            .font: UIFont.boldSystemFont(ofSize: 11),
            .foregroundColor: UIColor.systemGreen
        ]

        let failedAttributes: [NSAttributedString.Key: Any] = [
            .font: UIFont.boldSystemFont(ofSize: 11),
            .foregroundColor: UIColor.systemRed
        ]

        let dateFormatter = DateFormatter()
        dateFormatter.dateStyle = .medium
        dateFormatter.timeStyle = .medium

        let leftMargin: CGFloat = 40
        let rightMargin: CGFloat = 40

        let contentWidth = pageBounds.width - leftMargin - rightMargin

        // MARK: - Generate PDF

        do {
            try renderer.writePDF(to: fileURL) { context in

                var currentY: CGFloat = 40

                // MARK: - Start Page

                func startPage() {

                    context.beginPage()

                    currentY = 40

                    "iEvidence".draw(
                        at: CGPoint(
                            x: leftMargin,
                            y: currentY
                        ),
                        withAttributes: titleAttributes
                    )

                    currentY += 32

                    "DIGITAL EVIDENCE VERIFICATION REPORT".draw(
                        at: CGPoint(
                            x: leftMargin,
                            y: currentY
                        ),
                        withAttributes: headingAttributes
                    )

                    currentY += 30
                }

                // MARK: - Draw Text with Automatic Pagination

                func drawText(
                    _ text: String,
                    attributes: [NSAttributedString.Key: Any],
                    spacing: CGFloat = 8
                ) {

                    let attributedText = NSAttributedString(
                        string: text,
                        attributes: attributes
                    )

                    let boundingRect = attributedText.boundingRect(
                        with: CGSize(
                            width: contentWidth,
                            height: CGFloat.greatestFiniteMagnitude
                        ),
                        options: [
                            .usesLineFragmentOrigin,
                            .usesFontLeading
                        ],
                        context: nil
                    )

                    let textHeight = max(
                        ceil(boundingRect.height),
                        14
                    )

                    if currentY + textHeight + spacing > 790 {
                        startPage()
                    }

                    attributedText.draw(
                        in: CGRect(
                            x: leftMargin,
                            y: currentY,
                            width: contentWidth,
                            height: textHeight + 4
                        )
                    )

                    currentY += textHeight + spacing
                }

                // MARK: - Begin First Page

                startPage()

                // MARK: - Report Information

                drawText(
                    "Report ID: \(reportID)",
                    attributes: headingAttributes
                )

                drawText(
                    "Case Number: \(caseNumber)",
                    attributes: headingAttributes
                )

                drawText(
                    "Generated: \(dateFormatter.string(from: Date()))",
                    attributes: bodyAttributes
                )

                drawText(
                    "Total Verification Records: \(verificationRecords.count)",
                    attributes: bodyAttributes
                )

                drawText(
                    "Successfully Verified: \(verifiedCount)",
                    attributes: verifiedAttributes
                )

                drawText(
                    "Failed Verification: \(failedCount)",
                    attributes: failedAttributes
                )

                currentY += 12

                // MARK: - Verification History

                drawText(
                    "VERIFICATION HISTORY",
                    attributes: headingAttributes
                )

                if verificationRecords.isEmpty {

                    drawText(
                        "No evidence integrity verification records were found for this case.",
                        attributes: bodyAttributes
                    )

                } else {

                    for (index, record) in verificationRecords.enumerated() {

                        let isVerified =
                            record.action == "Evidence Integrity Verified"

                        let result = isVerified
                            ? "SUCCESSFUL"
                            : "FAILED"

                        let resultAttributes = isVerified
                            ? verifiedAttributes
                            : failedAttributes

                        drawText(
                            "RECORD \(index + 1)",
                            attributes: headingAttributes,
                            spacing: 5
                        )

                        drawText(
                            "Result: \(result)",
                            attributes: resultAttributes
                        )

                        drawText(
                            "Evidence ID: \(record.evidenceID.uuidString)",
                            attributes: bodyAttributes
                        )

                        drawText(
                            "Case Number: \(record.caseNumber)",
                            attributes: bodyAttributes
                        )

                        drawText(
                            "Date: \(dateFormatter.string(from: record.date))",
                            attributes: bodyAttributes
                        )

                        drawText(
                            "Performed By: \(record.performedBy)",
                            attributes: bodyAttributes
                        )

                        drawText(
                            "Details: \(record.details)",
                            attributes: bodyAttributes
                        )

                        currentY += 12
                    }
                }

                // MARK: - Report Footer

                drawText(
                    "END OF VERIFICATION REPORT",
                    attributes: headingAttributes
                )

                drawText(
                    "This report contains locally recorded evidence integrity verification events. It is not a blockchain transaction certificate.",
                    attributes: bodyAttributes
                )
            }

            return fileURL

        } catch {

            print(
                "PDF generation failed: \(error.localizedDescription)"
            )

            return nil
        }
    }
}

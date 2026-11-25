
import UIKit

final class EvidenceVerificationStatisticsReportGenerator {

    static let shared = EvidenceVerificationStatisticsReportGenerator()

    private init() {}

    // MARK: - Generate Statistics PDF

    func generateReport(
        caseNumber: String,
        totalRecords: Int,
        verifiedRecords: Int,
        failedRecords: Int,
        successRate: Double
    ) -> URL? {

        let reportID = UUID().uuidString

        let fileManager = FileManager.default

        guard let documentsURL = fileManager.urls(
            for: .documentDirectory,
            in: .userDomainMask
        ).first else {
            return nil
        }

        let reportsFolder = documentsURL.appendingPathComponent(
            "EvidenceVerificationReports",
            isDirectory: true
        )

        do {

            try fileManager.createDirectory(
                at: reportsFolder,
                withIntermediateDirectories: true
            )

        } catch {

            print("Could not create reports folder: \(error)")
            return nil
        }

        let fileURL = reportsFolder.appendingPathComponent(
            "VerificationStatistics_\(reportID).pdf"
        )

        let pageRect = CGRect(
            x: 0,
            y: 0,
            width: 595,
            height: 842
        )

        let renderer = UIGraphicsPDFRenderer(
            bounds: pageRect
        )

        let dateFormatter = DateFormatter()
        dateFormatter.dateStyle = .long
        dateFormatter.timeStyle = .medium

        let generationDate = dateFormatter.string(from: Date())

        let pdfData = renderer.pdfData { context in

            context.beginPage()

            let margin: CGFloat = 45
            let contentWidth = pageRect.width - (margin * 2)

            // MARK: - Background

            UIColor.white.setFill()
            context.cgContext.fill(pageRect)

            // MARK: - Header

            let title = "Verification Statistics Report"

            title.draw(
                in: CGRect(
                    x: margin,
                    y: 65,
                    width: contentWidth,
                    height: 35
                ),
                withAttributes: [
                    .font: UIFont.boldSystemFont(ofSize: 23),
                    .foregroundColor: UIColor.black
                ]
            )

            "Digital Evidence Management System".draw(
                in: CGRect(
                    x: margin,
                    y: 105,
                    width: contentWidth,
                    height: 22
                ),
                withAttributes: [
                    .font: UIFont.systemFont(ofSize: 12),
                    .foregroundColor: UIColor.darkGray
                ]
            )

            // MARK: - Divider

            let dividerPath = UIBezierPath()

            dividerPath.move(
                to: CGPoint(x: margin, y: 145)
            )

            dividerPath.addLine(
                to: CGPoint(
                    x: pageRect.width - margin,
                    y: 145
                )
            )

            UIColor.systemGray4.setStroke()
            dividerPath.lineWidth = 1
            dividerPath.stroke()

            // MARK: - Case Information

            "CASE INFORMATION".draw(
                in: CGRect(
                    x: margin,
                    y: 175,
                    width: contentWidth,
                    height: 22
                ),
                withAttributes: [
                    .font: UIFont.boldSystemFont(ofSize: 13),
                    .foregroundColor: UIColor.darkGray
                ]
            )

            "Case Number: \(caseNumber)".draw(
                in: CGRect(
                    x: margin,
                    y: 210,
                    width: contentWidth,
                    height: 25
                ),
                withAttributes: [
                    .font: UIFont.systemFont(ofSize: 14),
                    .foregroundColor: UIColor.black
                ]
            )

            "Generated: \(generationDate)".draw(
                in: CGRect(
                    x: margin,
                    y: 240,
                    width: contentWidth,
                    height: 25
                ),
                withAttributes: [
                    .font: UIFont.systemFont(ofSize: 12),
                    .foregroundColor: UIColor.darkGray
                ]
            )

            // MARK: - Report ID

            "Report ID: \(reportID)".draw(
                in: CGRect(
                    x: margin,
                    y: 270,
                    width: contentWidth,
                    height: 25
                ),
                withAttributes: [
                    .font: UIFont.boldSystemFont(ofSize: 11),
                    .foregroundColor: UIColor.darkGray
                ]
            )

            // MARK: - Statistics Heading

            "VERIFICATION STATISTICS".draw(
                in: CGRect(
                    x: margin,
                    y: 310,
                    width: contentWidth,
                    height: 25
                ),
                withAttributes: [
                    .font: UIFont.boldSystemFont(ofSize: 15),
                    .foregroundColor: UIColor.darkGray
                ]
            )

            // MARK: - Statistics Cards

            let cardSpacing: CGFloat = 15
            let cardWidth = (contentWidth - cardSpacing) / 2
            let cardHeight: CGFloat = 105

            let cards: [
                (
                    title: String,
                    value: String,
                    color: UIColor
                )
            ] = [

                (
                    "Total Records",
                    "\(totalRecords)",
                    .systemBlue
                ),

                (
                    "Verified",
                    "\(verifiedRecords)",
                    .systemGreen
                ),

                (
                    "Failed",
                    "\(failedRecords)",
                    .systemRed
                ),

                (
                    "Success Rate",
                    String(format: "%.1f%%", successRate),
                    .systemPurple
                )
            ]

            let positions: [CGPoint] = [

                CGPoint(x: margin, y: 355),

                CGPoint(
                    x: margin + cardWidth + cardSpacing,
                    y: 355
                ),

                CGPoint(x: margin, y: 475),

                CGPoint(
                    x: margin + cardWidth + cardSpacing,
                    y: 475
                )
            ]

            for index in cards.indices {

                let card = cards[index]
                let position = positions[index]

                let cardRect = CGRect(
                    x: position.x,
                    y: position.y,
                    width: cardWidth,
                    height: cardHeight
                )

                let cardPath = UIBezierPath(
                    roundedRect: cardRect,
                    cornerRadius: 12
                )

                UIColor.systemGray6.setFill()
                cardPath.fill()

                card.color.setStroke()
                cardPath.lineWidth = 2
                cardPath.stroke()

                card.title.draw(
                    in: CGRect(
                        x: position.x + 15,
                        y: position.y + 18,
                        width: cardWidth - 30,
                        height: 22
                    ),
                    withAttributes: [
                        .font: UIFont.systemFont(
                            ofSize: 13,
                            weight: .medium
                        ),
                        .foregroundColor: UIColor.darkGray
                    ]
                )

                card.value.draw(
                    in: CGRect(
                        x: position.x + 15,
                        y: position.y + 47,
                        width: cardWidth - 30,
                        height: 40
                    ),
                    withAttributes: [
                        .font: UIFont.boldSystemFont(ofSize: 25),
                        .foregroundColor: card.color
                    ]
                )
            }

            // MARK: - Explanation

            "REPORT SUMMARY".draw(
                in: CGRect(
                    x: margin,
                    y: 625,
                    width: contentWidth,
                    height: 22
                ),
                withAttributes: [
                    .font: UIFont.boldSystemFont(ofSize: 13),
                    .foregroundColor: UIColor.darkGray
                ]
            )

            let summaryText = """

            This report summarizes the recorded evidence integrity verification results for the case identified above.

            Verified records represent successful integrity checks. Failed records represent integrity checks that did not succeed.

            Success rate is calculated as the number of successful verification records divided by the total number of verification records.

            """

            let paragraphStyle = NSMutableParagraphStyle()
            paragraphStyle.lineSpacing = 5

            summaryText.draw(
                in: CGRect(
                    x: margin,
                    y: 660,
                    width: contentWidth,
                    height: 115
                ),
                withAttributes: [
                    .font: UIFont.systemFont(ofSize: 11),
                    .foregroundColor: UIColor.darkGray,
                    .paragraphStyle: paragraphStyle
                ]
            )

            // MARK: - Footer

            "iEvidence — Verification Statistics".draw(
                in: CGRect(
                    x: margin,
                    y: 800,
                    width: contentWidth,
                    height: 18
                ),
                withAttributes: [
                    .font: UIFont.systemFont(ofSize: 9),
                    .foregroundColor: UIColor.gray
                ]
            )
        }

        // MARK: - Save PDF

        do {

            try pdfData.write(
                to: fileURL,
                options: .atomic
            )

            return fileURL

        } catch {

            print("Could not save statistics PDF: \(error)")
            return nil
        }
    }
}


import UIKit
import PDFKit
import CoreImage
import CoreImage.CIFilterBuiltins

final class EvidenceReportGenerator {

    static let shared = EvidenceReportGenerator()

    private init() {}

    func generateReport(
        caseDetails: CaseModel,
        evidenceList: [EvidenceModel],
        completion: @escaping (URL?) -> Void
    ) {

        let pageBounds = CGRect(
            x: 0,
            y: 0,
            width: 595,
            height: 842
        )

        let pdfRenderer = UIGraphicsPDFRenderer(
            bounds: pageBounds
        )

        let fileName = "Evidence_Report_\(UUID().uuidString).pdf"

        let reportsDirectory = FileManager.default.urls(
            for: .documentDirectory,
            in: .userDomainMask
        )[0].appendingPathComponent("EvidenceReports")

        do {

            try FileManager.default.createDirectory(
                at: reportsDirectory,
                withIntermediateDirectories: true
            )

            let fileURL = reportsDirectory.appendingPathComponent(
                fileName
            )

            try pdfRenderer.writePDF(to: fileURL) { context in

                context.beginPage()

                var yPosition: CGFloat = 40

                let reportGeneratedDate = Date()
                let reportID = UUID().uuidString

                // MARK: - Fetch Chain of Custody Records

                let custodyRecords =
                    ChainOfCustodyStorage.shared.fetchRecords(
                        forCaseNumber: caseDetails.caseNumber
                    )

                // MARK: - Evidence Type Statistics

                let imageExtensions: Set<String> = [
                    "jpg", "jpeg", "png", "heic",
                    "heif", "gif", "tiff", "tif",
                    "bmp", "webp"
                ]

                let videoExtensions: Set<String> = [
                    "mp4", "mov", "m4v", "avi",
                    "mkv", "3gp", "mpeg", "mpg"
                ]

                let pdfExtensions: Set<String> = [
                    "pdf"
                ]

                let imageCount = evidenceList.filter {
                    imageExtensions.contains(
                        URL(fileURLWithPath: $0.fileName)
                            .pathExtension.lowercased()
                    )
                }.count

                let videoCount = evidenceList.filter {
                    videoExtensions.contains(
                        URL(fileURLWithPath: $0.fileName)
                            .pathExtension.lowercased()
                    )
                }.count

                let pdfCount = evidenceList.filter {
                    pdfExtensions.contains(
                        URL(fileURLWithPath: $0.fileName)
                            .pathExtension.lowercased()
                    )
                }.count

                let otherCount = evidenceList.count
                    - imageCount
                    - videoCount
                    - pdfCount

                // MARK: - Draw Text Function

                func drawText(
                    _ text: String,
                    font: UIFont,
                    color: UIColor = .black
                ) {

                    let attributes: [NSAttributedString.Key: Any] = [
                        .font: font,
                        .foregroundColor: color
                    ]

                    let textRect = CGRect(
                        x: 40,
                        y: yPosition,
                        width: 515,
                        height: 500
                    )

                    let paragraph = NSAttributedString(
                        string: text,
                        attributes: attributes
                    )

                    let textHeight = paragraph.boundingRect(
                        with: CGSize(
                            width: textRect.width,
                            height: .greatestFiniteMagnitude
                        ),
                        options: [.usesLineFragmentOrigin],
                        context: nil
                    ).height

                    if yPosition + textHeight > 800 {

                        context.beginPage()
                        yPosition = 40
                    }

                    paragraph.draw(
                        in: CGRect(
                            x: 40,
                            y: yPosition,
                            width: 515,
                            height: textHeight + 5
                        )
                    )

                    yPosition += textHeight + 10
                }

                // MARK: - Report Header

                drawText(
                    "iEvidence",
                    font: .boldSystemFont(ofSize: 26)
                )

                drawText(
                    "Digital Evidence Management Report",
                    font: .systemFont(ofSize: 15)
                )

                drawText(
                    "Generated: \(reportGeneratedDate.formatted())",
                    font: .systemFont(ofSize: 10),
                    color: .darkGray
                )

                drawText(
                    "Report ID: \(reportID)",
                    font: .systemFont(ofSize: 10),
                    color: .darkGray
                )

                drawText(
                    "Generated (UTC): \(ISO8601DateFormatter().string(from: reportGeneratedDate))",
                    font: .systemFont(ofSize: 10),
                    color: .darkGray
                )

                yPosition += 15

                // MARK: - Case Information

                drawText(
                    "CASE INFORMATION",
                    font: .boldSystemFont(ofSize: 17)
                )

                drawText(
                    "Case Number: \(caseDetails.caseNumber)",
                    font: .systemFont(ofSize: 12)
                )

                drawText(
                    "FIR Number: \(caseDetails.firNumber)",
                    font: .systemFont(ofSize: 12)
                )

                drawText(
                    "Case Title: \(caseDetails.caseTitle)",
                    font: .systemFont(ofSize: 12)
                )

                drawText(
                    "Crime Type: \(caseDetails.crimeType)",
                    font: .systemFont(ofSize: 12)
                )

                drawText(
                    "Description: \(caseDetails.caseDescription)",
                    font: .systemFont(ofSize: 12)
                )

                drawText(
                    "Incident Date: \(caseDetails.incidentDate.formatted())",
                    font: .systemFont(ofSize: 12)
                )

                drawText(
                    "Case Status: \(caseDetails.status)",
                    font: .systemFont(ofSize: 12)
                )

                yPosition += 15

                // MARK: - Evidence Records

                drawText(
                    "EVIDENCE RECORDS",
                    font: .boldSystemFont(ofSize: 17)
                )

                drawText(
                    "Total Evidence: \(evidenceList.count)",
                    font: .systemFont(ofSize: 12)
                )

                // Integrity Counters

                var verifiedCount = 0
                var failedCount = 0

                for (index, evidence) in evidenceList.enumerated() {

                    yPosition += 10

                    drawText(
                        "Evidence \(index + 1)",
                        font: .boldSystemFont(ofSize: 14)
                    )

                    drawText(
                        "Evidence ID: \(evidence.id.uuidString)",
                        font: .systemFont(ofSize: 9)
                    )

                    drawText(
                        "File Name: \(evidence.fileName)",
                        font: .systemFont(ofSize: 11)
                    )

                    drawText(
                        "Description: \(evidence.evidenceDescription)",
                        font: .systemFont(ofSize: 11)
                    )

                    drawText(
                        "Collected: \(evidence.dateCollected.formatted())",
                        font: .systemFont(ofSize: 11)
                    )

                    drawText(
                        "SHA-256: \(evidence.sha256Hash)",
                        font: .systemFont(ofSize: 9)
                    )

                    // MARK: - Integrity Verification

                    let isVerified: Bool

                    do {

                        isVerified = try EvidenceStorage.shared.verifyIntegrity(
                            of: evidence
                        )

                    } catch {

                        isVerified = false

                        print(
                            "Integrity verification error: \(error.localizedDescription)"
                        )
                    }

                    // Update Integrity Counters

                    if isVerified {
                        verifiedCount += 1
                    } else {
                        failedCount += 1
                    }

                    drawText(
                        "Integrity Status: \(isVerified ? "VERIFIED" : "FAILED")",
                        font: .boldSystemFont(ofSize: 11),
                        color: isVerified ? .systemGreen : .systemRed
                    )

                    drawText(
                        "GPS: \(evidence.latitude.map { String($0) } ?? "N/A"), \(evidence.longitude.map { String($0) } ?? "N/A")",
                        font: .systemFont(ofSize: 10)
                    )

                    drawText(
                        "Device: \(evidence.deviceName ?? "N/A")",
                        font: .systemFont(ofSize: 10)
                    )

                    drawText(
                        "iOS Version: \(evidence.iOSVersion ?? "N/A")",
                        font: .systemFont(ofSize: 10)
                    )
                }

                // MARK: - Evidence Collection Summary

                yPosition += 20

                drawText(
                    "EVIDENCE COLLECTION SUMMARY",
                    font: .boldSystemFont(ofSize: 17)
                )

                drawText(
                    "Total Evidence Files: \(evidenceList.count)",
                    font: .boldSystemFont(ofSize: 12)
                )

                drawText(
                    "Total Images: \(imageCount)",
                    font: .systemFont(ofSize: 12)
                )

                drawText(
                    "Total Videos: \(videoCount)",
                    font: .systemFont(ofSize: 12)
                )

                drawText(
                    "Total PDFs: \(pdfCount)",
                    font: .systemFont(ofSize: 12)
                )

                drawText(
                    "Other File Types: \(otherCount)",
                    font: .systemFont(ofSize: 12)
                )

                // MARK: - Evidence Integrity Summary

                yPosition += 20

                drawText(
                    "EVIDENCE INTEGRITY SUMMARY",
                    font: .boldSystemFont(ofSize: 17)
                )

                drawText(
                    "Total Evidence: \(evidenceList.count)",
                    font: .systemFont(ofSize: 12)
                )

                drawText(
                    "Verified Evidence: \(verifiedCount)",
                    font: .boldSystemFont(ofSize: 12),
                    color: .systemGreen
                )

                drawText(
                    "Failed Evidence: \(failedCount)",
                    font: .boldSystemFont(ofSize: 12),
                    color: .systemRed
                )

                // MARK: - Chain of Custody History

                yPosition += 20

                drawText(
                    "CHAIN OF CUSTODY HISTORY",
                    font: .boldSystemFont(ofSize: 17)
                )

                drawText(
                    "Total Audit Records: \(custodyRecords.count)",
                    font: .systemFont(ofSize: 12)
                )

                let dateFormatter = DateFormatter()

                dateFormatter.dateStyle = .medium
                dateFormatter.timeStyle = .medium

                for (index, record) in custodyRecords.enumerated() {

                    yPosition += 10

                    drawText(
                        "Audit Record \(index + 1)",
                        font: .boldSystemFont(ofSize: 13)
                    )

                    drawText(
                        "Action: \(record.action)",
                        font: .systemFont(ofSize: 11)
                    )

                    drawText(
                        "Performed By: \(record.performedBy)",
                        font: .systemFont(ofSize: 11)
                    )

                    drawText(
                        "Date: \(dateFormatter.string(from: record.date))",
                        font: .systemFont(ofSize: 11)
                    )

                    drawText(
                        "Evidence ID: \(record.evidenceID.uuidString)",
                        font: .systemFont(ofSize: 9)
                    )

                    drawText(
                        "Details: \(record.details)",
                        font: .systemFont(ofSize: 11)
                    )
                }

                // MARK: - AI Analysis History

                yPosition += 20

                drawText(
                    "AI ANALYSIS HISTORY",
                    font: .boldSystemFont(ofSize: 17)
                )

                let aiAnalysisRecords = custodyRecords.filter {
                    $0.action == "AI Analysis Requested"
                }

                drawText(
                    "Total AI Analysis Requests: \(aiAnalysisRecords.count)",
                    font: .systemFont(ofSize: 12)
                )

                if aiAnalysisRecords.isEmpty {

                    drawText(
                        "No AI analysis requests have been recorded for this case.",
                        font: .systemFont(ofSize: 11),
                        color: .darkGray
                    )

                } else {

                    for (index, record) in aiAnalysisRecords.enumerated() {

                        yPosition += 10

                        let relatedEvidence = evidenceList.first {
                            $0.id == record.evidenceID
                        }

                        drawText(
                            "AI Analysis Request \(index + 1)",
                            font: .boldSystemFont(ofSize: 13)
                        )

                        drawText(
                            "Evidence ID: \(record.evidenceID.uuidString)",
                            font: .systemFont(ofSize: 9)
                        )

                        drawText(
                            "File Name: \(relatedEvidence?.fileName ?? "Not Available")",
                            font: .systemFont(ofSize: 10)
                        )

                        drawText(
                            "Requested By: \(record.performedBy)",
                            font: .systemFont(ofSize: 11)
                        )

                        drawText(
                            "Request Date: \(dateFormatter.string(from: record.date))",
                            font: .systemFont(ofSize: 11)
                        )

                        drawText(
                            "Request Details: \(record.details)",
                            font: .systemFont(ofSize: 11)
                        )
                    }
                }

                // MARK: - Blockchain Verification History

                yPosition += 20

                drawText(
                    "BLOCKCHAIN VERIFICATION HISTORY",
                    font: .boldSystemFont(ofSize: 17)
                )

                let blockchainRecords = custodyRecords.filter {
                    $0.action == "Blockchain Verification Requested"
                }

                drawText(
                    "Total Blockchain Verification Requests: \(blockchainRecords.count)",
                    font: .systemFont(ofSize: 12)
                )

                if blockchainRecords.isEmpty {

                    drawText(
                        "No blockchain verification requests have been recorded for this case.",
                        font: .systemFont(ofSize: 11),
                        color: .darkGray
                    )

                } else {

                    for (index, record) in blockchainRecords.enumerated() {

                        yPosition += 10

                        let relatedEvidence = evidenceList.first {
                            $0.id == record.evidenceID
                        }

                        drawText(
                            "Blockchain Verification Request \(index + 1)",
                            font: .boldSystemFont(ofSize: 13)
                        )

                        drawText(
                            "Evidence ID: \(record.evidenceID.uuidString)",
                            font: .systemFont(ofSize: 9)
                        )

                        drawText(
                            "File Name: \(relatedEvidence?.fileName ?? "Not Available")",
                            font: .systemFont(ofSize: 10)
                        )

                        drawText(
                            "Requested By: \(record.performedBy)",
                            font: .systemFont(ofSize: 11)
                        )

                        drawText(
                            "Request Date: \(dateFormatter.string(from: record.date))",
                            font: .systemFont(ofSize: 11)
                        )

                        drawText(
                            "Request Details: \(record.details)",
                            font: .systemFont(ofSize: 11)
                        )
                    }
                }

                // MARK: - QR Code Verification

                yPosition += 20

                drawText(
                    "QR CODE VERIFICATION",
                    font: .boldSystemFont(ofSize: 17)
                )

                let evidenceIDs = evidenceList.map {
                    $0.id.uuidString
                }

                let evidenceHashes = evidenceList.map {
                    $0.sha256Hash
                }

                let qrData: [String: Any] = [

                    "reportID": reportID,

                    "caseNumber": caseDetails.caseNumber,

                    "evidenceIDs": evidenceIDs,

                    "sha256Hashes": evidenceHashes,

                    "generatedDateUTC": ISO8601DateFormatter().string(
                        from: reportGeneratedDate
                    )
                ]

                if let jsonData = try? JSONSerialization.data(
                    withJSONObject: qrData,
                    options: [.sortedKeys]
                ),
                let qrText = String(
                    data: jsonData,
                    encoding: .utf8
                ),
                let qrImage = generateQRCode(from: qrText) {

                    let qrSize: CGFloat = 150

                    if yPosition + qrSize + 40 > 800 {

                        context.beginPage()
                        yPosition = 40
                    }

                    qrImage.draw(
                        in: CGRect(
                            x: (pageBounds.width - qrSize) / 2,
                            y: yPosition,
                            width: qrSize,
                            height: qrSize
                        )
                    )

                    yPosition += qrSize + 15

                    drawText(
                        "Scan to view case and evidence verification details.",
                        font: .systemFont(ofSize: 10),
                        color: .darkGray
                    )

                } else {

                    drawText(
                        "QR code generation failed.",
                        font: .systemFont(ofSize: 11),
                        color: .systemRed
                    )
                }

                // MARK: - Report Footer

                yPosition += 20

                drawText(
                    "END OF REPORT",
                    font: .boldSystemFont(ofSize: 14)
                )
            }

            completion(fileURL)

        } catch {

            print(
                "PDF Report Error: \(error.localizedDescription)"
            )

            completion(nil)
        }
    }

    // MARK: - Generate QR Code

    private func generateQRCode(from text: String) -> UIImage? {

        let filter = CIFilter.qrCodeGenerator()

        filter.message = Data(text.utf8)
        filter.correctionLevel = "M"

        guard let outputImage = filter.outputImage else {
            return nil
        }

        let scaledImage = outputImage.transformed(
            by: CGAffineTransform(scaleX: 6, y: 6)
        )

        let context = CIContext()

        guard let cgImage = context.createCGImage(
            scaledImage,
            from: scaledImage.extent
        ) else {
            return nil
        }

        return UIImage(cgImage: cgImage)
    }
}

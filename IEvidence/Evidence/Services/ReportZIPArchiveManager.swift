
import Foundation
import CryptoKit

final class ReportZIPArchiveManager {

    // MARK: - ZIP Entry

    private struct ZIPEntry {
        let fileName: Data
        let crc32: UInt32
        let fileSize: UInt32
        let localHeaderOffset: UInt32
        let modificationTime: UInt16
        let modificationDate: UInt16
    }

    // MARK: - Create ZIP Archive

    static func createArchive(
        from fileURLs: [URL],
        caseNumber: String = ""
    ) throws -> URL {

        guard !fileURLs.isEmpty else {
            throw ArchiveError.noFiles
        }

        guard fileURLs.count < Int(UInt16.max) else {
            throw ArchiveError.tooManyFiles
        }

        var archiveData = Data()
        var entries: [ZIPEntry] = []
        var manifestLines: [String] = []

        let exportDate = Date()

        let isoFormatter = ISO8601DateFormatter()
        isoFormatter.formatOptions = [
            .withInternetDateTime,
            .withFractionalSeconds
        ]

        // MARK: - Manifest Header

        manifestLines.append("iEvidence - Evidence Report Manifest")
        manifestLines.append("-------------------------------------")
        manifestLines.append(
            "Case Number: \(caseNumber.isEmpty ? "Not Provided" : caseNumber)"
        )
        manifestLines.append(
            "Export Date (UTC): \(isoFormatter.string(from: exportDate))"
        )
        manifestLines.append("")

        // MARK: - Add PDF Reports

        var exportedReportCount = 0
        var usedFileNames = Set<String>()

        for fileURL in fileURLs {

            guard FileManager.default.fileExists(
                atPath: fileURL.path
            ) else {
                throw ArchiveError.missingFile(
                    fileURL.lastPathComponent
                )
            }

            let fileData = try Data(
                contentsOf: fileURL,
                options: .mappedIfSafe
            )

            guard fileData.count <= Int(UInt32.max) else {
                throw ArchiveError.fileTooLarge
            }

            // MARK: - Prevent Duplicate ZIP Filenames

            let originalName = fileURL.lastPathComponent
            var finalName = originalName
            var counter = 1

            while usedFileNames.contains(finalName) ||
                    finalName == "iEvidence_Manifest.txt" {

                let name = (originalName as NSString).deletingPathExtension
                let ext = (originalName as NSString).pathExtension

                if ext.isEmpty {
                    finalName = "\(name)_\(counter)"
                } else {
                    finalName = "\(name)_\(counter).\(ext)"
                }

                counter += 1
            }

            usedFileNames.insert(finalName)

            let fileNameData = Data(finalName.utf8)

            guard fileNameData.count <= Int(UInt16.max) else {
                throw ArchiveError.invalidFileName
            }

            // Calculate SHA-256 hash of original PDF data.

            let hash = SHA256.hash(data: fileData)

            let hashString = hash
                .map { String(format: "%02x", $0) }
                .joined()

            manifestLines.append("Report: \(finalName)")
            manifestLines.append("SHA-256: \(hashString)")
            manifestLines.append("")

            try appendFile(
                fileName: fileNameData,
                fileData: fileData,
                date: exportDate,
                to: &archiveData,
                entries: &entries
            )

            exportedReportCount += 1
        }

        guard exportedReportCount > 0 else {
            throw ArchiveError.noFiles
        }

        // MARK: - Add Manifest File

        manifestLines.append("-------------------------------------")
        manifestLines.append(
            "Total Reports Exported: \(exportedReportCount)"
        )
        manifestLines.append("")

        manifestLines.append(
            "Note: SHA-256 hashes are calculated from the PDF file contents at export time."
        )

        let manifestContent = manifestLines.joined(separator: "\n")

        guard let manifestData = manifestContent.data(
            using: .utf8
        ) else {
            throw ArchiveError.manifestCreationFailed
        }

        let manifestFileName = Data(
            "iEvidence_Manifest.txt".utf8
        )

        try appendFile(
            fileName: manifestFileName,
            fileData: manifestData,
            date: exportDate,
            to: &archiveData,
            entries: &entries
        )

        // MARK: - Central Directory

        guard archiveData.count <= Int(UInt32.max) else {
            throw ArchiveError.archiveTooLarge
        }

        let centralDirectoryOffset = UInt32(
            archiveData.count
        )

        for entry in entries {

            appendLE(UInt32(0x02014B50), to: &archiveData)
            appendLE(UInt16(20), to: &archiveData)
            appendLE(UInt16(20), to: &archiveData)
            appendLE(UInt16(0x0800), to: &archiveData)
            appendLE(UInt16(0), to: &archiveData)

            appendLE(entry.modificationTime, to: &archiveData)
            appendLE(entry.modificationDate, to: &archiveData)

            appendLE(entry.crc32, to: &archiveData)
            appendLE(entry.fileSize, to: &archiveData)
            appendLE(entry.fileSize, to: &archiveData)

            appendLE(
                UInt16(entry.fileName.count),
                to: &archiveData
            )

            appendLE(UInt16(0), to: &archiveData)
            appendLE(UInt16(0), to: &archiveData)
            appendLE(UInt16(0), to: &archiveData)
            appendLE(UInt16(0), to: &archiveData)

            appendLE(UInt32(0), to: &archiveData)
            appendLE(entry.localHeaderOffset, to: &archiveData)

            archiveData.append(entry.fileName)
        }

        guard archiveData.count <= Int(UInt32.max) else {
            throw ArchiveError.archiveTooLarge
        }

        let centralDirectorySize = UInt32(
            archiveData.count - Int(centralDirectoryOffset)
        )

        // MARK: - End of Central Directory

        appendLE(UInt32(0x06054B50), to: &archiveData)
        appendLE(UInt16(0), to: &archiveData)
        appendLE(UInt16(0), to: &archiveData)

        appendLE(UInt16(entries.count), to: &archiveData)
        appendLE(UInt16(entries.count), to: &archiveData)

        appendLE(centralDirectorySize, to: &archiveData)
        appendLE(centralDirectoryOffset, to: &archiveData)

        appendLE(UInt16(0), to: &archiveData)

        // MARK: - Save ZIP File

        let formatter = DateFormatter()
        formatter.dateFormat = "yyyyMMdd_HHmmss"
        formatter.timeZone = TimeZone(secondsFromGMT: 0)

        let uniqueID = UUID().uuidString.prefix(8)

        let archiveName =
            "iEvidence_Reports_\(formatter.string(from: exportDate))_\(uniqueID).zip"

        let archiveURL = FileManager.default.temporaryDirectory
            .appendingPathComponent(archiveName)

        try archiveData.write(
            to: archiveURL,
            options: .atomic
        )

        return archiveURL
    }

    // MARK: - Append File to ZIP

    private static func appendFile(
        fileName: Data,
        fileData: Data,
        date: Date,
        to archiveData: inout Data,
        entries: inout [ZIPEntry]
    ) throws {

        guard fileName.count <= Int(UInt16.max) else {
            throw ArchiveError.invalidFileName
        }

        guard fileData.count <= Int(UInt32.max) else {
            throw ArchiveError.fileTooLarge
        }

        guard archiveData.count <= Int(UInt32.max) else {
            throw ArchiveError.archiveTooLarge
        }

        guard entries.count < Int(UInt16.max) else {
            throw ArchiveError.tooManyFiles
        }

        let checksum = crc32(fileData)
        let fileSize = UInt32(fileData.count)
        let offset = UInt32(archiveData.count)

        let dateValues = dosDateAndTime(for: date)

        // Local File Header

        appendLE(UInt32(0x04034B50), to: &archiveData)
        appendLE(UInt16(20), to: &archiveData)
        appendLE(UInt16(0x0800), to: &archiveData)
        appendLE(UInt16(0), to: &archiveData)

        appendLE(dateValues.time, to: &archiveData)
        appendLE(dateValues.date, to: &archiveData)

        appendLE(checksum, to: &archiveData)
        appendLE(fileSize, to: &archiveData)
        appendLE(fileSize, to: &archiveData)

        appendLE(UInt16(fileName.count), to: &archiveData)
        appendLE(UInt16(0), to: &archiveData)

        archiveData.append(fileName)
        archiveData.append(fileData)

        entries.append(
            ZIPEntry(
                fileName: fileName,
                crc32: checksum,
                fileSize: fileSize,
                localHeaderOffset: offset,
                modificationTime: dateValues.time,
                modificationDate: dateValues.date
            )
        )

        guard archiveData.count <= Int(UInt32.max) else {
            throw ArchiveError.archiveTooLarge
        }
    }

    // MARK: - CRC32

    private static func crc32(_ data: Data) -> UInt32 {

        var crc: UInt32 = 0xFFFFFFFF

        for byte in data {

            crc ^= UInt32(byte)

            for _ in 0..<8 {

                if (crc & 1) != 0 {
                    crc = (crc >> 1) ^ 0xEDB88320
                } else {
                    crc >>= 1
                }
            }
        }

        return ~crc
    }

    // MARK: - DOS Date and Time

    private static func dosDateAndTime(
        for date: Date
    ) -> (time: UInt16, date: UInt16) {

        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!

        let components = calendar.dateComponents(
            [.year, .month, .day, .hour, .minute, .second],
            from: date
        )

        let year = max(
            1980,
            min(2107, components.year ?? 1980)
        )

        let month = components.month ?? 1
        let day = components.day ?? 1
        let hour = components.hour ?? 0
        let minute = components.minute ?? 0
        let second = components.second ?? 0

        let dosTime = UInt16(
            (hour << 11) |
            (minute << 5) |
            (second / 2)
        )

        let dosDate = UInt16(
            ((year - 1980) << 9) |
            (month << 5) |
            day
        )

        return (dosTime, dosDate)
    }

    // MARK: - Append Little Endian Values

    private static func appendLE<T: FixedWidthInteger>(
        _ value: T,
        to data: inout Data
    ) {

        var littleEndianValue = value.littleEndian

        withUnsafeBytes(of: &littleEndianValue) { bytes in
            data.append(contentsOf: bytes)
        }
    }

    // MARK: - Errors

    private enum ArchiveError: LocalizedError {

        case noFiles
        case tooManyFiles
        case fileTooLarge
        case invalidFileName
        case archiveTooLarge
        case manifestCreationFailed
        case missingFile(String)

        var errorDescription: String? {

            switch self {

            case .noFiles:
                return "No PDF reports were available to export."

            case .tooManyFiles:
                return "Too many files to include in one ZIP archive."

            case .fileTooLarge:
                return "One of the files is too large to archive."

            case .invalidFileName:
                return "A file has an invalid filename."

            case .archiveTooLarge:
                return "The ZIP archive exceeds the supported size."

            case .manifestCreationFailed:
                return "The evidence report manifest could not be created."

            case .missingFile(let fileName):
                return "The report file is missing: \(fileName)"
            }
        }
    }
}

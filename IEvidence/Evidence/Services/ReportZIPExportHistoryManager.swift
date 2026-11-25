
import Foundation

// MARK: - ZIP Export History Model

struct ReportZIPExportRecord: Codable, Identifiable {

    let id: UUID
    let zipFileName: String
    let caseNumber: String
    let exportDate: Date
    let reportCount: Int
    let exportType: String

    init(
        zipFileName: String,
        caseNumber: String,
        reportCount: Int,
        exportType: String
    ) {

        self.id = UUID()
        self.zipFileName = zipFileName
        self.caseNumber = caseNumber
        self.exportDate = Date()
        self.reportCount = reportCount
        self.exportType = exportType
    }
}

// MARK: - ZIP Export History Manager

final class ReportZIPExportHistoryManager {

    static let shared = ReportZIPExportHistoryManager()

    private let storageKey = "savedZIPExportHistory"

    private init() {}

    // MARK: - Save Export Record

    func saveRecord(_ record: ReportZIPExportRecord) {

        var records = fetchAllRecords()

        records.insert(record, at: 0)

        do {

            let encodedData = try JSONEncoder().encode(records)

            UserDefaults.standard.set(
                encodedData,
                forKey: storageKey
            )

        } catch {

            print("ZIP export history save failed: \(error)")
        }
    }

    // MARK: - Fetch All Records

    func fetchAllRecords() -> [ReportZIPExportRecord] {

        guard let data = UserDefaults.standard.data(
            forKey: storageKey
        ) else {
            return []
        }

        do {

            return try JSONDecoder().decode(
                [ReportZIPExportRecord].self,
                from: data
            )

        } catch {

            print("ZIP export history loading failed: \(error)")
            return []
        }
    }

    // MARK: - Fetch Records for a Case

    func fetchRecords(
        forCase caseNumber: String
    ) -> [ReportZIPExportRecord] {

        return fetchAllRecords().filter {
            $0.caseNumber.caseInsensitiveCompare(caseNumber) == .orderedSame
        }
    }

    // MARK: - Delete One Record

    func deleteRecord(withID id: UUID) {

        var records = fetchAllRecords()

        records.removeAll {
            $0.id == id
        }

        saveRecords(records)
    }

    // MARK: - Clear All History for a Case

    func deleteHistory(forCase caseNumber: String) {

        var records = fetchAllRecords()

        records.removeAll {
            $0.caseNumber.caseInsensitiveCompare(caseNumber) == .orderedSame
        }

        saveRecords(records)
    }

    // MARK: - Save Records Internally

    private func saveRecords(
        _ records: [ReportZIPExportRecord]
    ) {

        do {

            let encodedData = try JSONEncoder().encode(records)

            UserDefaults.standard.set(
                encodedData,
                forKey: storageKey
            )

        } catch {

            print("ZIP export history update failed: \(error)")
        }
    }
}

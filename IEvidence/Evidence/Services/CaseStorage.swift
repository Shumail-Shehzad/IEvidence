
import Foundation

class CaseStorage {

    static let shared = CaseStorage()

    private let storageKey = "savedCases"

    private init() {}

    // MARK: - Save a New Case

    func saveCase(_ newCase: CaseModel) {

        var cases = fetchCases()

        cases.insert(newCase, at: 0)

        do {

            let encodedData = try JSONEncoder().encode(cases)

            UserDefaults.standard.set(
                encodedData,
                forKey: storageKey
            )

            print("Case saved successfully")

        } catch {

            print("Error saving case: \(error.localizedDescription)")
        }
    }

    // MARK: - Fetch All Saved Cases

    func fetchCases() -> [CaseModel] {

        guard let savedData = UserDefaults.standard.data(
            forKey: storageKey
        ) else {
            return []
        }

        do {

            return try JSONDecoder().decode(
                [CaseModel].self,
                from: savedData
            )

        } catch {

            print("Error loading cases: \(error.localizedDescription)")

            return []
        }
    }

    // MARK: - Update Case Status

    @discardableResult
    func updateCaseStatus(
        caseNumber: String,
        newStatus: String
    ) -> Bool {

        var cases = fetchCases()

        guard let index = cases.firstIndex(
            where: { $0.caseNumber == caseNumber }
        ) else {
            print("Case not found")
            return false
        }

        cases[index].status = newStatus

        do {

            let encodedData = try JSONEncoder().encode(cases)

            UserDefaults.standard.set(
                encodedData,
                forKey: storageKey
            )

            print("Case status updated successfully")

            return true

        } catch {

            print("Error updating case status: \(error.localizedDescription)")

            return false
        }
    }
}

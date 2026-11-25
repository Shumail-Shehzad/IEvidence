
import UIKit
import Foundation
import CryptoKit

final class EvidenceStorage {

    static let shared = EvidenceStorage()

    private let storageKey = "savedEvidence"

    private init() {}

    // MARK: - Evidence Folder

    private func evidenceFolderURL() -> URL {

        let documentsURL = FileManager.default.urls(
            for: .documentDirectory,
            in: .userDomainMask
        )[0]

        let folderURL = documentsURL.appendingPathComponent(
            "EvidenceFiles",
            isDirectory: true
        )

        if !FileManager.default.fileExists(atPath: folderURL.path) {

            try? FileManager.default.createDirectory(
                at: folderURL,
                withIntermediateDirectories: true
            )
        }

        return folderURL
    }

    // MARK: - Generate SHA-256 Hash

    private func generateSHA256(for data: Data) -> String {

        let hash = SHA256.hash(data: data)

        return hash.map {
            String(format: "%02x", $0)
        }.joined()
    }

    // MARK: - Import Evidence File

    func importEvidenceFile(
        from sourceURL: URL,
        caseNumber: String,
        description: String,
        latitude: Double? = nil,
        longitude: Double? = nil,
        horizontalAccuracy: Double? = nil
    ) throws -> EvidenceModel {

        let folderURL = evidenceFolderURL()

        let fileExtension = sourceURL.pathExtension.isEmpty
            ? "bin"
            : sourceURL.pathExtension

        let fileName = UUID().uuidString + "." + fileExtension

        let destinationURL = folderURL.appendingPathComponent(fileName)

        // Read original evidence file
        let fileData = try Data(contentsOf: sourceURL)

        // Generate SHA-256 hash from original file
        let hashString = generateSHA256(for: fileData)

        // Encrypt original evidence using AES-256-GCM
        let encryptedData = try EvidenceEncryption.encrypt(fileData)

        // Save encrypted evidence
        try encryptedData.write(
            to: destinationURL,
            options: .atomic
        )

        // Protect evidence file
        try FileManager.default.setAttributes(
            [
                .protectionKey: FileProtectionType.complete
            ],
            ofItemAtPath: destinationURL.path
        )

        // Create Evidence Object
        let evidence = EvidenceModel(
            id: UUID(),
            caseNumber: caseNumber,
            fileName: fileName,
            evidenceDescription: description,
            dateCollected: Date(),
            sha256Hash: hashString,
            latitude: latitude,
            longitude: longitude,
            horizontalAccuracy: horizontalAccuracy,
            deviceName: UIDevice.current.model,
            iOSVersion: UIDevice.current.systemVersion,
            appVersion: Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String,
            isEncrypted: true,
            reviewStatus: "Pending Review"
        )

        // Save metadata
        var allEvidence = fetchEvidence()
        allEvidence.append(evidence)

        let encodedData = try JSONEncoder().encode(allEvidence)

        UserDefaults.standard.set(
            encodedData,
            forKey: storageKey
        )

        return evidence
    }

    // MARK: - Fetch Evidence

    func fetchEvidence(for caseNumber: String) -> [EvidenceModel] {

        return fetchEvidence().filter {
            $0.caseNumber == caseNumber
        }
    }

    // MARK: - Fetch Evidence Using ID

    func fetchEvidence(withID id: UUID) -> EvidenceModel? {

        return fetchEvidence().first {
            $0.id == id
        }
    }

    // MARK: - Fetch All Evidence

    private func fetchEvidence() -> [EvidenceModel] {

        guard let savedData = UserDefaults.standard.data(
            forKey: storageKey
        ) else {
            return []
        }

        do {

            return try JSONDecoder().decode(
                [EvidenceModel].self,
                from: savedData
            )

        } catch {

            print("Evidence loading error: \(error)")
            return []
        }
    }

    // MARK: - Update Evidence Review Status

    func updateReviewStatus(
        for evidence: EvidenceModel,
        status: String
    ) throws {

        let allowedStatuses = [
            "Pending Review",
            "Under Review",
            "Verified",
            "Flagged"
        ]

        guard allowedStatuses.contains(status) else {
            throw EvidenceStorageError.invalidReviewStatus
        }

        var allEvidence = fetchEvidence()

        guard let index = allEvidence.firstIndex(
            where: { $0.id == evidence.id }
        ) else {
            throw EvidenceStorageError.evidenceNotFound
        }

        allEvidence[index].reviewStatus = status

        let encodedData = try JSONEncoder().encode(allEvidence)

        UserDefaults.standard.set(
            encodedData,
            forKey: storageKey
        )
    }

    // MARK: - Create Decrypted Temporary Evidence File

    func decryptedFileURL(for evidence: EvidenceModel) throws -> URL {

        let originalURL = fileURL(for: evidence)

        guard FileManager.default.fileExists(
            atPath: originalURL.path
        ) else {
            throw EvidenceStorageError.fileNotFound
        }

        let storedData = try Data(contentsOf: originalURL)

        let originalData: Data

        if evidence.isEncrypted == true {

            originalData = try EvidenceEncryption.decrypt(storedData)

        } else {

            originalData = storedData
        }

        // Verify original evidence
        let currentHash = generateSHA256(for: originalData)

        guard currentHash == evidence.sha256Hash else {
            throw EvidenceStorageError.integrityCheckFailed
        }

        // Create temporary folder
        let temporaryFolder = FileManager.default.temporaryDirectory
            .appendingPathComponent(
                "DecryptedEvidence",
                isDirectory: true
            )

        try FileManager.default.createDirectory(
            at: temporaryFolder,
            withIntermediateDirectories: true
        )

        // Create unique temporary filename
        let temporaryURL = temporaryFolder.appendingPathComponent(
            UUID().uuidString + "." + originalURL.pathExtension
        )

        try originalData.write(
            to: temporaryURL,
            options: .atomic
        )

        // Protect temporary decrypted evidence
        try FileManager.default.setAttributes(
            [
                .protectionKey: FileProtectionType.complete
            ],
            ofItemAtPath: temporaryURL.path
        )

        return temporaryURL
    }

    // MARK: - Evidence File URL

    func fileURL(for evidence: EvidenceModel) -> URL {

        return evidenceFolderURL().appendingPathComponent(
            evidence.fileName
        )
    }

    // MARK: - Verify Evidence Integrity

    func verifyIntegrity(of evidence: EvidenceModel) throws -> Bool {

        let url = fileURL(for: evidence)

        guard FileManager.default.fileExists(atPath: url.path) else {
            throw EvidenceStorageError.fileNotFound
        }

        let storedData = try Data(contentsOf: url)

        let savedHash = evidence.sha256Hash
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()

        // Explicitly encrypted evidence
        if evidence.isEncrypted == true {

            let decryptedData = try EvidenceEncryption.decrypt(storedData)

            let calculatedHash = generateSHA256(for: decryptedData)

            print("Encryption Mode: Encrypted")
            print("Hash Match: \(calculatedHash == savedHash)")

            return calculatedHash == savedHash
        }

        // Legacy evidence with unknown encryption status
        if evidence.isEncrypted == nil {

            if let decryptedData = try? EvidenceEncryption.decrypt(storedData) {

                let decryptedHash = generateSHA256(for: decryptedData)

                print("Encryption Mode: Unknown - Decryption Attempted")
                print("Decrypted Hash Match: \(decryptedHash == savedHash)")

                if decryptedHash == savedHash {
                    return true
                }
            }
        }

        // Check ordinary unencrypted evidence
        let calculatedHash = generateSHA256(for: storedData)

        print("Encryption Mode: Plaintext")
        print("Saved Hash: \(savedHash)")
        print("Calculated Hash: \(calculatedHash)")

        return calculatedHash == savedHash
    }

    // MARK: - Clean Temporary Decrypted Evidence

    func cleanTemporaryEvidenceFiles() {

        let temporaryFolder = FileManager.default.temporaryDirectory
            .appendingPathComponent(
                "DecryptedEvidence",
                isDirectory: true
            )

        guard FileManager.default.fileExists(
            atPath: temporaryFolder.path
        ) else {
            return
        }

        do {

            let files = try FileManager.default.contentsOfDirectory(
                at: temporaryFolder,
                includingPropertiesForKeys: nil
            )

            for file in files {
                try FileManager.default.removeItem(at: file)
            }

            print("Temporary decrypted evidence files cleaned.")

        } catch {

            print("Temporary file cleanup error: \(error.localizedDescription)")
        }
    }

    // MARK: - Evidence Storage Errors

    enum EvidenceStorageError: LocalizedError {

        case fileNotFound
        case integrityCheckFailed
        case invalidReviewStatus
        case evidenceNotFound

        var errorDescription: String? {

            switch self {

            case .fileNotFound:
                return "The original evidence file could not be found."

            case .integrityCheckFailed:
                return "Evidence integrity verification failed. The file may have been modified."

            case .invalidReviewStatus:
                return "The selected evidence review status is invalid."

            case .evidenceNotFound:
                return "The evidence record could not be found."
            }
        }
    }
}

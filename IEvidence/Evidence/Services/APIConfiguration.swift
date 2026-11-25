
import Foundation

// MARK: - API Configuration

enum APIConfiguration {

    static let baseURL = ""

    static let timeoutInterval: TimeInterval = 30

    static let isBackendConnected = !baseURL.isEmpty
}

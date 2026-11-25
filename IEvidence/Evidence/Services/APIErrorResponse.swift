
import Foundation

// MARK: - API Error Response

struct APIErrorResponse: Codable {

    let success: Bool
    let message: String
    let error: String?
}


import Foundation

// MARK: - API Response Model

struct APIResponse<T: Codable>: Codable {

    let success: Bool
    let message: String
    let data: T?
}

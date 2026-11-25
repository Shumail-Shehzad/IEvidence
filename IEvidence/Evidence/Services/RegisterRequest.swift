
import Foundation

// MARK: - Register Request Model

struct RegisterRequest: Codable {

    let name: String
    let email: String
    let password: String
    let role: String
}

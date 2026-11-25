
import Foundation

// MARK: - Login Response Model

struct LoginResponse: Codable {

    let success: Bool
    let message: String
    let accessToken: String?
    let tokenType: String?
    let user: User?

}

// MARK: - User Model

struct User: Codable {

    let id: UUID
    let name: String
    let email: String
    let role: String
}

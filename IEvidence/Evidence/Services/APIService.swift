
import Foundation

// MARK: - API Service

final class APIService {

    static let shared = APIService()

    private let session: URLSession

    private init() {
        let configuration = URLSessionConfiguration.default
        configuration.timeoutIntervalForRequest =
            APIConfiguration.timeoutInterval

        self.session = URLSession(
            configuration: configuration
        )
    }

    // MARK: - Check Backend Connection

    func checkConnection(
        completion: @escaping (Result<Data, Error>) -> Void
    ) {

        guard !APIConfiguration.baseURL.isEmpty,
              let url = URL(string: APIConfiguration.baseURL) else {
            completion(
                .failure(APIError.invalidBaseURL)
            )
            return
        }

        var request = URLRequest(url: url)
        request.httpMethod = "GET"

        session.dataTask(with: request) { data, response, error in

            if let error = error {
                completion(.failure(error))
                return
            }

            guard let httpResponse = response as? HTTPURLResponse,
                  (200...299).contains(httpResponse.statusCode),
                  let data = data else {
                completion(
                    .failure(APIError.invalidResponse)
                )
                return
            }

            completion(.success(data))

        }.resume()
    }
}

// MARK: - API Errors

enum APIError: LocalizedError {

    case invalidBaseURL
    case invalidResponse

    var errorDescription: String? {

        switch self {

        case .invalidBaseURL:
            return "Backend URL has not been configured yet."

        case .invalidResponse:
            return "The server returned an invalid response."
        }
    }
}

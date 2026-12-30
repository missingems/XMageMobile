import Foundation

nonisolated enum EngineError: LocalizedError {
    case badManifest
    case badSignature
    case badSize
    case badHash
    case badResponse(Int)
    case noBundledPack

    var errorDescription: String? {
        switch self {
        case .badManifest: "The engine update list couldn't be read."
        case .badSignature: "The engine update list isn't signed by this app's publisher."
        case .badSize: "The downloaded engine has the wrong size."
        case .badHash: "The downloaded engine doesn't match its signed checksum."
        case let .badResponse(status): "The engine server answered \(status)."
        case .noBundledPack: "This build has no engine pack."
        }
    }
}

import CryptoKit
import Foundation

nonisolated struct EngineManifest: Sendable {
    let packs: [EnginePack]

    init(data: Data, publicKey: String = EngineSigningKey.publicKey) throws {
        guard let object = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let schema = object["schema"] as? Int,
              let raw = object["packs"] as? [Any],
              let signatureText = object["signature"] as? String,
              let signature = Data(base64Encoded: signatureText) else {
            throw EngineError.badManifest
        }
        guard schema == 1 else { throw EngineError.badManifest }
        guard let keyData = Data(base64Encoded: publicKey) else { throw EngineError.badSignature }
        let key = try Curve25519.Signing.PublicKey(rawRepresentation: keyData)
        let canonical = try JSONSerialization.data(withJSONObject: raw, options: [.sortedKeys, .withoutEscapingSlashes])
        guard key.isValidSignature(signature, for: canonical) else { throw EngineError.badSignature }
        packs = try JSONDecoder().decode([EnginePack].self, from: canonical)
    }

    func newest(host: Int, after revision: Int, excluding rejected: Set<Int>) -> EnginePack? {
        packs
            .filter { $0.minHost <= host && $0.revision > revision && !rejected.contains($0.revision) }
            .max { $0.revision < $1.revision }
    }
}

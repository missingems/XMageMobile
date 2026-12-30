#!/usr/bin/env swift
// Signs engine packs into manifest.json. The key is ENGINE_SIGNING_KEY or ~/.config/xmage-duo/engine-signing.key.
import CryptoKit
import Foundation

let root = URL(filePath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
let keyFile = FileManager.default.homeDirectoryForCurrentUser.appending(path: ".config/xmage-duo/engine-signing.key")
let publicKeyFile = root.appending(path: "app/XMageMobile/Engine/EngineSigningKey.swift")

func fail(_ message: String) -> Never {
    FileHandle.standardError.write(Data((message + "\n").utf8))
    exit(1)
}

var options: [String: String] = [:]
var arguments = Array(CommandLine.arguments.dropFirst())
let command = arguments.isEmpty ? "" : arguments.removeFirst()
while arguments.count >= 2 {
    options[String(arguments.removeFirst().dropFirst(2))] = arguments.removeFirst()
}

func option(_ name: String) -> String {
    guard let value = options[name] else { fail("Missing --\(name)") }
    return value
}

func privateKey() throws -> Curve25519.Signing.PrivateKey {
    let text = try ProcessInfo.processInfo.environment["ENGINE_SIGNING_KEY"] ?? String(contentsOf: keyFile, encoding: .utf8)
    guard let raw = Data(base64Encoded: text.trimmingCharacters(in: .whitespacesAndNewlines)) else { fail("The signing key isn't base64") }
    return try Curve25519.Signing.PrivateKey(rawRepresentation: raw)
}

func canonical(_ packs: [[String: Any]]) throws -> Data {
    try JSONSerialization.data(withJSONObject: packs, options: [.sortedKeys, .withoutEscapingSlashes])
}

switch command {
case "generate-key":
    if !FileManager.default.fileExists(atPath: keyFile.path(percentEncoded: false)) {
        try FileManager.default.createDirectory(at: keyFile.deletingLastPathComponent(), withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        let encoded = Curve25519.Signing.PrivateKey().rawRepresentation.base64EncodedString()
        guard FileManager.default.createFile(atPath: keyFile.path(percentEncoded: false), contents: Data(encoded.utf8), attributes: [.posixPermissions: 0o600]) else { fail("Couldn't write the key") }
    }
    print(try privateKey().publicKey.rawRepresentation.base64EncodedString())
case "sign":
    let key = try privateKey()
    let published = try String(contentsOf: publicKeyFile, encoding: .utf8)
    guard published.contains(key.publicKey.rawRepresentation.base64EncodedString()) else {
        fail("This signing key doesn't match the public key built into the app")
    }
    let jar = try Data(contentsOf: URL(filePath: option("pack")))
    let metadata = try Data(contentsOf: URL(filePath: option("meta")))
    guard var pack = try JSONSerialization.jsonObject(with: metadata) as? [String: Any] else { fail("Bad pack metadata") }
    pack["url"] = option("url")
    pack["sha256"] = SHA256.hash(data: jar).map { String(format: "%02x", $0) }.joined()
    pack["size"] = jar.count
    pack["notes"] = options["notes"] ?? ""
    var packs = [pack]
    if let previous = options["previous"], FileManager.default.fileExists(atPath: previous) {
        let data = try Data(contentsOf: URL(filePath: previous))
        let old = (try JSONSerialization.jsonObject(with: data) as? [String: Any])?["packs"] as? [[String: Any]] ?? []
        packs += old.filter { ($0["revision"] as? Int) != (pack["revision"] as? Int) }.prefix(4)
    }
    let manifest: [String: Any] = [
        "schema": 1,
        "packs": packs,
        "signature": try key.signature(for: canonical(packs)).base64EncodedString(),
    ]
    try JSONSerialization.data(withJSONObject: manifest, options: [.sortedKeys, .withoutEscapingSlashes, .prettyPrinted])
        .write(to: URL(filePath: option("out")))
    print("Signed \(packs.count) pack(s) into \(option("out"))")
default:
    fail("usage: sign-engine-manifest.swift generate-key | sign --pack x.jar --meta x.json --url URL --out manifest.json [--previous manifest.json] [--notes text]")
}

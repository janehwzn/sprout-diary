import Foundation
import CryptoKit
import CommonCrypto
import Security

enum Mood: String, Codable, CaseIterable, Identifiable {
    case joyful, calm, neutral, low, tense
    var id: Self { self }
    var label: String {
        switch self {
        case .joyful: "开心"
        case .calm: "平静"
        case .neutral: "一般"
        case .low: "低落"
        case .tense: "紧张"
        }
    }

}

struct Entry: Codable, Identifiable, Equatable {
    var id = UUID()
    var date = Date()
    var title = ""
    var body = ""
    var mood: Mood?
    var tags: [String] = []

    var displayTitle: String { title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "无标题" : title }
    var preview: String { body.split(whereSeparator: \.isNewline).first.map(String.init) ?? "" }

    static let exportDate: ISO8601DateFormatter = ISO8601DateFormatter()

    var markdown: String {
        let heading = displayTitle.components(separatedBy: .newlines).joined(separator: " ")
        var lines = ["# \(heading)", "", "- 日期：\(Self.exportDate.string(from: date))"]
        if let mood { lines.append("- 心情：\(mood.label)") }
        if !tags.isEmpty { lines.append("- 标签：\(tags.joined(separator: "、"))") }
        return (lines + ["", body, ""]).joined(separator: "\n")
    }

    static func normalizeTags(_ input: String) -> [String] {
        var seen = Set<String>()
        return input.components(separatedBy: CharacterSet(charactersIn: ",，、\n"))
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty && seen.insert($0.lowercased()).inserted }
    }

    func matches(search: String, tag: String?, day: Date?, calendar: Calendar = .current) -> Bool {
        if let day, !calendar.isDate(date, inSameDayAs: day) { return false }
        if let tag, !tags.contains(where: { $0.caseInsensitiveCompare(tag) == .orderedSame }) { return false }
        let fields = [title, body, mood?.label ?? ""] + tags
        return search.split(whereSeparator: \.isWhitespace).allSatisfy { term in
            fields.contains { $0.localizedStandardContains(String(term)) }
        }
    }
}

enum VaultError: LocalizedError {
    case random, derivation, unsupported, invalidVault, alreadyExists, locked
    var errorDescription: String? {
        switch self {
        case .random, .derivation: "无法生成加密密钥，请重试。"
        case .unsupported: "这个日记库需要更新版本的小芽日记。"
        case .invalidVault: "密码不正确，或日记库文件已损坏。"
        case .alreadyExists: "日记库已经存在。请解锁后再继续。"
        case .locked: "日记库已锁定。"
        }
    }
}

struct VaultFile {
    struct Envelope: Codable {
        let version: Int
        let salt: Data
        let sealed: Data
    }

    let url: URL
    static let iterations: UInt32 = 600_000
    static let context = Data("Quietleaf encrypted journal v1".utf8)

    var exists: Bool { FileManager.default.fileExists(atPath: url.path) }

    static func salt() throws -> Data {
        var bytes = [UInt8](repeating: 0, count: 32)
        let result = bytes.withUnsafeMutableBytes {
            SecRandomCopyBytes(kSecRandomDefault, $0.count, $0.baseAddress!)
        }
        guard result == errSecSuccess else { throw VaultError.random }
        return Data(bytes)
    }

    static func key(password: String, salt: Data) throws -> SymmetricKey {
        let passwordBytes = Array(password.utf8)
        let saltBytes = Array(salt)
        var derived = [UInt8](repeating: 0, count: 32)
        let outputLength = derived.count
        let status = passwordBytes.withUnsafeBytes { input in
            CCKeyDerivationPBKDF(CCPBKDFAlgorithm(kCCPBKDF2),
                input.baseAddress?.assumingMemoryBound(to: Int8.self), input.count,
                saltBytes, saltBytes.count, CCPseudoRandomAlgorithm(kCCPRFHmacAlgSHA256),
                iterations, &derived, outputLength)
        }
        guard status == kCCSuccess else { throw VaultError.derivation }
        return SymmetricKey(data: derived)
    }

    func unlock(password: String) throws -> (entries: [Entry], key: SymmetricKey, salt: Data) {
        let envelope = try JSONDecoder().decode(Envelope.self, from: Data(contentsOf: url))
        guard envelope.version == 1 else { throw VaultError.unsupported }
        guard envelope.salt.count == 32 else { throw VaultError.invalidVault }
        let key = try Self.key(password: password, salt: envelope.salt)
        do {
            let box = try AES.GCM.SealedBox(combined: envelope.sealed)
            let data = try AES.GCM.open(box, using: key, authenticating: Self.context)
            return (try JSONDecoder().decode([Entry].self, from: data), key, envelope.salt)
        } catch {
            throw VaultError.invalidVault
        }
    }

    func save(_ entries: [Entry], key: SymmetricKey, salt: Data, creating: Bool = false) throws {
        let payload = try JSONEncoder().encode(entries)
        let box = try AES.GCM.seal(payload, using: key, authenticating: Self.context)
        guard let sealed = box.combined else { throw VaultError.invalidVault }
        let data = try JSONEncoder().encode(Envelope(version: 1, salt: salt, sealed: sealed))
        let manager = FileManager.default
        try manager.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true,
                                    attributes: [.posixPermissions: 0o700])
        if creating {
            // Stage a complete file, then publish it without replacing a vault created by another instance.
            let staging = url.deletingLastPathComponent().appendingPathComponent(UUID().uuidString)
            defer { try? manager.removeItem(at: staging) }
            try data.write(to: staging, options: .withoutOverwriting)
            try manager.setAttributes([.posixPermissions: 0o600], ofItemAtPath: staging.path)
            do { try manager.linkItem(at: staging, to: url) }
            catch {
                if exists { throw VaultError.alreadyExists }
                throw error
            }
        } else {
            try data.write(to: url, options: .atomic)
            try manager.setAttributes([.posixPermissions: 0o600], ofItemAtPath: url.path)
        }
    }
}

import Foundation

enum TestFailure: Error { case unexpectedSuccess }

@main
struct VaultTests {
    static func main() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("journal.vault")
        let vault = VaultFile(url: url)
        let password = "test 密码 12345"
        let salt = try VaultFile.salt()
        let key = try VaultFile.key(password: password, salt: salt)
        let date = Date()
        let entry = Entry(date: date, title: "周末旅行", body: "这是不该出现在磁盘明文里的日记",
                          mood: .calm, tags: ["旅行", "周末"])
        try vault.save([entry], key: key, salt: salt, creating: true)
        let onDisk = try Data(contentsOf: url)
        precondition(onDisk.range(of: Data(entry.title.utf8)) == nil)
        precondition(onDisk.range(of: Data(entry.body.utf8)) == nil)
        let loaded = try vault.unlock(password: password)
        precondition(loaded.entries == [entry])
        do {
            _ = try vault.unlock(password: "incorrect")
            throw TestFailure.unexpectedSuccess
        } catch VaultError.invalidVault {}
        do {
            try vault.save([], key: key, salt: salt, creating: true)
            throw TestFailure.unexpectedSuccess
        } catch VaultError.alreadyExists {}
        let updated = Entry(title: "第二篇")
        try vault.save([entry, updated], key: key, salt: salt)
        let latest = try Data(contentsOf: url)
        let envelope = try JSONDecoder().decode(VaultFile.Envelope.self, from: latest)
        var tampered = envelope.sealed
        tampered[tampered.count - 1] ^= 1
        try JSONEncoder().encode(VaultFile.Envelope(version: 1, salt: envelope.salt, sealed: tampered)).write(to: url)
        do {
            _ = try vault.unlock(password: password)
            throw TestFailure.unexpectedSuccess
        } catch VaultError.invalidVault {}
        precondition(entry.matches(search: "周末 平静", tag: "旅行", day: date))
        precondition(!entry.matches(search: "", tag: nil, day: date.addingTimeInterval(172800)))
        precondition(Entry.normalizeTags("旅行， 生活, 旅行、\n") == ["旅行", "生活"])
        precondition(entry.markdown.contains("# 周末旅行") && entry.markdown.contains(entry.body))
        precondition(entry.markdown.contains("心情：平静") && entry.markdown.contains("标签：旅行、周末"))
        print("PASS: encrypted round trip, wrong password, existing-vault protection, tamper detection, filtering and Markdown")
    }
}

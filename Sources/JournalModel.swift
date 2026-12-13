import AppKit
import CryptoKit
import SwiftUI

@MainActor
final class JournalModel: ObservableObject {
    @Published private(set) var entries: [Entry] = []
    @Published private(set) var unlocked = false
    @Published private(set) var hasVault: Bool
    @Published private(set) var busy = false
    @Published var message: String?
    @Published var selection: UUID?
    @Published var search = ""
    @Published var tag: String?
    @Published var day: Date?
    @Published var month = Date()
    @Published private(set) var pending = false

    private let vault: VaultFile
    private var key: SymmetricKey?
    private var salt: Data?
    private var scheduledSave: Task<Void, Never>?
    private var activity = Date()

    init(url: URL? = nil) {
        let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        vault = VaultFile(url: url ?? support.appendingPathComponent("Quietleaf/journal.vault"))
        hasVault = vault.exists
    }

    var filteredEntries: [Entry] {
        entries.filter { $0.matches(search: search, tag: tag, day: day) }
            .sorted { $0.date > $1.date }
    }

    var tags: [String] {
        Entry.normalizeTags(entries.flatMap(\.tags).joined(separator: "\n")).sorted {
            $0.localizedStandardCompare($1) == .orderedAscending
        }
    }

    func authenticate(password: String, confirmation: String) async {
        guard !busy else { return }
        let create = !hasVault
        if create && password.count < 8 {
            message = "请至少输入 8 个字符。"
            return
        }
        if create && confirmation != password {
            message = "两次输入的密码不一致。"
            return
        }
        busy = true
        message = nil
        defer { busy = false }
        let file = vault
        do {
            let result = try await Task.detached(priority: .userInitiated) {
                if !create { return try file.unlock(password: password) }
                let salt = try VaultFile.salt()
                let key = try VaultFile.key(password: password, salt: salt)
                let entries: [Entry] = []
                try file.save(entries, key: key, salt: salt, creating: true)
                return (entries: entries, key: key, salt: salt)
            }.value
            entries = result.entries
            key = result.key
            salt = result.salt
            hasVault = true
            unlocked = true
            selection = filteredEntries.first?.id
            touch()
        } catch {
            hasVault = file.exists
            message = error.localizedDescription
        }
    }

    func touch() { activity = Date() }

    func lockIfIdle() {
        if unlocked && Date().timeIntervalSince(activity) >= 300 { _ = lock() }
    }

    @discardableResult
    func lock() -> Bool {
        guard unlocked else { return true }
        guard flush() else { return false }
        entries = []
        key = nil
        salt = nil
        selection = nil
        search = ""
        tag = nil
        day = nil
        message = nil
        unlocked = false
        return true
    }

    func add() {
        guard unlocked else { return }
        let entry = Entry(date: day ?? Date())
        search = ""
        tag = nil
        entries.append(entry)
        selection = entry.id
        changed()
    }

    func update(_ entry: Entry) {
        guard unlocked, let index = entries.firstIndex(where: { $0.id == entry.id }),
              entries[index] != entry else { return }
        entries[index] = entry
        changed()
    }

    func remove(_ id: UUID) {
        guard unlocked else { return }
        entries.removeAll { $0.id == id }
        selection = filteredEntries.first?.id
        changed()
    }

    func selectDay(_ date: Date?) {
        day = date
        if !filteredEntries.contains(where: { $0.id == selection }) {
            selection = filteredEntries.first?.id
        }
    }

    private func changed() {
        touch()
        pending = true
        scheduledSave?.cancel()
        scheduledSave = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(350))
            if !Task.isCancelled { _ = self?.flush() }
        }
    }

    @discardableResult
    func flush() -> Bool {
        scheduledSave?.cancel()
        guard pending else { return true }
        do {
            guard let key, let salt else { throw VaultError.locked }
            try vault.save(entries, key: key, salt: salt)
            pending = false
            return true
        } catch {
            message = "无法保存日记。\(error.localizedDescription)"
            return false
        }
    }
}

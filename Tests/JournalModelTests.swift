import Foundation

@main
struct JournalModelTests {
    @MainActor
    static func main() async {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appendingPathComponent("journal.vault")
        let password = "local-only-test"
        let model = JournalModel(url: url)
        await model.authenticate(password: "short", confirmation: "short")
        precondition(!model.unlocked && !model.hasVault)
        await model.authenticate(password: password, confirmation: password)
        precondition(model.unlocked && model.hasVault)
        model.add()
        var entry = model.entries[0]
        entry.title = "Test entry"
        entry.body = "Private model test content"
        entry.tags = ["Test"]
        entry.mood = .joyful
        model.update(entry)
        precondition(model.pending)
        precondition(model.lock() && !model.unlocked && model.entries.isEmpty)
        await model.authenticate(password: "wrong password", confirmation: "")
        precondition(!model.unlocked)
        await model.authenticate(password: password, confirmation: "")
        precondition(model.unlocked && model.entries == [entry])
        model.search = "private"
        precondition(model.filteredEntries == [entry])
        model.tag = "different"
        precondition(model.filteredEntries.isEmpty)
        model.remove(entry.id)
        precondition(model.flush())
        let replacement = JournalModel(url: url)
        await replacement.authenticate(password: password, confirmation: "")
        precondition(replacement.unlocked && replacement.entries.isEmpty)
        print("PASS: set password, edit, save on lock, incorrect password, reopen, search, tags, delete")
    }
}

import AppKit
import SwiftUI
import UniformTypeIdentifiers

@main
struct QuietleafApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate
    @StateObject private var model = JournalModel()

    var body: some Scene {
        Window("小芽日记", id: "journal") {
            Group {
                if model.unlocked { JournalView(model: model) }
                else { LockView(model: model) }
            }
            .tint(DiaryStyle.sage)
            .frame(minWidth: 780, minHeight: 540)
            .onAppear { delegate.model = model }
            .onReceive(Timer.publish(every: 10, on: .main, in: .common).autoconnect()) { _ in model.lockIfIdle() }
        }
        .defaultSize(width: 1120, height: 720)
        .commands {
            CommandGroup(replacing: .newItem) {
                Button("新建日记") { model.add() }.keyboardShortcut("n").disabled(!model.unlocked)
            }
            CommandMenu("日记") {
                Button("保存") { model.flush() }.keyboardShortcut("s").disabled(!model.unlocked)
                Button("锁定日记") { model.lock() }.keyboardShortcut("l", modifiers: [.command, .shift]).disabled(!model.unlocked)
                Divider()
                Button("导出全部为 Markdown…") { exportEntries(model.entries) }
                    .disabled(!model.unlocked || model.entries.isEmpty)
            }
        }
    }

    private func exportEntries(_ entries: [Entry]) {
        do {
            try MarkdownExport.save(entries, filename: "小芽日记.md")
        } catch {
            model.message = "无法导出：\(error.localizedDescription)"
        }
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    weak var model: JournalModel?
    private var monitor: Any?

    func applicationDidFinishLaunching(_ notification: Notification) {
        monitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .leftMouseDown, .rightMouseDown, .scrollWheel]) { [weak self] event in
            self?.model?.touch()
            return event
        }
        NSWorkspace.shared.notificationCenter.addObserver(self, selector: #selector(sleep),
                                                         name: NSWorkspace.willSleepNotification, object: nil)
        DistributedNotificationCenter.default().addObserver(self, selector: #selector(sleep),
                                                             name: Notification.Name("com.apple.screenIsLocked"), object: nil)
    }

    @objc private func sleep() { model?.lock() }

    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        model?.lock() == false ? .terminateCancel : .terminateNow
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
}

enum MarkdownExport {
    static func save(_ entries: [Entry], filename: String) throws {
        let panel = NSSavePanel()
        panel.title = "导出 Markdown"
        panel.message = "导出的 Markdown 是可直接阅读的明文文件。"
        panel.nameFieldStringValue = filename
        panel.allowedContentTypes = [UTType(filenameExtension: "md") ?? .plainText]
        guard panel.runModal() == .OK, let url = panel.url else { return }
        let text = entries.sorted { $0.date > $1.date }.map(\.markdown).joined(separator: "\n---\n\n")
        try text.write(to: url, atomically: true, encoding: .utf8)
    }
}

struct LockView: View {
    @ObservedObject var model: JournalModel
    @State private var password = ""
    @State private var confirmation = ""
    @FocusState private var focused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 19) {
            SproutMark()
                .scaleEffect(1.5)
                .frame(width: 44, height: 40)
                .background(DiaryStyle.peach, in: RoundedRectangle(cornerRadius: 11))
                .rotationEffect(.degrees(-6))
            Text("小芽日记").font(.system(size: 52, weight: .regular, design: .serif))
            Text(model.hasVault ? "输入密码，打开你的日记。" : "设置密码，开启你的私人日记。")
                .foregroundStyle(.secondary)
            VStack(spacing: 10) {
                SecureField("日记密码", text: $password).focused($focused)
                    .accessibilityIdentifier("journal-password")
                if !model.hasVault {
                    SecureField("再次输入密码", text: $confirmation)
                        .accessibilityIdentifier("journal-confirmation")
                }
            }
            .textFieldStyle(.roundedBorder).font(.system(size: 15))
            if let message = model.message {
                Text(message).foregroundStyle(.red).font(.callout)
            }
            HStack {
                Button(model.hasVault ? "解锁日记" : "创建加密日记", action: submit)
                    .buttonStyle(.borderedProminent).controlSize(.large)
                    .keyboardShortcut(.defaultAction).disabled(password.isEmpty || model.busy)
                if model.busy { ProgressView().controlSize(.small) }
            }
            if !model.hasVault {
                Text("请妥善保管密码。忘记密码后，应用无法恢复日记。")
                    .font(.callout).foregroundStyle(.secondary)
            }
        }
        .frame(width: 320, alignment: .leading)
        .padding(30).modifier(PaperCard())
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(DiaryStyle.cream)
        .onAppear { focused = true }
    }

    private func submit() {
        let enteredPassword = password
        let reenteredPassword = confirmation
        password = ""
        confirmation = ""
        Task {
            await model.authenticate(password: enteredPassword, confirmation: reenteredPassword)
            if !model.unlocked { focused = true }
        }
    }
}

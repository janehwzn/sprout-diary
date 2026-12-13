import AppKit
import SwiftUI

struct JournalView: View {
    @ObservedObject var model: JournalModel
    @State private var entryToDelete: UUID?

    var body: some View {
        NavigationSplitView {
            sidebar.navigationSplitViewColumnWidth(min: 215, ideal: 250, max: 300)
        } content: {
            VStack(spacing: 0) {
                HStack {
                    Text(model.day?.formatted(date: .abbreviated, time: .omitted) ?? "日记")
                        .font(.system(.title2, design: .serif)).foregroundStyle(DiaryStyle.ink)
                    Spacer()
                    Button { model.add() } label: {
                        Image(systemName: "square.and.pencil").padding(8)
                            .background(DiaryStyle.peach, in: RoundedRectangle(cornerRadius: 9))
                    }
                        .buttonStyle(.plain).help("新建日记")
                        .accessibilityLabel("新建日记")
                }
                .padding(16)
                TextField("搜索日记、标签或心情", text: $model.search)
                    .textFieldStyle(.roundedBorder).padding(.horizontal, 14).padding(.bottom, 10)
                    .accessibilityIdentifier("journal-search")
                Divider()
                if model.filteredEntries.isEmpty {
                    ContentUnavailableView("没有日记", systemImage: "book.closed",
                                           description: Text("可以新建一篇日记，或试试别的筛选条件。"))
                } else {
                    List(model.filteredEntries, selection: $model.selection) { entry in
                        EntryRow(entry: entry).tag(entry.id).listRowBackground(Color.clear)
                    }
                    .listStyle(.plain).scrollContentBackground(.hidden)
                }
            }.background(DiaryStyle.paper)
                .navigationSplitViewColumnWidth(min: 220, ideal: 265, max: 350)
        } detail: {
            if let id = model.selection, model.entries.contains(where: { $0.id == id }) {
                EntryEditor(model: model, id: id) { entryToDelete = id }.id(id)
            } else {
                ContentUnavailableView("今天想记下什么？", systemImage: "text.book.closed",
                                       description: Text("选择一篇日记，或按 ⌘N 开始写。"))
                    .frame(maxWidth: .infinity, maxHeight: .infinity).background(DiaryStyle.cream)
            }
        }
        .navigationSplitViewStyle(.balanced)
        .toolbar {
            ToolbarItem {
                Button { model.lock() } label: { Label("锁定日记", systemImage: "lock") }
                    .help("锁定日记（⇧⌘L）")
            }
        }
        .alert("删除这篇日记？", isPresented: Binding(get: { entryToDelete != nil }, set: { if !$0 { entryToDelete = nil } })) {
            Button("取消", role: .cancel) { entryToDelete = nil }
            Button("删除", role: .destructive) {
                if let id = entryToDelete { model.remove(id) }
                entryToDelete = nil
            }
        } message: {
            Text("删除后无法恢复。")
        }
        .alert("小芽日记", isPresented: Binding(get: { model.message != nil }, set: { if !$0 { model.message = nil } })) {
            Button("好") { model.message = nil }
        } message: {
            Text(model.message ?? "")
        }
    }

    private var sidebar: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 15) {
                HStack(spacing: 6) {
                    SproutMark().rotationEffect(.degrees(-8))
                    Text("小芽日记").font(.system(.title, design: .rounded).weight(.semibold))
                }.foregroundStyle(DiaryStyle.ink).padding(.bottom, 5)
                Button {
                    model.tag = nil
                    model.search = ""
                    model.selectDay(nil)
                } label: {
                    Label("全部日记", systemImage: "books.vertical").frame(maxWidth: .infinity, alignment: .leading)
                        .padding(8).background(DiaryStyle.peach, in: RoundedRectangle(cornerRadius: 8))
                }.buttonStyle(.borderless)
                CalendarPanel(model: model)
                Divider().overlay(DiaryStyle.line)
                Text("标签").font(.headline)
                if model.tags.isEmpty {
                    Text("在日记里添加标签").foregroundStyle(.secondary).font(.caption)
                }
                ForEach(model.tags, id: \.self) { label in
                    Button {
                        model.tag = model.tag == label ? nil : label
                        model.selectDay(nil)
                    } label: {
                        Label(label, systemImage: model.tag == label ? "tag.fill" : "tag")
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .buttonStyle(.borderless)
                    .foregroundStyle(model.tag == label ? Color.accentColor : Color.primary)
                }
            }.padding(16)
        }.background(DiaryStyle.cream)
    }
}

private struct EntryRow: View {
    let entry: Entry
    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack {
                Text(entry.displayTitle).font(.headline).lineLimit(1)
                Spacer(minLength: 8)
                if let mood = entry.mood {
                    PaintedMood(mood: mood, size: 23)
                        .accessibilityRepresentation { Text(mood.label) }
                }
            }
            Text(entry.date.formatted(date: .abbreviated, time: .omitted)).font(.caption).foregroundStyle(.secondary)
            if !entry.preview.isEmpty {
                Text(entry.preview).font(.callout).foregroundStyle(.secondary).lineLimit(1)
            }
        }
        .padding(.vertical, 7)
        .contentShape(Rectangle())
    }
}

private struct EntryEditor: View {
    @ObservedObject var model: JournalModel
    let id: UUID
    let delete: () -> Void
    @State private var tagText = ""

    private var entry: Entry? { model.entries.first { $0.id == id } }

    var body: some View {
        if let entry {
            VStack(alignment: .leading, spacing: 15) {
                HStack {
                    DatePicker("日期", selection: value(\.date, default: Date()), displayedComponents: .date)
                    Spacer()
                    Menu {
                        Button("导出 Markdown…") {
                            do { try MarkdownExport.save([entry], filename: entry.displayTitle.replacingOccurrences(of: "/", with: "／") + ".md") }
                            catch { model.message = "无法导出：\(error.localizedDescription)" }
                        }
                        Button("删除日记", role: .destructive, action: delete)
                    } label: {
                        Image(systemName: "ellipsis.circle").accessibilityLabel("日记操作")
                    }.menuStyle(.borderlessButton).fixedSize()
                }
                TextField("日记标题", text: value(\.title, default: ""))
                    .textFieldStyle(.plain).font(.system(size: 35, design: .serif))
                    .accessibilityIdentifier("journal-title")
                HStack(spacing: 10) {
                    Text("心情").foregroundStyle(DiaryStyle.muted).font(.caption.weight(.semibold))
                    ForEach(Mood.allCases) { mood in
                        Button {
                            var updated = entry
                            updated.mood = entry.mood == mood ? nil : mood
                            model.update(updated)
                        } label: {
                            VStack(spacing: 2) {
                                PaintedMood(mood: mood, size: 28)
                                    .rotationEffect(.degrees(mood == .joyful ? -7 : 3))
                                Text(mood.label).font(.caption).fixedSize()
                            }
                            .padding(.horizontal, 5).padding(.vertical, 4)
                            .background(entry.mood == mood ? DiaryStyle.peach : .clear,
                                        in: RoundedRectangle(cornerRadius: 8))
                            .overlay {
                                if entry.mood == mood {
                                    RoundedRectangle(cornerRadius: 8)
                                        .strokeBorder(DiaryStyle.sage, style: StrokeStyle(lineWidth: 1, dash: [3, 2]))
                                }
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(entry.mood == mood ? .isSelected : [])
                    }
                }.font(.callout)
                TextField("标签，用逗号分隔", text: $tagText)
                    .textFieldStyle(.roundedBorder)
                    .accessibilityIdentifier("journal-tags")
                    .onChange(of: tagText) { _, newText in
                        guard var updated = self.entry else { return }
                        updated.tags = Entry.normalizeTags(newText)
                        model.update(updated)
                    }
                Divider().overlay(DiaryStyle.line)
                TextEditor(text: value(\.body, default: ""))
                    .font(.system(size: 17)).lineSpacing(6).scrollContentBackground(.hidden)
                    .padding(11).modifier(PaperCard())
                    .accessibilityLabel("日记正文").accessibilityIdentifier("journal-body")
                    .overlay(alignment: .topLeading) {
                        if entry.body.isEmpty {
                            Text("写下今天想留住的事。").foregroundStyle(.tertiary)
                                .padding(.leading, 16).padding(.top, 13).allowsHitTesting(false)
                        }
                    }
                Text(model.pending ? "正在保存…" : "已加密保存在此 Mac")
                    .font(.caption).foregroundStyle(.secondary)
            }
            .padding(24)
            .background(DiaryStyle.cream)
            .onAppear { tagText = entry.tags.joined(separator: "，") }
        }
    }

    private func value<T>(_ path: WritableKeyPath<Entry, T>, default fallback: T) -> Binding<T> {
        Binding(get: { entry?[keyPath: path] ?? fallback }, set: { value in
            guard var entry else { return }
            entry[keyPath: path] = value
            model.update(entry)
        })
    }
}

private struct CalendarPanel: View {
    @ObservedObject var model: JournalModel
    private let calendar = Calendar.current

    var body: some View {
        let start = calendar.dateInterval(of: .month, for: model.month)?.start ?? model.month
        let offset = (calendar.component(.weekday, from: start) - calendar.firstWeekday + 7) % 7
        let count = calendar.range(of: .day, in: .month, for: start)?.count ?? 0
        VStack(spacing: 8) {
            HStack(spacing: 4) {
                SproutMark().scaleEffect(0.72).frame(width: 22, height: 20).rotationEffect(.degrees(-9))
                Text("日历").font(.system(.callout, design: .rounded).weight(.semibold))
                Spacer()
            }.foregroundStyle(DiaryStyle.ink)
            HStack {
                Button { move(-1) } label: { Image(systemName: "chevron.left") }.accessibilityLabel("上个月")
                Spacer()
                Text(start.formatted(.dateTime.year().month().locale(Locale(identifier: "zh_CN")))).font(.system(.caption, design: .rounded).weight(.semibold))
                Spacer()
                Button { move(1) } label: { Image(systemName: "chevron.right") }.accessibilityLabel("下个月")
            }.buttonStyle(.plain)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 1), count: 7), spacing: 3) {
                ForEach(0..<7) { index in
                    Text(["日", "一", "二", "三", "四", "五", "六"][(calendar.firstWeekday - 1 + index) % 7])
                        .font(.system(size: 10)).foregroundStyle(.secondary)
                }
                ForEach(0..<(offset + count), id: \.self) { cell in
                    if cell < offset {
                        Color.clear.frame(height: 26)
                    } else if let date = calendar.date(byAdding: .day, value: cell - offset, to: start) {
                        dayCell(date, number: cell - offset + 1)
                    }
                }
            }
            Button {
                model.month = Date()
                model.selectDay(Date())
            } label: {
                Text("今天").font(.caption.weight(.medium)).foregroundStyle(DiaryStyle.ink)
                    .padding(.horizontal, 10).padding(.vertical, 3)
                    .background(DiaryStyle.peach, in: Capsule())
            }.buttonStyle(.plain)
        }
        .padding(10)
        .modifier(PaperCard())
        .overlay(alignment: .topTrailing) {
            RoundedRectangle(cornerRadius: 2).fill(DiaryStyle.peach)
                .frame(width: 31, height: 8).rotationEffect(.degrees(12))
                .offset(x: -8, y: -2).allowsHitTesting(false).accessibilityHidden(true)
        }
    }

    private func dayCell(_ date: Date, number: Int) -> some View {
        let selected = model.day.map { calendar.isDate($0, inSameDayAs: date) } ?? false
        let hasEntries = model.entries.contains { calendar.isDate($0.date, inSameDayAs: date) }
        return Button { model.selectDay(selected ? nil : date) } label: {
            VStack(spacing: 1) {
                Text(String(number)).font(.system(size: 11, weight: calendar.isDateInToday(date) ? .bold : .regular, design: .rounded))
                if hasEntries {
                    SproutMark().scaleEffect(0.23).frame(width: 9, height: 5)
                } else {
                    Color.clear.frame(width: 9, height: 5)
                }
            }
            .frame(maxWidth: .infinity).frame(height: 26)
            .background(selected ? DiaryStyle.peach : .clear, in: RoundedRectangle(cornerRadius: 6))
            .overlay {
                if calendar.isDateInToday(date) {
                    RoundedRectangle(cornerRadius: 6)
                        .strokeBorder(DiaryStyle.sage, style: StrokeStyle(lineWidth: 1, dash: [2, 2]))
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(date.formatted(date: .complete, time: .omitted))
        .accessibilityValue(hasEntries ? "有日记" : "")
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func move(_ direction: Int) {
        if let next = calendar.date(byAdding: .month, value: direction, to: model.month) { model.month = next }
    }
}

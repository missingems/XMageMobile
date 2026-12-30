import SwiftUI

struct ImportDeckSheet: View {
    @Environment(BrowserRouter.self) private var router
    @Environment(\.dismiss) private var dismiss
    @State private var text = DebugScreens.importSample
    @State private var name = ""
    @State private var picksFile = false
    @State private var fileError: String?

    var body: some View {
        let list = DeckParser.parse(text, name: "Imported Deck")
        NavigationStack {
            Form {
                TextField("Name", text: $name, prompt: Text(list.name))
                Section {
                    TextField("4 Lightning Bolt", text: $text, axis: .vertical)
                        .lineLimit(5...12)
                        .font(.body.monospaced())
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .accessibilityLabel("Deck list")
                    PasteButton(payloadType: String.self) { strings in text = strings.joined(separator: "\n") }
                    Button("Choose File", systemImage: "folder") { picksFile = true }
                } header: {
                    Text("Deck List")
                } footer: {
                    if let fileError { Text(fileError) } else if !list.lines.isEmpty { Text("\(list.count) cards") }
                }
                if !list.problems.isEmpty {
                    Section("Can’t Read") {
                        ForEach(list.problems, id: \.self) { problem in
                            VStack(alignment: .leading, spacing: 2) {
                                Text(problem.line)
                                Text(problem.reason).font(.subheadline).foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Import Deck")
            .toolbarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel", systemImage: "xmark", role: .cancel) { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Import") { add(list) }.disabled(list.lines.isEmpty) }
            }
        }
        .fileImporter(isPresented: $picksFile, allowedContentTypes: [.plainText, .data], onCompletion: read)
    }

    private func read(_ result: Result<URL, Error>) {
        do {
            let url = try result.get()
            let scoped = url.startAccessingSecurityScopedResource()
            defer { if scoped { url.stopAccessingSecurityScopedResource() } }
            text = try String(contentsOf: url, encoding: .utf8)
            if name.isEmpty { name = url.deletingPathExtension().lastPathComponent }
            fileError = nil
        } catch {
            fileError = "That file can’t be opened as text."
        }
    }

    private func add(_ list: DeckList) {
        var list = list
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty { list.name = trimmed }
        let id = DeckShelf.shared.save(list)
        if router.place == .decks || list.needsCommander {
            router.place = .decks
            router.folder = DeckSummary.imported
            router.shelfDeckID = id
        }
        dismiss()
    }
}

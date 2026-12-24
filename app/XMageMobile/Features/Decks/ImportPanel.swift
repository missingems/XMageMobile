import SwiftUI
import UniformTypeIdentifiers

struct ImportPanel: View {
    var sample = ""

    @Environment(ShellRouter.self) private var router
    @State private var text = ""
    @State private var name = ""
    @State private var picksFile = false
    @State private var fileError: String?

    private var parsed: DeckList {
        DeckParser.parse(text, name: name.isEmpty ? "Imported Deck" : name)
    }

    var body: some View {
        let list = parsed
        TitledPanel(title: "Import a Deck", onClose: router.dismiss) {
            HStack(alignment: .top, spacing: 14) {
                TextEditor(text: $text)
                    .font(.system(size: 14, design: .monospaced))
                    .foregroundStyle(Theme.ink)
                    .tint(Theme.ember)
                    .scrollContentBackground(.hidden)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .padding(8)
                    .background {
                        RoundedRectangle(cornerRadius: 12)
                            .fill(Theme.parchment)
                            .strokeBorder(Theme.brassDark, lineWidth: 2)
                    }
                    .overlay(alignment: .topLeading) {
                        if text.isEmpty {
                            Text("Paste a list here\n\n4 Lightning Bolt\n2 Counterspell\n\nArena, Moxfield, Archidekt and .dck all work.")
                                .font(.body(14))
                                .foregroundStyle(Theme.ink.opacity(0.5))
                                .padding(14)
                                .allowsHitTesting(false)
                        }
                    }
                    .frame(maxWidth: .infinity, minHeight: 90)
                    .accessibilityLabel("Deck list")
                VStack(spacing: 10) {
                    ParchmentField(prompt: "Deck name", text: $name, symbol: "pencil")
                    report(list)
                    HStack(spacing: 8) {
                        PasteButton(payloadType: String.self) { strings in
                            text = strings.joined(separator: "\n")
                        }
                        .tint(Theme.slate)
                        Button {
                            picksFile = true
                        } label: {
                            Label("Files", systemImage: "folder.fill")
                        }
                        .buttonStyle(.game(.secondary, size: 15))
                    }
                    Button("Add to Shelf") { add(list) }
                        .buttonStyle(.game(.primary, size: 18))
                        .disabled(list.lines.isEmpty)
                }
                .frame(width: 240)
            }
        }
        .frame(maxWidth: 640, maxHeight: 420)
        .fileImporter(isPresented: $picksFile, allowedContentTypes: [.plainText, .data]) { result in
            read(result)
        }
        .onAppear { if text.isEmpty { text = sample } }
    }

    private func report(_ list: DeckList) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 6) {
                if let fileError {
                    Text(fileError).foregroundStyle(Theme.rose)
                }
                if !list.lines.isEmpty {
                    Label("\(list.count) cards read", systemImage: "checkmark.seal.fill")
                        .foregroundStyle(Theme.mint)
                }
                ForEach(list.problems, id: \.self) { problem in
                    VStack(alignment: .leading, spacing: 0) {
                        Text(problem.line)
                            .font(.system(size: 13, design: .monospaced))
                            .foregroundStyle(Theme.brassLight)
                            .lineLimit(1)
                        Text(problem.reason)
                    }
                }
            }
            .font(.body(13, weight: .semibold))
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(maxHeight: .infinity)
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
            fileError = "That file couldn’t be opened as text."
        }
    }

    private func add(_ list: DeckList) {
        let id = DeckShelf.shared.save(list)
        SoundBox.shared.play(.shuffle)
        Haptics.success()
        if list.needsCommander {
            router.show(.chooseCommander(id))
        } else {
            router.dismiss()
            router.go(.deck(id))
        }
    }
}

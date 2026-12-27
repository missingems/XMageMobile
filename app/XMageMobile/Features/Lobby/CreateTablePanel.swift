import SwiftUI

struct CreateTablePanel: View {
    private enum Kind: String, CaseIterable {
        case commander = "Commander"
        case commanderDuel = "Cmdr 1v1"
        case duel = "1v1"
    }

    @Environment(GameStore.self) private var store
    @Environment(ShellRouter.self) private var router
    @AppStorage("deck") private var deck = PlayerProfile.defaultDeck
    @AppStorage("tableKind") private var storedKind = Kind.commander.rawValue
    @AppStorage("tableFormat") private var storedFormat = ""
    @AppStorage("tableBestOf") private var bestOf = 1
    @State private var seats = 4
    @State private var computers = 0
    @State private var name = ""
    @State private var password = ""

    private var kind: Kind { Kind(rawValue: storedKind) ?? .commander }
    private var seatCount: Int { kind == .commander ? seats : 2 }

    var body: some View {
        TitledPanel(title: "New Table", onClose: router.dismiss) {
            VStack(spacing: 10) {
                FittingScroll {
                    HStack(alignment: .top, spacing: 18) {
                        VStack(alignment: .leading, spacing: 10) {
                            BrassSegments(options: Kind.allCases, selection: kindBinding, size: 14) { $0.rawValue }
                            row("Seats") {
                                if kind == .commander {
                                    BrassSegments(options: [3, 4], selection: $seats, size: 17) { "\($0)" }
                                        .frame(width: 130)
                                } else {
                                    Text("2")
                                        .font(.display(20))
                                        .frame(width: 130, height: 46)
                                }
                            }
                            row("Computers") {
                                BrassStepper(value: $computers, range: 0...(seatCount - 1), size: 22, label: "Computer players")
                            }
                            row("Best of") {
                                BrassSegments(options: [1, 3], selection: $bestOf, size: 17) { "\($0)" }
                                    .frame(width: 130)
                            }
                        }
                        .frame(width: 280)
                        VStack(spacing: 10) {
                            formatPicker
                            ParchmentField(prompt: "\(store.username ?? PlayerProfile.name)’s table", text: $name, symbol: "pencil")
                            ParchmentField(prompt: "Password (optional)", text: $password, isSecret: true, symbol: "lock.fill")
                            Text("Your deck: \(DeckShelf.shared.title(deck))")
                                .font(.body(13, weight: .semibold))
                                .opacity(0.8)
                                .lineLimit(1)
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
                Button("Light the Table", action: create)
                    .buttonStyle(.game(.primary, size: 20))
                    .disabled(store.phase != .lobby)
            }
        }
        .frame(maxWidth: 640)
        .onChange(of: seatCount) { computers = min(computers, seatCount - 1) }
    }

    private var kindBinding: Binding<Kind> {
        Binding(get: { kind }, set: { storedKind = $0.rawValue })
    }

    private func row(_ title: String, @ViewBuilder content: () -> some View) -> some View {
        HStack {
            Text(title)
                .font(.display(17))
                .foregroundStyle(Theme.brassLight)
            Spacer(minLength: 6)
            content()
        }
        .frame(minHeight: 48)
    }

    private var format: String? {
        if store.deckTypes.contains(storedFormat), storedFormat.localizedStandardContains("Commander") == (kind != .duel) {
            return storedFormat
        }
        return store.defaultFormat(commander: kind != .duel)
    }

    private var formatPicker: some View {
        Menu {
            ForEach(store.deckTypes.filter { $0.localizedStandardContains("Commander") == (kind != .duel) }, id: \.self) { type in
                Button(OnlineTable.formatName(type)) { storedFormat = type }
            }
        } label: {
            HStack {
                Image(systemName: "scroll.fill")
                Text(format.map(OnlineTable.formatName) ?? "Server default format")
                    .lineLimit(1)
                Spacer()
                Image(systemName: "chevron.up.chevron.down")
            }
            .font(.body(16, weight: .bold))
            .foregroundStyle(Theme.parchment)
            .padding(.horizontal, 14)
            .frame(height: 46)
            .background {
                RoundedRectangle(cornerRadius: 12)
                    .fill(Theme.ink.opacity(0.7))
                    .strokeBorder(Theme.brass, lineWidth: 1.5)
            }
        }
        .accessibilityLabel("Format")
    }

    private func create() {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let type = switch kind {
        case .commander: store.commanderType
        case .commanderDuel: store.commanderDuelType
        case .duel: store.duelType
        }
        store.createTable(TableSetup(deck: DeckShelf.shared.choice(deck), gameType: type, deckType: format,
                                     name: trimmed.isEmpty ? nil : trimmed, password: password.isEmpty ? nil : password,
                                     seats: seatCount, computers: computers, bestOf: bestOf))
        if TurnAlerts.shared.shouldPrime {
            router.show(.notificationPrimer)
        } else {
            router.dismiss()
        }
    }
}

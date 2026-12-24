import SwiftUI

struct ActionDock: View {
    let actions: DockActions
    let width: CGFloat
    let unit: CGFloat
    let canUndo: Bool
    let perform: (DockAction.Command) -> Void

    var body: some View {
        VStack(alignment: .trailing, spacing: 6 * unit) {
            HStack(spacing: 6 * unit) {
                if canUndo {
                    Button {
                        perform(.perform(.undo))
                    } label: {
                        Image(systemName: "arrow.uturn.backward")
                    }
                    .buttonStyle(.game(.secondary, size: 12 * unit))
                    .accessibilityLabel("Undo")
                }
                ForEach(Array(actions.secondary.reversed().enumerated()), id: \.offset) { _, action in
                    button(action, size: 12.5 * unit, fills: false)
                }
            }
            button(actions.primary, size: 18 * unit, fills: true)
                .keyboardShortcut(.defaultAction)
        }
        .frame(width: width, alignment: .trailing)
    }

    private func button(_ action: DockAction, size: CGFloat, fills: Bool) -> some View {
        Button {
            perform(action.command)
        } label: {
            Text(action.title)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .frame(maxWidth: fills ? .infinity : nil)
                .frame(height: fills ? size * 1.9 : nil)
        }
        .buttonStyle(.game(role(action.tone), size: size))
        .disabled(!action.isEnabled)
    }

    private func role(_ tone: DockAction.Tone) -> GameButtonRole {
        switch tone {
        case .primary: .primary
        case .secondary: .secondary
        case .danger: .danger
        }
    }
}

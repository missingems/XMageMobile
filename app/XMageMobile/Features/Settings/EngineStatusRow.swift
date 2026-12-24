import SwiftUI

struct EngineStatusRow: View {
    let installed: String
    let stateText: String
    var actionTitle = "Check"
    var action: (() -> Void)?

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "gearshape.2.fill")
                .font(.system(size: 22, weight: .bold))
                .foregroundStyle(Theme.brassLight)
            VStack(alignment: .leading, spacing: 1) {
                Text("Engine \(installed)")
                    .font(.display(17))
                Text(stateText)
                    .font(.body(13, weight: .semibold))
                    .opacity(0.8)
                    .lineLimit(2)
            }
            Spacer(minLength: 8)
            if let action {
                Button(actionTitle, action: action)
                    .buttonStyle(.game(.secondary, size: 15))
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(Theme.ink.opacity(0.55), in: .rect(cornerRadius: 14))
        .accessibilityElement(children: .contain)
    }
}

import SwiftUI

struct PaperField: View {
    let prompt: String
    @Binding var text: String
    var isSecret = false
    var symbol: String?
    var keyboard: UIKeyboardType = .default
    var onSubmit: () -> Void = {}

    var body: some View {
        HStack(spacing: 8) {
            if let symbol {
                Image(systemName: symbol)
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(Theme.lineDark)
            }
            Group {
                if isSecret {
                    SecureField("", text: $text, prompt: placeholder)
                } else {
                    TextField("", text: $text, prompt: placeholder)
                }
            }
            .font(.body(17))
            .foregroundStyle(Theme.ink)
            .tint(Theme.accent)
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
            .keyboardType(keyboard)
            .submitLabel(.done)
            .onSubmit(onSubmit)
            .accessibilityLabel(prompt)
        }
        .padding(.horizontal, 14)
        .frame(height: 44)
        .background {
            RoundedRectangle(cornerRadius: 12)
                .fill(Theme.paper.shadow(.inner(color: .black.opacity(0.4), radius: 3, y: 2)))
                .strokeBorder(Theme.lineDark, lineWidth: 2)
        }
    }

    private var placeholder: Text {
        Text(prompt).foregroundStyle(Theme.ink.opacity(0.45))
    }
}

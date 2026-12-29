import SwiftUI

extension View {
    func leaveMatchAlert(isPresented: Binding<Bool>, onLeave: @escaping () -> Void) -> some View {
        alert("Leave the match?", isPresented: isPresented) {
            Button("Leave", role: .destructive, action: onLeave)
            Button("Stay", role: .cancel) {}
        } message: {
            Text("Your opponent wins the match.")
        }
    }
}

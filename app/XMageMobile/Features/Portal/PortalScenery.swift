import SwiftUI

struct PortalScenery: View {
    let model: PortalModel
    let chrome: GameChrome

    @Environment(GameStore.self) private var store
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isLowPower = ProcessInfo.processInfo.isLowPowerModeEnabled

    private var isCovered: Bool {
        chrome.showsLog || chrome.showsChat || store.matchSheet != nil || store.presentedPrompt != nil || store.prompt?.kind == .ask
            || model.inspected != nil || model.zone != nil
    }

    var body: some View {
        PortalWorld(tilt: model.frame.tilt(), isRunning: scenePhase == .active && !isCovered && !isLowPower && !reduceMotion)
            .accessibilityHidden(true)
            .task {
                for await _ in NotificationCenter.default.notifications(named: .NSProcessInfoPowerStateDidChange).map({ _ in true }) {
                    isLowPower = ProcessInfo.processInfo.isLowPowerModeEnabled
                }
            }
    }
}

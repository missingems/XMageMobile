import SwiftUI

@main
struct XMageMobileApp: App {
    @UIApplicationDelegateAdaptor(RemotePush.self) private var remotePush

    private static var smallestWindow: CGSize? {
        UIDevice.current.userInterfaceIdiom == .pad ? CGSize(width: 900, height: 600) : nil
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .frame(minWidth: Self.smallestWindow?.width, minHeight: Self.smallestWindow?.height)
        }
        .defaultSize(width: 1400, height: 1000)
        .windowResizability(.contentMinSize)
    }
}

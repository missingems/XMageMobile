import SwiftUI

@main
struct XMageMobileApp: App {
    @UIApplicationDelegateAdaptor(RemotePush.self) private var remotePush

    var body: some Scene {
        WindowGroup {
            RootView()
        }
    }
}

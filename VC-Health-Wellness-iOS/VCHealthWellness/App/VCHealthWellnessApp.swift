import SwiftUI

@main
struct VCHealthWellnessApp: App {
    @State private var container: AppContainer
    @State private var session: AppSession
    @State private var router: AppRouter

    init() {
        let appContainer = AppContainer(configuration: .current)
        _container = State(initialValue: appContainer)
        _session = State(initialValue: AppSession(container: appContainer))
        _router = State(initialValue: AppRouter())
    }

    var body: some Scene {
        WindowGroup {
            AppRootView()
                .environment(container)
                .environment(session)
                .environment(router)
        }
    }
}

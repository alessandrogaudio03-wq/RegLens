import SwiftUI

@main
struct RegLensApp: App {
    @StateObject private var model = AppViewModel()

    var body: some Scene {
        WindowGroup("RegLens") {
            ContentView()
                .environmentObject(model)
                .frame(minWidth: 1080, minHeight: 700)
        }
    }
}

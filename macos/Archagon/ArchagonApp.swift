import SwiftUI

@main
struct ArchagonApp: App {
    @StateObject private var model = AppModel()

    var body: some Scene {
        WindowGroup("Archagon") {
            ContentView()
                .environmentObject(model)
                .frame(minWidth: 760, minHeight: 620)
        }
        .windowResizability(.contentSize)
    }
}

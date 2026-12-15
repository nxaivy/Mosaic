import SwiftUI

@main
struct MosaicApp: App {
    @StateObject private var store = PlistStore()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
                .preferredColorScheme(.dark)
        }
    }
}

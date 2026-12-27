import SwiftData
import SwiftUI

@main
struct HagemashiApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(for: [Emotion.self, Note.self])
    }
}

import SwiftData
import SwiftUI

@main
struct HagemashiApp: App {
    // Created at launch, so it's ready when a tapped notification opens the app.
    @State private var checkIns = CheckIns()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(checkIns)
        }
        .modelContainer(for: [Emotion.self, Note.self]) { result in
            if case .success(let container) = result {
                StarterContent.addIfNeeded(to: container.mainContext)
            }
        }
    }
}

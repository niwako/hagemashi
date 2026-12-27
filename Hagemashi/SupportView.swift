import SwiftUI

/// A quiet way to reach support, for when words in an app aren't enough.
struct SupportButton: View {
    @State private var isShowingSupport = false

    var body: some View {
        Button("Need to talk to someone?") { isShowingSupport = true }
            .font(.subheadline)
            .sheet(isPresented: $isShowingSupport) { SupportView() }
    }
}

struct SupportView: View {
    /// Lists crisis lines by country, so the app never shows an outdated or wrong number.
    private static let helplineURL = URL(string: "https://findahelpline.com")!

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    Text("You don't have to handle this alone.")
                        .font(.title2.weight(.medium))
                    Text("If you or someone else is in immediate danger, call your local emergency number.")
                    Text("Find A Helpline lists crisis lines around the world that you can call, text or chat with.")
                        .foregroundStyle(.secondary)
                    Link(destination: Self.helplineURL) {
                        Text("Find a helpline")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                    .accessibilityHint("Opens findahelpline.com in your browser")
                }
                .multilineTextAlignment(.center)
                .padding(24)
            }
            .navigationTitle("Support")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
            }
        }
    }
}

#Preview {
    SupportView()
}

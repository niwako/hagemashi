import SwiftUI

/// A friendly end to a visit. iOS apps can't close themselves, so this says it's fine to leave.
struct GoodbyeView: View {
    let onKeepUsing: () -> Void

    var body: some View {
        CenteredScrollView {
            VStack(spacing: 24) {
                Image(systemName: "heart.fill")
                    .font(.system(size: 56))
                    .foregroundStyle(.tint)
                    .accessibilityHidden(true)
                Text("Take care!")
                    .font(.largeTitle.bold())
                    .accessibilityAddTraits(.isHeader)
                Text("You can leave Hagemashi now. Your collection will be here when you need it.")
                    .foregroundStyle(.secondary)
            }
        } actions: {
            Button(action: onKeepUsing) {
                Text("Keep Using Hagemashi")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            .controlSize(.large)
        }
    }
}

#Preview {
    GoodbyeView {}
}

import SwiftUI

/// How a session went, which decides what the closing screen says.
enum SessionEnding: Equatable {
    /// Something helped. Carries the words that helped most, and their photo if they have one.
    case helped(String, photo: Data?)
    case nothingHelped
    case notRated
    /// The user added a good moment to their collection.
    case savedMoment
}

/// A calm end to a session.
struct ClosingView: View {
    let ending: SessionEnding
    let onClose: () -> Void

    @State private var isShowingSupport = false

    var body: some View {
        CenteredScrollView {
            VStack(spacing: 24) {
                if case .helped(_, let photo?) = ending {
                    NotePhoto(data: photo)
                        .frame(maxHeight: 320)
                } else {
                    Image(systemName: "heart.fill")
                        .font(.system(size: 56))
                        .foregroundStyle(.tint)
                        .accessibilityHidden(true)
                }

                switch ending {
                case .helped(let words, _):
                    Text("Take this with you")
                        .foregroundStyle(.secondary)
                    Text(words)
                        .font(.title.weight(.medium))
                case .notRated:
                    Text("Thanks for checking in with yourself.")
                        .font(.title2.weight(.medium))
                case .savedMoment:
                    Text("Saved to My Collection")
                        .font(.title2.weight(.medium))
                    Text("It'll be there when you need it.")
                        .foregroundStyle(.secondary)
                case .nothingHelped:
                    Text("Some feelings need more than words, and that's okay.")
                        .font(.title2.weight(.medium))
                    Text("Is there someone you trust who you could reach out to?")
                        .foregroundStyle(.secondary)
                }
            }
        } actions: {
            VStack(spacing: 16) {
                if ending == .nothingHelped {
                    Button { isShowingSupport = true } label: {
                        Text("Find support")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    closeButton
                        .buttonStyle(.bordered)
                } else {
                    SupportButton()
                    closeButton
                        .buttonStyle(.borderedProminent)
                }
            }
            .controlSize(.large)
        }
        .sheet(isPresented: $isShowingSupport) { SupportView() }
    }

    private var closeButton: some View {
        Button(action: onClose) {
            Text("Close")
                .frame(maxWidth: .infinity)
        }
    }
}

#Preview("Helped") {
    ClosingView(ending: .helped("It's okay to feel this way", photo: nil)) {}
}

#Preview("Nothing helped") {
    ClosingView(ending: .nothingHelped) {}
}

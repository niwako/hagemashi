import SwiftUI

/// Centered content with buttons pinned to the bottom. At accessibility text sizes the buttons
/// scroll with the content instead, so they never cover it.
struct CenteredScrollView<Content: View, Actions: View>: View {
    @ViewBuilder let content: Content
    @ViewBuilder let actions: Actions

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        let scrollsActions = dynamicTypeSize.isAccessibilitySize

        ScrollView {
            VStack(spacing: 24) {
                content
                    .padding(.horizontal, 24)
                if scrollsActions {
                    actions.padding(.horizontal)
                }
            }
            .multilineTextAlignment(.center)
            .padding(.vertical, 24)
            .frame(maxWidth: .infinity)
        }
        .defaultScrollAnchor(scrollsActions ? .top : .center, for: .alignment)
        .scrollBounceBehavior(.basedOnSize)
        .safeAreaInset(edge: .bottom) {
            if !scrollsActions {
                actions.padding()
            }
        }
    }
}

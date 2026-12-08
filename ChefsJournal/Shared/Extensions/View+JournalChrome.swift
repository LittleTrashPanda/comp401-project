import SwiftUI
import UIKit

// The journal draws its chrome opaque, like ink on paper, rather than in Liquid Glass. These helpers keep
// that consistent wherever a toolbar, sheet or pushed screen would otherwise pick up glass by default.

extension ToolbarContent {
    /// Draws the item as plain umber text or icon, without the shared glass capsule behind it.
    func journalToolbarItem() -> some ToolbarContent {
        sharedBackgroundVisibility(.hidden)
    }
}

extension View {
    /// Gives a sheet an opaque paper background instead of glass.
    func journalSheetBackground() -> some View {
        presentationBackground(.journalPaper)
    }

    /// Gives list and form rows the journal's paper surface instead of the system's white.
    /// Rows that set their own background keep it, since the innermost one wins.
    func journalListRow() -> some View {
        listRowBackground(Color.journalSurface)
    }

    /// Replaces the system's glass back button with a plain "‹ Back" in umber.
    func journalBackButton() -> some View {
        modifier(JournalBackButton())
    }
}

private struct JournalBackButton: ViewModifier {
    @Environment(\.dismiss) private var dismiss

    func body(content: Content) -> some View {
        content
            .navigationBarBackButtonHidden(true)
            .background(SwipeBackEnabler())
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Back", systemImage: "chevron.left") { dismiss() }
                        .labelStyle(.titleAndIcon)
                        .foregroundStyle(.journalUmber)
                        .accessibilityIdentifier("backButton")
                }
                .journalToolbarItem()
            }
    }
}

/// Hiding the system back button also turns off UIKit's swipe-from-the-edge to go back, and SwiftUI has
/// no way to turn it back on. This invisible controller hands the gesture a delegate that allows it
/// whenever there's a screen to go back to.
private struct SwipeBackEnabler: UIViewControllerRepresentable {
    func makeUIViewController(context: Context) -> Controller { Controller() }
    func updateUIViewController(_ controller: Controller, context: Context) {}

    final class Controller: UIViewController {
        override func viewDidAppear(_ animated: Bool) {
            super.viewDidAppear(animated)
            navigationController?.interactivePopGestureRecognizer?.delegate = SwipeBackDelegate.shared
        }
    }
}

/// Stateless, so one instance serves every navigation stack; it reads the stack from the gesture itself.
@MainActor
private final class SwipeBackDelegate: NSObject, UIGestureRecognizerDelegate {
    static let shared = SwipeBackDelegate()

    func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        guard let navigationController = gestureRecognizer.view?.next as? UINavigationController else { return false }
        return navigationController.viewControllers.count > 1
    }
}

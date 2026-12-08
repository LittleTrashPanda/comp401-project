import UIKit

/// Gives navigation bars the journal's serif type on an opaque paper background.
///
/// SwiftUI has no API for the font or background of the navigation bar, so this sets the UIKit
/// appearance proxy once at launch. Content never slides under glass: the bar is opaque paper with a hairline
/// rule once a page scrolls, and shows the page's own paper at the top. The tab bar, segmented controls, toggles and sliders are the
/// journal's own opaque components (see `Shared/Components`), so they need nothing here.
enum SystemControlAppearance {
    @MainActor
    static func apply() {
        let ink = UIColor(named: "JournalInk") ?? .label
        let paper = UIColor(named: "JournalPaper") ?? .systemBackground
        let rule = UIColor(named: "JournalRule") ?? .separator

        let barAppearance = UINavigationBarAppearance()
        barAppearance.configureWithOpaqueBackground()
        barAppearance.backgroundColor = paper
        barAppearance.shadowColor = rule
        barAppearance.largeTitleTextAttributes = [.font: serifFont(.largeTitle), .foregroundColor: ink]
        barAppearance.titleTextAttributes = [.font: serifFont(.headline, weight: .semibold), .foregroundColor: ink]

        // At the top of a page the bar shows the paper behind it, which keeps lists' large titles visible;
        // once content scrolls beneath, it turns opaque paper with a rule.
        let edgeAppearance = UINavigationBarAppearance()
        edgeAppearance.configureWithTransparentBackground()
        edgeAppearance.largeTitleTextAttributes = barAppearance.largeTitleTextAttributes
        edgeAppearance.titleTextAttributes = barAppearance.titleTextAttributes

        let navigationBar = UINavigationBar.appearance()
        navigationBar.standardAppearance = barAppearance
        navigationBar.compactAppearance = barAppearance
        navigationBar.scrollEdgeAppearance = edgeAppearance
        navigationBar.compactScrollEdgeAppearance = edgeAppearance
    }

    /// The serif equivalent of `Font.system(style, design: .serif)`, scaled for Dynamic Type.
    private static func serifFont(_ style: UIFont.TextStyle, weight: UIFont.Weight = .regular) -> UIFont {
        let base = UIFontDescriptor.preferredFontDescriptor(withTextStyle: style)
        let weighted = base.addingAttributes([.traits: [UIFontDescriptor.TraitKey.weight: weight]])
        let serif = weighted.withDesign(.serif) ?? weighted
        return UIFont(descriptor: serif, size: 0)
    }
}

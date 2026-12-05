import UIKit

/// Gives navigation titles, tab bar labels and segmented pickers the journal's serif type.
///
/// SwiftUI has no API for the font of these system controls, so this sets the UIKit appearance
/// proxies once at launch. Only fonts and colour change; the controls keep their system
/// backgrounds so they still adopt Liquid Glass.
enum SystemControlAppearance {
    @MainActor
    static func apply() {
        let ink = UIColor(named: "JournalInk") ?? .label

        let navigationBar = UINavigationBar.appearance()
        navigationBar.largeTitleTextAttributes = [.font: serifFont(.largeTitle), .foregroundColor: ink]
        navigationBar.titleTextAttributes = [.font: serifFont(.headline, weight: .semibold), .foregroundColor: ink]

        let tabLabelAttributes: [NSAttributedString.Key: Any] = [.font: serifFont(.caption2, weight: .medium)]
        let tabBarItem = UITabBarItem.appearance()
        tabBarItem.setTitleTextAttributes(tabLabelAttributes, for: .normal)
        tabBarItem.setTitleTextAttributes(tabLabelAttributes, for: .selected)

        let segmentAttributes: [NSAttributedString.Key: Any] = [.font: serifFont(.subheadline, weight: .medium)]
        let segmentedControl = UISegmentedControl.appearance()
        segmentedControl.setTitleTextAttributes(segmentAttributes, for: .normal)
        segmentedControl.setTitleTextAttributes(segmentAttributes, for: .selected)
    }

    /// The serif equivalent of `Font.system(style, design: .serif)`, scaled for Dynamic Type.
    private static func serifFont(_ style: UIFont.TextStyle, weight: UIFont.Weight = .regular) -> UIFont {
        let base = UIFontDescriptor.preferredFontDescriptor(withTextStyle: style)
        let weighted = base.addingAttributes([.traits: [UIFontDescriptor.TraitKey.weight: weight]])
        let serif = weighted.withDesign(.serif) ?? weighted
        return UIFont(descriptor: serif, size: 0)
    }
}

import SwiftUI

/// An opaque, paper-coloured tab bar used in place of the system's floating glass one.
/// The selected tab is marked by umber ink and a rule above it, not by colour alone.
struct JournalTabBar<Value: Hashable>: View {
    struct Item: Identifiable {
        let value: Value
        let title: LocalizedStringKey
        let systemImage: String
        let accessibilityIdentifier: String

        var id: Value { value }
    }

    let items: [Item]
    @Binding var selection: Value

    var body: some View {
        HStack(spacing: 0) {
            ForEach(items) { item in
                tabButton(item)
            }
        }
        .padding(.horizontal, Spacing.s)
        .background(.journalSurface, ignoresSafeAreaEdges: .bottom)
        .overlay(alignment: .top) {
            Rectangle().fill(.journalRule).frame(height: Sizing.hairline)
        }
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isTabBar)
    }

    private func tabButton(_ item: Item) -> some View {
        let isSelected = item.value == selection
        return Button {
            selection = item.value
        } label: {
            VStack(spacing: Spacing.xxs) {
                Image(systemName: item.systemImage)
                    .symbolVariant(isSelected ? .fill : .none)
                    .font(.title3)
                    .accessibilityHidden(true)
                Text(item.title)
                    .font(.system(.caption, design: .serif).weight(isSelected ? .semibold : .regular))
            }
            .foregroundStyle(isSelected ? .journalUmber : .journalMuted)
            .frame(maxWidth: .infinity, minHeight: Sizing.minimumTapTarget)
            .padding(.vertical, Spacing.xs)
            .overlay(alignment: .top) {
                if isSelected {
                    Rectangle().fill(.journalUmber).frame(height: Sizing.stampStroke)
                }
            }
            .contentShape(.rect)
        }
        .buttonStyle(JournalPressButtonStyle())
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityIdentifier(item.accessibilityIdentifier)
    }
}

#Preview("Light and dark") {
    @Previewable @State var selection = 0
    let items: [JournalTabBar<Int>.Item] = [
        .init(value: 0, title: "Journal", systemImage: "book.closed", accessibilityIdentifier: "journalTab"),
        .init(value: 1, title: "Search", systemImage: "magnifyingglass", accessibilityIdentifier: "searchTab"),
        .init(value: 2, title: "Settings", systemImage: "gearshape", accessibilityIdentifier: "settingsTab"),
    ]
    VStack(spacing: Spacing.section) {
        JournalTabBar(items: items, selection: $selection)
        JournalTabBar(items: items, selection: $selection)
            .environment(\.colorScheme, .dark)
    }
    .background(.journalPaper)
}

#Preview("Accessibility size") {
    @Previewable @State var selection = 1
    JournalTabBar(items: [
        .init(value: 0, title: "Journal", systemImage: "book.closed", accessibilityIdentifier: "journalTab"),
        .init(value: 1, title: "Search", systemImage: "magnifyingglass", accessibilityIdentifier: "searchTab"),
    ], selection: $selection)
    .environment(\.dynamicTypeSize, .accessibility3)
}

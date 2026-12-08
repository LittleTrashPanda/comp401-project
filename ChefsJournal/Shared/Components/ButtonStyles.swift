import SwiftUI

/// Full-width umber button for the main action of a screen or sheet.
struct PrimaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.body.weight(.semibold))
            .foregroundStyle(.journalPaper)
            .frame(maxWidth: .infinity, minHeight: Sizing.minimumTapTarget)
            .padding(.vertical, Spacing.xs)
            .background(.journalUmber, in: .rect(cornerRadius: Radius.large))
            .opacity(isEnabled ? (configuration.isPressed ? Sizing.pressedOpacity : 1) : Sizing.disabledOpacity)
    }
}

/// Umber outline button for secondary actions such as "Add Dish".
struct OutlineButtonStyle: ButtonStyle {
    var tint: Color = .journalUmber

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.body.weight(.semibold))
            .foregroundStyle(tint)
            .frame(maxWidth: .infinity, minHeight: Sizing.minimumTapTarget)
            .padding(.vertical, Spacing.xs)
            .overlay(RoundedRectangle(cornerRadius: Radius.large).strokeBorder(tint, lineWidth: Sizing.stampStroke))
            .contentShape(.rect(cornerRadius: Radius.large))
            .opacity(configuration.isPressed ? Sizing.pressedOpacity : 1)
    }
}

/// The Journal's "New Log" button, with a solid umber offset shadow that collapses when pressed.
struct NewLogButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        let offset = configuration.isPressed ? 0 : Sizing.newLogPressedOffset
        configuration.label
            .font(.body.weight(.semibold))
            .foregroundStyle(.journalInk)
            .frame(maxWidth: .infinity, minHeight: Sizing.minimumTapTarget)
            .padding(.vertical, Spacing.xs)
            .background(.journalSurface, in: .rect(cornerRadius: Radius.large))
            .overlay(RoundedRectangle(cornerRadius: Radius.large).strokeBorder(.journalInk, lineWidth: Sizing.stampStroke))
            .background(
                RoundedRectangle(cornerRadius: Radius.large)
                    .fill(.journalUmber)
                    .offset(x: offset, y: offset)
            )
            .offset(x: Sizing.newLogPressedOffset - offset, y: Sizing.newLogPressedOffset - offset)
            .animation(.snappy, value: configuration.isPressed)
    }
}

/// For tappable rows and the journal's own controls: dims while pressed, with no scaling or bounce.
struct JournalPressButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed ? Sizing.pressedOpacity : 1)
    }
}

#Preview("Buttons") {
    VStack(spacing: Spacing.m) {
        Button("Continue") {}.buttonStyle(PrimaryButtonStyle())
        Button("Save Log") {}.buttonStyle(PrimaryButtonStyle()).disabled(true)
        Button("Add Dish", systemImage: "plus") {}.buttonStyle(OutlineButtonStyle())
        Button("New Log", systemImage: "plus") {}.buttonStyle(NewLogButtonStyle())
    }
    .padding()
    .background(.journalPaper)
}

#Preview("Accessibility size") {
    VStack(spacing: Spacing.m) {
        Button("Continue") {}.buttonStyle(PrimaryButtonStyle())
        Button("New Log", systemImage: "plus") {}.buttonStyle(NewLogButtonStyle())
    }
    .padding()
    .environment(\.dynamicTypeSize, .accessibility3)
}

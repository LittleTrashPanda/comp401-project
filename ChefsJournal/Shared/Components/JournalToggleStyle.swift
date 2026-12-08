import SwiftUI

/// An opaque switch used in place of the system's glass one: an umber track when on, ruled when off,
/// with a paper knob that slides across without stretching. VoiceOver and UI tests still see a switch.
struct JournalToggleStyle: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View {
        JournalToggle(configuration: configuration)
    }
}

private struct JournalToggle: View {
    let configuration: ToggleStyleConfiguration

    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        Button {
            withAnimation(Timing.controlChange) { configuration.isOn.toggle() }
        } label: {
            HStack(spacing: Spacing.s) {
                configuration.label
                    .frame(maxWidth: .infinity, alignment: .leading)
                track
            }
            .frame(minHeight: Sizing.minimumTapTarget)
            .contentShape(.rect)
        }
        .buttonStyle(JournalPressButtonStyle())
        .opacity(isEnabled ? 1 : Sizing.disabledOpacity)
        .accessibilityRepresentation {
            Toggle(isOn: configuration.$isOn) { configuration.label }
        }
    }

    private var track: some View {
        Capsule()
            .fill(configuration.isOn ? Color.journalUmber : .journalRule)
            .frame(width: Sizing.toggleTrackWidth, height: Sizing.toggleTrackHeight)
            .overlay(alignment: configuration.isOn ? .trailing : .leading) {
                Circle()
                    .fill(.journalPaper)
                    .overlay(Circle().strokeBorder(.journalRule, lineWidth: Sizing.hairline))
                    .padding(Sizing.toggleKnobInset)
            }
    }
}

#Preview("On, off and disabled") {
    @Previewable @State var isOn = true
    @Previewable @State var isOff = false
    VStack(spacing: Spacing.m) {
        Toggle("Include photos", isOn: $isOn)
        Toggle("Would order again", isOn: $isOff)
        Toggle("Sync with iCloud", isOn: .constant(false)).disabled(true)
    }
    .toggleStyle(JournalToggleStyle())
    .padding()
    .background(.journalPaper)
}

#Preview("Accessibility size, dark") {
    @Previewable @State var isOn = true
    Toggle("Contribute anonymous insights", isOn: $isOn)
        .toggleStyle(JournalToggleStyle())
        .padding()
        .background(.journalPaper)
        .environment(\.dynamicTypeSize, .accessibility3)
        .preferredColorScheme(.dark)
}

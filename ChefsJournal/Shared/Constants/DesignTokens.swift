import SwiftUI

// MARK: - Colours (asset-catalog colour sets with Any/Dark appearances)
//
// An earthen, pen-and-paper palette: warm paper, graphite ink, umber accents. Text on an umber fill uses
// journalPaper, which keeps at least 6:1 contrast in Light and Dark Mode.

extension ShapeStyle where Self == Color {
    /// Screen background, a warm notebook paper.
    static var journalPaper: Color { Color("JournalPaper") }
    /// Grouped settings and fields.
    static var journalSurface: Color { Color("JournalSurface") }
    /// Primary text and the Been-a-while card.
    static var journalInk: Color { Color("JournalInk") }
    /// Secondary text.
    static var journalMuted: Color { Color("JournalMuted") }
    /// Dividers and field borders.
    static var journalRule: Color { Color("JournalRule") }
    /// Actions, dish scores, selected state.
    static var journalUmber: Color { Color("JournalUmber") }
    /// Selected chip fill and soft accent backgrounds.
    static var journalUmberSoft: Color { Color("JournalUmberSoft") }
    /// Allergens, caution, destructive.
    static var journalTerracotta: Color { Color("JournalTerracotta") }
    /// Heads-up background.
    static var journalTerracottaSoft: Color { Color("JournalTerracottaSoft") }
    /// Would order again, Improving, synced.
    static var journalSuccess: Color { Color("JournalSuccess") }
    /// Been-a-while eyebrow and ring, owner avatar.
    static var journalOchre: Color { Color("JournalOchre") }
}

// MARK: - Typography (Dynamic Type text styles only)

extension Font {
    static let journalLargeTitle = Font.system(.largeTitle, design: .serif)
    static let journalTitle = Font.system(.title, design: .serif)
    static let journalCardTitle = Font.system(.title2, design: .serif)
    static let journalSubtitle = Font.system(.title3, design: .serif)
    static let journalRowName = Font.system(.body, design: .serif).weight(.semibold)
    static let journalScore = Font.system(.title3, design: .serif).monospacedDigit()
    static let journalLargeScore = Font.system(.largeTitle, design: .serif).monospacedDigit()
    static let journalEyebrow = Font.caption.weight(.semibold)
}

enum Typography {
    /// Letter spacing for uppercase eyebrow labels.
    static let eyebrowTracking: CGFloat = 1.4
    static let minimumScaleFactor: CGFloat = 0.6
}

// MARK: - Spacing, radius and sizes

enum Spacing {
    static let xxs: CGFloat = 3
    static let xs: CGFloat = 7
    static let s: CGFloat = 11
    static let m: CGFloat = 16
    static let gutter: CGFloat = 20
    static let section: CGFloat = 24
}

enum Radius {
    /// Fields and the score pair.
    static let small: CGFloat = 10
    /// Heads-up, grouped surfaces, search field.
    static let medium: CGFloat = 16
    /// Primary buttons and sheets.
    static let large: CGFloat = 24
    /// Top corners of the arched dish thumbnail.
    static let arch: CGFloat = 34
}

enum Sizing {
    static let minimumTapTarget: CGFloat = 44
    static let hairline: CGFloat = 1
    static let stampStroke: CGFloat = 2
    /// The round dish-average stamp on visit rows.
    static let scoreStamp: CGFloat = 55
    static let visitRowPhoto: CGFloat = 52
    static let dishRowPhoto: CGFloat = 64
    /// Decode size for the dish gallery's floating tiles.
    static let galleryTile: CGFloat = 128
    static let newLogPressedOffset: CGFloat = 4
    /// The journal's own switch, sized like the system one so rows keep their rhythm.
    static let toggleTrackWidth: CGFloat = 51
    static let toggleTrackHeight: CGFloat = 31
    static let toggleKnobInset: CGFloat = 3
    /// The score slider: a ruled track with a tick for each score and a round thumb.
    static let sliderTrackHeight: CGFloat = 6
    static let sliderThumb: CGFloat = 26
    static let sliderTickHeight: CGFloat = 8
    static let disabledOpacity: Double = 0.4
    static let softFillOpacity: Double = 0.12
    static let pressedOpacity: Double = 0.8
    static let heroAspectRatio: CGFloat = 4.0 / 3.0
    static let heroPhotoSide: CGFloat = 360
    static let avatar: CGFloat = 40
    /// The pencil in the Journal's burger sketch.
    static let sketchPencil: CGFloat = 22
}

enum MapStyle {
    /// How much ground the location maps show around their centre, in metres.
    static let regionSpan: Double = 800
    /// The fixed pin drawn over the centre of the pick-a-location map.
    static let centerPinSize: CGFloat = 44
    static let routeLineWidth: CGFloat = 6
}

enum Timing {
    /// Selection changes in the journal's own controls: a plain ease, with no bounce or stretch.
    static let controlChange: Animation = .easeInOut(duration: 0.18)
    static let successToastDuration: Duration = .seconds(2.6)
    /// Pause before the Journal's burger sketch starts, so it begins once the screen has settled.
    static let sketchDelay: Duration = .milliseconds(400)
    /// How long the pencil takes to draw the whole burger. Raise it to slow the sketch down.
    static let sketchDuration: Double = 2.6
    /// One frame or so between clearing the sketch and redrawing it.
    static let sketchResetPause: Duration = .milliseconds(30)
}


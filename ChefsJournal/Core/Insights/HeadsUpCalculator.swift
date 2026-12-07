import Foundation

/// A dish that's a problem for one or more diners because of a dietary tag.
struct HeadsUpItem: Sendable, Hashable {
    /// Beyond this many visits the dates collapse into "and 2 earlier visits", keeping the banner short.
    static let maximumDatesListed = 2

    let dishName: String
    let tag: String
    let dinerNames: [String]
    /// The date of every visit where the dish was flagged, newest first.
    let visitDates: [Date]

    /// e.g. "Calzone — contains gluten (Eliza)".
    func line(locale: Locale = .autoupdatingCurrent) -> String {
        let tagText = DietaryTag.title(for: tag, locale: locale).lowercased(with: locale)
        let names = dinerNames.formatted(.list(type: .and).locale(locale))
        return String(localized: "\(dishName) — \(tagText) (\(names))", locale: locale)
    }

    /// Which visit the flag came from, e.g. "From the Nov 15, 2026 visit". Nil when no date is known.
    func visitsLine(locale: Locale = .autoupdatingCurrent) -> String? {
        let dates = visitDates.map { $0.formatted(.dateTime.day().month(.abbreviated).year().locale(locale)) }
        switch dates.count {
        case 0:
            return nil
        case 1:
            return String(localized: "From the \(dates[0]) visit", locale: locale)
        case ...Self.maximumDatesListed:
            let listed = dates.formatted(.list(type: .and).locale(locale))
            return String(localized: "From the \(listed) visits", locale: locale)
        default:
            let earlier = String(AttributedString(localized: "^[\(dates.count - 1) earlier visit](inflect: true)",
                                                  locale: locale).characters)
            return String(localized: "From the \(dates[0]) visit and \(earlier)", locale: locale)
        }
    }

    /// The banner's two lines for this item.
    func bannerLine(locale: Locale = .autoupdatingCurrent) -> HeadsUpLine {
        HeadsUpLine(text: line(locale: locale), detail: visitsLine(locale: locale))
    }
}

enum HeadsUpCalculator {
    /// Only tags marked as a problem for a diner produce an item. Items are merged per dish name + tag,
    /// keeping every visit the flag was logged on.
    static func items(for dishes: [DishSnapshot]) -> [HeadsUpItem] {
        var entries: [String: (dishName: String, tag: String, diners: Set<String>, visits: [UUID: Date])] = [:]
        for dish in dishes {
            for flag in dish.flags where !flag.problemFor.isEmpty {
                let key = "\(dish.matchingKey)|\(flag.tag.matchingKey)"
                var entry = entries[key] ?? (dish.name.trimmed, flag.tag, [], [:])
                entry.diners.formUnion(flag.problemFor.map(\.name))
                entry.visits[dish.visitID] = dish.date
                entries[key] = entry
            }
        }
        return entries.values
            .map { entry in
                HeadsUpItem(dishName: entry.dishName, tag: entry.tag, dinerNames: entry.diners.sorted(),
                            visitDates: entry.visits.values.sorted(by: >))
            }
            .sorted { ($0.dishName.matchingKey, $0.tag) < ($1.dishName.matchingKey, $1.tag) }
    }
}

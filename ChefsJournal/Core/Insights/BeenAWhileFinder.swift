import Foundation

/// A favourite restaurant to remind the person about, and when.
struct BeenAWhileReminder: Identifiable, Sendable, Hashable {
    /// Unique to the restaurant and its last visit, so each stretch away gets one reminder.
    let id: String
    let restaurantID: UUID
    let restaurantName: String
    /// The restaurant's average dish score.
    let averageScore: Double
    let lastVisited: Date
    let fireDate: Date
}

/// Which reminders to schedule now, and every reminder ID that still describes a current stretch away.
struct BeenAWhilePlan: Sendable, Equatable {
    let reminders: [BeenAWhileReminder]
    let currentIDs: Set<String>
}

enum BeenAWhileFinder {
    static let minimumAverage = 8.0
    static let minimumDaysSinceVisit = 21
    static let reminderHour = 17
    /// Reminders already due when first planned (e.g. an existing journal) are capped so they don't arrive in a burst.
    static let maximumOverdueReminders = 2
    /// iOS keeps at most 64 pending notifications per app; stay well under it.
    static let maximumPendingReminders = 30

    /// Restaurants whose dishes average 8+ get a reminder at 5 PM on the day they reach 3 weeks without a visit.
    /// Ones that are already past that point get one reminder at the next 5 PM, unless `alreadyReminded`
    /// shows this stretch away was reminded about before.
    static func plan(restaurants: [RestaurantSnapshot], now: Date, alreadyReminded: Set<String>,
                     calendar: Calendar = .current) -> BeenAWhilePlan {
        var upcoming: [BeenAWhileReminder] = []
        var overdue: [BeenAWhileReminder] = []
        var currentIDs: Set<String> = []
        for restaurant in restaurants {
            let summary = RestaurantStatsCalculator.summary(for: restaurant.visits)
            guard let average = summary.averageDishScore, let lastVisited = summary.lastVisited,
                  average >= minimumAverage,
                  let dueDate = dueDate(after: lastVisited, calendar: calendar) else { continue }
            let id = reminderID(restaurantID: restaurant.id, lastVisited: lastVisited)
            currentIDs.insert(id)
            let reminder = { (fireDate: Date) in
                BeenAWhileReminder(id: id, restaurantID: restaurant.id, restaurantName: restaurant.name,
                                   averageScore: average, lastVisited: lastVisited, fireDate: fireDate)
            }
            if dueDate > now {
                upcoming.append(reminder(dueDate))
            } else if !alreadyReminded.contains(id), let next = nextReminderTime(after: now, calendar: calendar) {
                overdue.append(reminder(next))
            }
        }
        let cappedOverdue = overdue.sorted { $0.averageScore > $1.averageScore }.prefix(maximumOverdueReminders)
        let reminders = (Array(cappedOverdue) + upcoming.sorted { $0.fireDate < $1.fireDate })
            .prefix(maximumPendingReminders)
        return BeenAWhilePlan(reminders: Array(reminders), currentIDs: currentIDs)
    }

    static func reminderID(restaurantID: UUID, lastVisited: Date) -> String {
        "beenAWhile.\(restaurantID.uuidString).\(Int(lastVisited.timeIntervalSince1970))"
    }

    /// 5 PM on the day the restaurant reaches three weeks without a visit.
    static func dueDate(after lastVisited: Date, calendar: Calendar) -> Date? {
        let dueDay = calendar.date(byAdding: .day, value: minimumDaysSinceVisit, to: calendar.startOfDay(for: lastVisited))
        return dueDay.flatMap { calendar.date(bySettingHour: reminderHour, minute: 0, second: 0, of: $0) }
    }

    /// Today at 5 PM if that's still ahead, otherwise tomorrow at 5 PM.
    static func nextReminderTime(after now: Date, calendar: Calendar) -> Date? {
        guard let today = calendar.date(bySettingHour: reminderHour, minute: 0, second: 0, of: now) else { return nil }
        return today > now ? today : calendar.date(byAdding: .day, value: 1, to: today)
    }
}

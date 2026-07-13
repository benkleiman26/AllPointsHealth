import Foundation

/// Time-of-day greeting based on the actual device clock (CLAUDE.md §3.2).
enum Greeting {
    static func forNow(_ date: Date = Date(), calendar: Calendar = .current) -> String {
        switch calendar.component(.hour, from: date) {
        case 5..<12: return "Good morning"
        case 12..<17: return "Good afternoon"
        default: return "Good evening"
        }
    }
}

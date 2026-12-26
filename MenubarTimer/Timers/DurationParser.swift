import Foundation

/// Reads a typed duration such as `25`, `90s`, `1h30` or `1h 15m 10s`.
///
/// A number without a unit means minutes. After another unit it means the next
/// smaller one, so `1h30` is 1 hour 30 minutes. The result is in seconds, or
/// `nil` if the input is invalid, zero, or 100 hours and more.
func parseDuration(_ input: String) -> TimeInterval? {
    let limit = 100 * 3600
    var rest = input.lowercased()[...]
    var total = 0
    var previousUnit: Int?

    while let match = rest.prefixMatch(of: /\s*(\d+)\s*([hms]?)\s*/) {
        guard let number = Int(match.1), number < limit else { return nil }
        rest = rest[match.range.upperBound...]

        let unit: Int
        switch match.2 {
        case "h": unit = 3600
        case "m": unit = 60
        case "s": unit = 1
        default:
            guard rest.isEmpty else { return nil }
            unit = previousUnit.map { $0 / 60 } ?? 60
        }

        // Units must get smaller. This also rejects a number after seconds,
        // where no smaller unit is left.
        guard unit > 0, unit < previousUnit ?? .max else { return nil }
        total += number * unit
        previousUnit = unit
    }

    guard rest.isEmpty, total > 0, total < limit else { return nil }
    return TimeInterval(total)
}

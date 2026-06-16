import Foundation

struct QuantityParser {
    static func parse(_ text: String) -> (value: Double, unit: String)? {
        let trimmedText = text
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: ",", with: ".")

        guard !trimmedText.isEmpty else {
            return nil
        }

        let pattern = #"([0-9]+(?:\.[0-9]+)?)\s*([[:alpha:]А-Яа-я]+)"#
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let match = regex.firstMatch(
                in: trimmedText,
                range: NSRange(trimmedText.startIndex..<trimmedText.endIndex, in: trimmedText)
              ),
              let valueRange = Range(match.range(at: 1), in: trimmedText),
              let unitRange = Range(match.range(at: 2), in: trimmedText),
              let value = Double(trimmedText[valueRange]) else {
            return nil
        }

        return (
            value: value,
            unit: String(trimmedText[unitRange])
        )
    }
}

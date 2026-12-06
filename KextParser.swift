import Foundation

struct LoadedKext: Equatable {
    let identifier: String
    let version: String
    let uuid: String?
    var applePrefix: Bool { identifier.hasPrefix("com.apple.") }
    var name: String { identifier.split(separator: ".").last.map(String.init) ?? identifier }

    var details: String {
        "\(identifier) (\(version))  \(uuid ?? "UUID unavailable")"
    }
}

struct KextParseResult {
    let entries: [LoadedKext]
    let unrecognizedRows: Int
}

enum KextParser {
    // Match the five standard columns before bundle ID; do not retain addresses.
    private static let row = try! NSRegularExpression(pattern:
        #"^\s*\d+\s+\d+\s+\S+\s+\S+\s+\S+\s+([A-Za-z0-9_.-]+)\s+\(([^)]*)\)\s*(.*)$"#)
    private static let candidate = try! NSRegularExpression(pattern: #"^\s*\d+\s+\d+\s+"#)

    static func parse(_ output: String) -> KextParseResult {
        var entries: [LoadedKext] = []
        var skipped = 0
        for part in output.split(whereSeparator: \.isNewline) {
            let line = String(part)
            let ns = line as NSString
            let range = NSRange(location: 0, length: ns.length)
            guard let match = row.firstMatch(in: line, range: range) else {
                if candidate.firstMatch(in: line, range: range) != nil { skipped += 1 }
                continue
            }
            let identifier = ns.substring(with: match.range(at: 1))
            let version = ns.substring(with: match.range(at: 2))
            let tail = ns.substring(with: match.range(at: 3))
            let token = tail.split(whereSeparator: \.isWhitespace).first.map(String.init)
            let uuid = token.flatMap { UUID(uuidString: $0)?.uuidString }
            entries.append(LoadedKext(identifier: identifier, version: version, uuid: uuid))
        }
        return KextParseResult(entries: entries.sorted {
            $0.identifier.localizedCaseInsensitiveCompare($1.identifier) == .orderedAscending
        }, unrecognizedRows: skipped)
    }
}

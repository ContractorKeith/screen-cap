import Foundation

public struct FilenameTemplate: Sendable {
    public enum Kind: String, Sendable, CaseIterable {
        case area, window, fullscreen, scrolling
    }

    public struct Context: Equatable, Sendable {
        public var app: String?
        public var window: String?
        public var kind: Kind?

        public init(app: String? = nil, window: String? = nil, kind: Kind? = nil) {
            self.app = app
            self.window = window
            self.kind = kind
        }
    }

    public static let maxLength = 200
    public static let fallbackName = "ScreenCap"
    static let illegalCharacters = CharacterSet(charactersIn: "/\\:*?\"<>|")
        .union(.controlCharacters)
        .union(.newlines)
    static let maxAttempts = 10_000

    public let template: String
    public let format: ImageFormat
    private let clock: @Sendable () -> Date
    private let timeZone: TimeZone

    public init(
        _ template: String,
        format: ImageFormat,
        clock: @escaping @Sendable () -> Date = Date.init,
        timeZone: TimeZone = .current
    ) {
        self.template = template
        self.format = format
        self.clock = clock
        self.timeZone = timeZone
    }

    public func filename(context: Context = Context(), counter: Int = 1) -> String {
        filename(stem: render(context: context, date: clock(), counter: counter), suffix: "")
    }

    public func uniqueURL(
        in folder: URL,
        context: Context = Context(),
        fileExists: (URL) -> Bool = { FileManager.default.fileExists(atPath: $0.path) }
    ) -> URL {
        let candidates = candidateURLs(in: folder, context: context)
        for url in candidates.names where !fileExists(url) { return url }
        return candidates.fallback
    }

    public func reserveUniqueURL(in folder: URL, context: Context = Context()) throws -> URL {
        let candidates = candidateURLs(in: folder, context: context)
        for url in candidates.names where try Self.createExclusively(url) { return url }
        guard try Self.createExclusively(candidates.fallback) else {
            throw CocoaError(.fileWriteFileExists, userInfo: [NSFilePathErrorKey: folder.path])
        }
        return candidates.fallback
    }

    private static func createExclusively(_ url: URL) throws -> Bool {
        do {
            try Data().write(to: url, options: .withoutOverwriting)
            return true
        } catch CocoaError.fileWriteFileExists {
            return false
        }
    }

    private func candidateURLs(in folder: URL, context: Context) -> (names: LazyMapSequence<ClosedRange<Int>, URL>,
                                                                       fallback: URL) {
        let date = clock()
        let usesCounter = template.contains("{counter}")
        let baseStem = render(context: context, date: date, counter: 1)
        let names = (1...Self.maxAttempts).lazy.map { attempt in
            let name = usesCounter
                ? filename(stem: render(context: context, date: date, counter: attempt), suffix: "")
                : filename(stem: baseStem, suffix: attempt == 1 ? "" : " \(attempt)")
            return folder.appendingPathComponent(name, isDirectory: false)
        }
        let fallback = folder.appendingPathComponent(filename(stem: baseStem, suffix: " \(UUID().uuidString)"))
        return (names, fallback)
    }

    func render(context: Context, date: Date, counter: Int) -> String {
        let dateText = stamp(date, "yyyy-MM-dd")
        let timeText = stamp(date, "HH.mm.ss")
        let tokens: [String: String] = [
            "{date}": dateText,
            "{time}": timeText,
            "{datetime}": "\(dateText) \(timeText)",
            "{app}": context.app ?? "",
            "{window}": context.window ?? "",
            "{counter}": String(counter),
            "{kind}": context.kind?.rawValue ?? ""
        ]
        var result = ""
        var rest = template[...]
        while let open = rest.firstIndex(of: "{"), let close = rest[open...].firstIndex(of: "}") {
            result += rest[..<open]
            if let value = tokens[String(rest[open...close])] {
                result += value
                rest = rest[rest.index(after: close)...]
            } else {
                result += "{"
                rest = rest[rest.index(after: open)...]
            }
        }
        result += rest
        return Self.sanitize(result)
    }

    static func sanitize(_ name: String) -> String {
        let scalars = name.unicodeScalars.compactMap { scalar -> Unicode.Scalar? in
            if CharacterSet.whitespacesAndNewlines.contains(scalar) { return " " }
            return illegalCharacters.contains(scalar) ? nil : scalar
        }
        let stripped = String(String.UnicodeScalarView(scalars))
        var cleaned = stripped.split(whereSeparator: \.isWhitespace).joined(separator: " ")
        while cleaned.hasPrefix(".") {
            cleaned.removeFirst()
            cleaned = cleaned.trimmingCharacters(in: .whitespaces)
        }
        return cleaned
    }

    private func filename(stem: String, suffix: String) -> String {
        let base = stem.isEmpty ? Self.fallbackName : stem
        let room = max(Self.maxLength - suffix.utf8.count, 1)
        let truncated = Self.prefix(base, maxBytes: room).trimmingCharacters(in: .whitespaces)
        return "\(truncated)\(suffix).\(format.fileExtension)"
    }

    static func prefix(_ string: String, maxBytes: Int) -> String {
        guard string.utf8.count > maxBytes else { return string }
        var bytes = 0
        var end = string.startIndex
        for index in string.indices {
            let next = string.index(after: index)
            bytes += string[index..<next].utf8.count
            if bytes > maxBytes { break }
            end = next
        }
        return String(string[..<end])
    }

    private func stamp(_ date: Date, _ pattern: String) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.timeZone = timeZone
        formatter.dateFormat = pattern
        return formatter.string(from: date)
    }
}

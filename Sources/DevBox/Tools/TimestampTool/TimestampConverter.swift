import Foundation

enum TimestampUnit: String, CaseIterable, Identifiable {
    case seconds = "s"
    case milliseconds = "ms"

    var id: String { rawValue }

    var label: String {
        switch self {
        case .seconds: return "秒 (10位)"
        case .milliseconds: return "毫秒 (13位)"
        }
    }
}

struct TimezoneOption: Identifiable, Hashable {
    let id: String
    let label: String
    let timeZone: TimeZone

    static let presets: [TimezoneOption] = {
        var list: [TimezoneOption] = [
            TimezoneOption(id: "Asia/Shanghai", label: "UTC+8 上海", timeZone: TimeZone(identifier: "Asia/Shanghai") ?? .current),
            TimezoneOption(id: "UTC", label: "UTC 零时区", timeZone: TimeZone(secondsFromGMT: 0)!),
            TimezoneOption(id: "America/New_York", label: "UTC-5 纽约", timeZone: TimeZone(identifier: "America/New_York") ?? .current),
            TimezoneOption(id: "Asia/Tokyo", label: "UTC+9 东京", timeZone: TimeZone(identifier: "Asia/Tokyo") ?? .current),
            TimezoneOption(id: "local", label: "系统本地时区", timeZone: .current)
        ]
        return list
    }()
}

struct TimestampConversionResult: Equatable {
    let date: Date
    let seconds: Int64
    let milliseconds: Int64
    let formattedLocal: String
    let iso8601: String
    let relativeSummary: String
}

enum TimestampConverter {
    private static let dateFormats: [String] = [
        "yyyy-MM-dd HH:mm:ss.SSS",
        "yyyy-MM-dd HH:mm:ss",
        "yyyy-MM-dd HH:mm",
        "yyyy-MM-dd HH",
        "yyyy-MM-dd",
        "yyyy-M-d H:m:s",
        "yyyy-M-d H:m",
        "yyyy-M-d H",
        "yyyy-M-d",
        "yyyy/MM/dd HH:mm:ss",
        "yyyy/MM/dd HH:mm",
        "yyyy/MM/dd HH",
        "yyyy/MM/dd",
        "yyyy/M/d H:m:s",
        "yyyy/M/d H:m",
        "yyyy/M/d H",
        "yyyy/M/d",
        "yyyy.MM.dd HH:mm:ss",
        "yyyy.MM.dd HH:mm",
        "yyyy.MM.dd HH",
        "yyyy.MM.dd",
        "yyyy年M月d日 H时m分s秒",
        "yyyy年M月d日H时m分s秒",
        "yyyy年M月d日 H时m分",
        "yyyy年M月d日H时m分",
        "yyyy年M月d日 H时",
        "yyyy年M月d日H时",
        "yyyy年M月d日 H点",
        "yyyy年M月d日H点",
        "yyyy年M月d日",
        "yyyyMMddHHmmss",
        "yyyyMMddHHmm",
        "yyyyMMddHH",
        "yyyyMMdd"
    ]

    static func parse(
        input: String,
        preferredUnit: TimestampUnit,
        timeZone: TimeZone,
        referenceDate: Date = Date()
    ) -> TimestampConversionResult? {
        let trimmed = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }

        // 1. Check numeric Unix timestamp (supports optional leading minus)
        let isSignedDigits = (trimmed.hasPrefix("-") && trimmed.dropFirst().allSatisfy(\.isNumber) && trimmed.count > 1)
            || trimmed.allSatisfy(\.isNumber)

        if isSignedDigits, let numeric = Double(trimmed) {
            let digitCount = trimmed.hasPrefix("-") ? trimmed.count - 1 : trimmed.count
            // Compact date strings: 8 (yyyyMMdd), 12 (yyyyMMddHHmm), 14 (yyyyMMddHHmmss)
            if !trimmed.hasPrefix("-"), (digitCount == 8 || digitCount == 12 || digitCount == 14),
               let compactDate = parseCompactDigits(trimmed, timeZone: timeZone) {
                return buildResult(for: compactDate, timeZone: timeZone, referenceDate: referenceDate)
            }

            let date: Date
            if digitCount >= 13 {
                date = Date(timeIntervalSince1970: numeric / 1000.0)
            } else if digitCount == 10 {
                date = Date(timeIntervalSince1970: numeric)
            } else {
                switch preferredUnit {
                case .seconds:
                    date = Date(timeIntervalSince1970: numeric)
                case .milliseconds:
                    date = Date(timeIntervalSince1970: numeric / 1000.0)
                }
            }
            return buildResult(for: date, timeZone: timeZone, referenceDate: referenceDate)
        }

        // 2. Decimal timestamp (e.g. 1766373552.123)
        if let decimal = Double(trimmed), trimmed.contains(".") {
            let integerPartCount = trimmed.split(separator: ".").first?.count ?? 0
            if integerPartCount >= 9 && integerPartCount <= 11 {
                return buildResult(for: Date(timeIntervalSince1970: decimal), timeZone: timeZone, referenceDate: referenceDate)
            }
        }

        // 3. ISO 8601
        if let isoDate = parseISO8601(trimmed) {
            return buildResult(for: isoDate, timeZone: timeZone, referenceDate: referenceDate)
        }

        // 4. Standard & partial date/hour strings (e.g. "2026-12-22 11", "2026年12月22日 11时")
        let normalized = trimmed
            .replacingOccurrences(of: "T", with: " ")
            .replacingOccurrences(of: "  ", with: " ")

        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = timeZone
        formatter.isLenient = false

        for format in dateFormats {
            formatter.dateFormat = format
            if let parsed = formatter.date(from: normalized) {
                return buildResult(for: parsed, timeZone: timeZone, referenceDate: referenceDate)
            }
        }

        return nil
    }

    static func buildResult(
        for date: Date,
        timeZone: TimeZone,
        referenceDate: Date = Date()
    ) -> TimestampConversionResult {
        let sec = Int64(floor(date.timeIntervalSince1970))
        let ms = Int64((date.timeIntervalSince1970 * 1000.0).rounded())

        let localFormatter = DateFormatter()
        localFormatter.locale = Locale(identifier: "en_US_POSIX")
        localFormatter.timeZone = timeZone
        localFormatter.dateFormat = "yyyy-MM-dd HH:mm:ss"

        let isoFormatter = ISO8601DateFormatter()
        isoFormatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        isoFormatter.timeZone = TimeZone(secondsFromGMT: 0)

        let relative = formatRelativeAndCalendar(date: date, timeZone: timeZone, referenceDate: referenceDate)

        return TimestampConversionResult(
            date: date,
            seconds: sec,
            milliseconds: ms,
            formattedLocal: localFormatter.string(from: date),
            iso8601: isoFormatter.string(from: date),
            relativeSummary: relative
        )
    }

    private static func parseCompactDigits(_ text: String, timeZone: TimeZone) -> Date? {
        let format: String
        switch text.count {
        case 8: format = "yyyyMMdd"
        case 12: format = "yyyyMMddHHmm"
        case 14: format = "yyyyMMddHHmmss"
        default: return nil
        }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = timeZone
        formatter.isLenient = false
        formatter.dateFormat = format
        return formatter.date(from: text)
    }

    private static func parseISO8601(_ text: String) -> Date? {
        let withFractional = ISO8601DateFormatter()
        withFractional.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let d = withFractional.date(from: text) { return d }

        let standard = ISO8601DateFormatter()
        standard.formatOptions = [.withInternetDateTime]
        return standard.date(from: text)
    }

    private static func formatRelativeAndCalendar(date: Date, timeZone: TimeZone, referenceDate: Date) -> String {
        let diff = date.timeIntervalSince(referenceDate)
        let absDiff = abs(diff)
        let relText: String
        if absDiff < 5 {
            relText = "刚刚"
        } else {
            let suffix = diff < 0 ? "前" : "后"
            if absDiff < 60 {
                relText = "\(Int(absDiff)) 秒\(suffix)"
            } else if absDiff < 3600 {
                relText = "\(Int(absDiff / 60)) 分钟\(suffix)"
            } else if absDiff < 86400 {
                relText = "\(Int(absDiff / 3600)) 小时\(suffix)"
            } else {
                relText = "\(Int(absDiff / 86400)) 天\(suffix)"
            }
        }

        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let weekOfYear = calendar.component(.weekOfYear, from: date)
        let weekday = calendar.component(.weekday, from: date)
        let weekdayNames = ["星期日", "星期一", "星期二", "星期三", "星期四", "星期五", "星期六"]
        let weekdayName = weekdayNames[(weekday - 1) % 7]

        return "\(relText) · 第 \(weekOfYear) 周 · \(weekdayName)"
    }
}

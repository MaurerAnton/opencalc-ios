// SPDX-License-Identifier: GPL-3.0-only
// History.swift - Calculation history model and persistence ported from OpenCalc

import Foundation

public struct HistoryItem: Codable, Equatable, Identifiable, Sendable {
    public var calculation: String
    public var result: String
    public var time: String
    public var id: String

    enum CodingKeys: String, CodingKey {
        case calculation
        case result
        case time
        case id
    }

    public init(
        calculation: String,
        result: String,
        time: String,
        id: String = UUID().uuidString
    ) {
        self.calculation = calculation
        self.result = result
        self.time = time
        self.id = id
    }

    public var timestampMillis: Int64? {
        guard !time.isEmpty else { return nil }
        return Int64(time)
    }

    public var date: Date? {
        guard let ms = timestampMillis else { return nil }
        return Date(timeIntervalSince1970: Double(ms) / 1000.0)
    }

    public var relativeTimeLabel: String {
        guard let date = date else { return "" }
        return HistoryDateFormatter.relativeSpanString(for: date, relativeTo: Date())
    }
}

public enum HistoryDateFormatter {
    public static func relativeSpanString(for date: Date, relativeTo now: Date) -> String {
        let diff = now.timeIntervalSince(date)
        if diff < 0 {
            return "in the future"
        }
        let dayInMillis: TimeInterval = 86_400
        if diff < dayInMillis {
            let cal = Calendar.current
            if cal.isDate(date, inSameDayAs: now) {
                return "Today"
            }
            return "Yesterday"
        }
        let days = Int(diff / dayInMillis)
        if days == 0 && !cal.isDate(date, inSameDayAs: now) {
            return "Yesterday"
        }
        if days <= 1 {
            return "Yesterday"
        }
        if days < 7 {
            return "\(days) days ago"
        }
        let weeks = days / 7
        if weeks == 1 {
            return "1 week ago"
        }
        if days < 30 {
            return "\(weeks) weeks ago"
        }
        let months = days / 30
        if months == 1 {
            return "1 month ago"
        }
        if days < 365 {
            return "\(months) months ago"
        }
        let years = days / 365
        if years == 1 {
            return "1 year ago"
        }
        return "\(years) years ago"
    }

    public static func sameDateBucket(_ lhs: HistoryItem, _ rhs: HistoryItem, relativeTo now: Date = Date()) -> Bool {
        guard let lDate = lhs.date, let rDate = rhs.date else {
            return lhs.time.isEmpty && rhs.time.isEmpty
        }
        return relativeSpanString(for: lDate, relativeTo: now) == relativeSpanString(for: rDate, relativeTo: now)
    }
}

public final class HistoryStore {
    private let defaults: UserDefaults
    private let key: String

    public init(defaults: UserDefaults = .standard, key: String = PreferencesKeys.history) {
        self.defaults = defaults
        self.key = key
    }

    public func load() -> [HistoryItem] {
        guard let data = defaults.data(forKey: key) else {
            // Also support legacy JSON string if stored as string
            if let jsonString = defaults.string(forKey: key),
               let rawData = jsonString.data(using: .utf8) {
                return decode(rawData)
            }
            return []
        }
        return decode(data)
    }

    public func save(_ items: [HistoryItem], maxSize: Int = 50) {
        var list = items
        if maxSize >= 0 {
            while list.count > maxSize {
                list.removeFirst()
            }
        }
        if let data = try? JSONEncoder().encode(list) {
            defaults.set(data, forKey: key)
        }
    }

    public func saveJSONString(_ items: [HistoryItem], maxSize: Int = 50) -> String {
        var list = items
        if maxSize >= 0 {
            while list.count > maxSize {
                list.removeFirst()
            }
        }
        guard let data = try? JSONEncoder().encode(list) else {
            return "[]"
        }
        return String(data: data, encoding: .utf8) ?? "[]"
    }

    public func loadFromJSONString(_ jsonString: String?) -> [HistoryItem] {
        guard let jsonString = jsonString, let data = jsonString.data(using: .utf8) else {
            return []
        }
        return decode(data)
    }

    public func item(withId id: String) -> HistoryItem? {
        load().first { $0.id == id }
    }

    public func updateItem(_ item: HistoryItem, maxSize: Int) {
        var items = load()
        if let idx = items.firstIndex(where: { $0.id == item.id }) {
            items[idx] = item
            save(items, maxSize: maxSize)
        }
    }

    public func append(_ item: HistoryItem, maxSize: Int) -> [HistoryItem] {
        var items = load()
        items.append(item)
        save(items, maxSize: maxSize)
        return load()
    }

    public func remove(at index: Int, maxSize: Int) -> [HistoryItem] {
        var items = load()
        guard items.indices.contains(index) else { return items }
        if !items[index].time.isEmpty, index + 1 < items.count, items[index + 1].time.isEmpty {
            items[index + 1].time = items[index].time
        }
        items.remove(at: index)
        save(items, maxSize: maxSize)
        return items
    }

    public func clear() {
        defaults.removeObject(forKey: key)
    }

    public func trim(maxSize: Int) -> [HistoryItem] {
        var items = load()
        if maxSize >= 0 {
            while items.count > maxSize {
                items.removeFirst()
            }
            save(items, maxSize: maxSize)
        }
        return items
    }

    private func decode(_ data: Data) -> [HistoryItem] {
        do {
            return try JSONDecoder().decode([HistoryItem].self, from: data)
        } catch {
            return []
        }
    }
}

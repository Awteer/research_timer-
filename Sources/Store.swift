import Foundation
import SwiftUI

struct Session: Codable, Identifiable, Equatable {
    var id = UUID()
    var start: Date
    var end: Date
    var tag: String
    var duration: TimeInterval { end.timeIntervalSince(start) }
}

struct Running: Codable, Equatable {
    var start: Date
    var tag: String
}

struct SaveData: Codable {
    var sessions: [Session] = []
    var running: Running? = nil
    var tags: [String] = ["卒論執筆", "実験", "解析", "理論", "勉強"]
    var current: String = "卒論執筆"
    var dayStartHour: Int = 4
    var displayName: String = ""
}

let palette: [Color] = [
    Color(red: 0.24, green: 0.48, blue: 1.0),
    Color(red: 0.13, green: 0.83, blue: 0.93),
    Color(red: 0.65, green: 0.55, blue: 0.98),
    Color(red: 0.37, green: 0.92, blue: 0.83),
    Color(red: 0.96, green: 0.45, blue: 0.71),
    Color(red: 0.98, green: 0.80, blue: 0.08),
    Color(red: 0.58, green: 0.64, blue: 0.72),
    Color(red: 0.38, green: 0.65, blue: 0.98),
]
let accent = Color(red: 0.18, green: 0.42, blue: 1.0)
let accentLight = Color(red: 0.43, green: 0.63, blue: 1.0)
let bgBlack = Color(red: 0.04, green: 0.043, blue: 0.06)
let cardBG = Color(red: 0.07, green: 0.08, blue: 0.11)
let subText = Color(red: 0.54, green: 0.58, blue: 0.65)

final class Store: ObservableObject {
    @Published var data = SaveData() { didSet { save() } }
    @Published var now = Date()
    private var timer: Timer?
    private let url: URL

    init() {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("ResearchTimer", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        url = dir.appendingPathComponent("data.json")
        if let d = try? Data(contentsOf: url) {
            let dec = JSONDecoder(); dec.dateDecodingStrategy = .iso8601
            if let v = try? dec.decode(SaveData.self, from: d) { data = v }
        }
        let t = Timer(timeInterval: 1, repeats: true) { [weak self] _ in self?.now = Date() }
        RunLoop.main.add(t, forMode: .common)
        timer = t
    }

    var dataFileURL: URL { url }

    private func save() {
        let enc = JSONEncoder(); enc.dateEncodingStrategy = .iso8601; enc.outputFormatting = [.prettyPrinted, .sortedKeys]
        if let d = try? enc.encode(data) {
            // 書き込み途中で落ちても壊れないよう一時ファイル経由
            try? d.write(to: url, options: .atomic)
        }
    }

    // MARK: 日付
    let cal = Calendar.current
    func dayStart(of date: Date) -> Date {
        let shifted = date.addingTimeInterval(-Double(data.dayStartHour) * 3600)
        let d0 = cal.startOfDay(for: shifted)
        return cal.date(byAdding: .hour, value: data.dayStartHour, to: d0)!
    }
    func nextDayStart(_ ds: Date) -> Date { cal.date(byAdding: .day, value: 1, to: ds)! }
    func addDays(_ ds: Date, _ n: Int) -> Date { cal.date(byAdding: .day, value: n, to: ds)! }

    // MARK: 計測
    func toggle() {
        if let r = data.running {
            let end = Date()
            var d = data
            d.running = nil
            if end.timeIntervalSince(r.start) >= 10 { d.sessions.append(contentsOf: split(r.start, end, r.tag)) }
            data = d
        } else {
            data.running = Running(start: Date(), tag: data.current)
        }
        now = Date()
    }

    func select(tag: String) {
        var d = data
        d.current = tag
        if let r = d.running, r.tag != tag {
            let t = Date()
            if t.timeIntervalSince(r.start) >= 10 { d.sessions.append(contentsOf: split(r.start, t, r.tag)) }
            d.running = Running(start: t, tag: tag)
        }
        data = d
    }

    /// 一日の区切りをまたぐ記録を分ける
    func split(_ a: Date, _ b: Date, _ tag: String) -> [Session] {
        var out: [Session] = []
        var s = a
        while s < b {
            let e = min(b, nextDayStart(dayStart(of: s)))
            out.append(Session(start: s, end: e, tag: tag))
            s = e
        }
        return out
    }

    func addManual(start: Date, end: Date, tag: String) {
        var e = end
        if e <= start { e = cal.date(byAdding: .day, value: 1, to: e)! }
        guard e.timeIntervalSince(start) <= 24 * 3600 else { return }
        data.sessions.append(contentsOf: split(start, e, tag))
    }

    func delete(_ s: Session) { data.sessions.removeAll { $0.id == s.id } }
    func restore(_ s: Session) { data.sessions.append(s) }

    // MARK: 集計
    var runningElapsed: TimeInterval {
        guard let r = data.running else { return 0 }
        return max(0, now.timeIntervalSince(r.start))
    }

    /// その日（区切り時刻から24時間）の記録．計測中の分も含む
    func segments(day ds: Date) -> [Session] {
        let de = nextDayStart(ds)
        var v = data.sessions.filter { $0.start >= ds && $0.start < de }
        if let r = data.running {
            let a = max(r.start, ds), b = min(now, de)
            if b > a { v.append(Session(id: UUID(uuidString: "00000000-0000-0000-0000-000000000000")!, start: a, end: b, tag: r.tag)) }
        }
        return v.sorted { $0.start < $1.start }
    }

    func total(day ds: Date) -> TimeInterval { segments(day: ds).reduce(0) { $0 + $1.duration } }

    func totalAll(upTo ds: Date? = nil) -> TimeInterval {
        let limit = ds.map { nextDayStart($0) } ?? .distantFuture
        var s = data.sessions.filter { $0.start < limit }.reduce(0) { $0 + $1.duration }
        if let r = data.running, r.start < limit { s += max(0, min(now, limit).timeIntervalSince(r.start)) }
        return s
    }

    func streak(at ds: Date, allowEmptyToday: Bool) -> Int {
        var d = ds, n = 0
        if total(day: d) <= 0 {
            if !allowEmptyToday { return 0 }
            d = addDays(d, -1)
        }
        while total(day: d) > 0 { n += 1; d = addDays(d, -1) }
        return n
    }

    func byTag(day ds: Date) -> [(String, TimeInterval)] {
        var m: [String: TimeInterval] = [:]
        for s in segments(day: ds) { m[s.tag, default: 0] += s.duration }
        return m.sorted { $0.value > $1.value }
    }

    func color(_ tag: String) -> Color {
        let i = data.tags.firstIndex(of: tag) ?? data.tags.count
        return palette[i % palette.count]
    }

    var today: Date { dayStart(of: now) }

    var menuTitle: String {
        let m = Int(totalAll() / 60)
        return (data.running != nil ? "● " : "") + "\(m / 60)h \(String(format: "%02d", m % 60))m"
    }
}

// MARK: 書式
func hm(_ t: TimeInterval) -> String {
    let m = Int((t / 60).rounded()), h = m / 60
    if h == 0 { return "\(m)分" }
    return m % 60 == 0 ? "\(h)時間" : "\(h)時間\(m % 60)分"
}
func clock(_ t: TimeInterval) -> String {
    let s = Int(t)
    return String(format: "%02d:%02d:%02d", s / 3600, (s / 60) % 60, s % 60)
}
func hhmm(_ d: Date) -> String {
    let f = DateFormatter(); f.locale = Locale(identifier: "ja_JP"); f.dateFormat = "HH:mm"
    return f.string(from: d)
}
func weekdayJP(_ d: Date) -> String {
    ["日", "月", "火", "水", "木", "金", "土"][Calendar.current.component(.weekday, from: d) - 1]
}

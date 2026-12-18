import SwiftUI
import AppKit

enum Page: String, CaseIterable { case timer = "タイマー", log = "記録", image = "画像", settings = "設定" }

struct ContentView: View {
    @EnvironmentObject var store: Store
    @State private var page: Page = .timer

    var body: some View {
        VStack(spacing: 0) {
            Picker("", selection: $page) {
                ForEach(Page.allCases, id: \.self) { Text($0.rawValue).tag($0) }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .padding(.horizontal, 14)
            .padding(.top, 30)
            .padding(.bottom, 10)

            ScrollView {
                Group {
                    switch page {
                    case .timer: TimerPage()
                    case .log: LogPage()
                    case .image: ImagePage()
                    case .settings: SettingsPage()
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 20)
            }
        }
        .background(bgBlack)
        .tint(accent)
    }
}

// MARK: タイマー
struct TimerPage: View {
    @EnvironmentObject var store: Store
    var body: some View {
        let running = store.data.running != nil
        VStack(alignment: .leading, spacing: 14) {
            TagChips()
            Text(clock(store.runningElapsed))
                .font(.system(size: 58, weight: .heavy, design: .rounded))
                .monospacedDigit()
                .foregroundColor(running ? accentLight : .white)
                .minimumScaleFactor(0.5)
                .lineLimit(1)
            Button(action: { store.toggle() }) {
                Text(running ? "停止" : "開始")
                    .font(.system(size: 18, weight: .bold))
                    .frame(maxWidth: .infinity, minHeight: 46)
                    .foregroundColor(running ? accentLight : .white)
                    .background(RoundedRectangle(cornerRadius: 12).fill(running ? Color.clear : accent))
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(accent, lineWidth: 2))
            }
            .buttonStyle(.plain)
            .keyboardShortcut(.space, modifiers: [])
            if let r = store.data.running {
                Text("\(hhmm(r.start)) から「\(r.tag)」").font(.caption).foregroundColor(subText)
            }
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                Stat(label: "今日", value: hm(store.total(day: store.today)))
                Stat(label: "直近7日", value: hm((0..<7).reduce(0) { $0 + store.total(day: store.addDays(store.today, -$1)) }))
                Stat(label: "累積", value: hm(store.totalAll()), strong: true)
                Stat(label: "連続日数", value: "\(store.streak(at: store.today, allowEmptyToday: true))日")
            }
            WeekBars(end: store.today)
        }
        .padding(.top, 4)
    }
}

struct TagChips: View {
    @EnvironmentObject var store: Store
    var body: some View {
        let sel = store.data.running?.tag ?? store.data.current
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 72), spacing: 6)], alignment: .leading, spacing: 6) {
            ForEach(store.data.tags, id: \.self) { t in
                Button(action: { store.select(tag: t) }) {
                    Text(t).font(.system(size: 13, weight: t == sel ? .bold : .regular))
                        .lineLimit(1).minimumScaleFactor(0.7)
                        .frame(maxWidth: .infinity, minHeight: 30)
                        .foregroundColor(.white)
                        .background(Capsule().fill(t == sel ? accent : Color.clear))
                        .overlay(Capsule().stroke(t == sel ? accent : Color.white.opacity(0.18)))
                }
                .buttonStyle(.plain)
            }
        }
    }
}

struct Stat: View {
    var label: String; var value: String; var strong = false
    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label).font(.caption).foregroundColor(subText)
            Text(value).font(.system(size: 18, weight: .heavy, design: .rounded))
                .foregroundColor(strong ? accentLight : .white).lineLimit(1).minimumScaleFactor(0.6)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(RoundedRectangle(cornerRadius: 10).fill(cardBG))
    }
}

struct WeekBars: View {
    @EnvironmentObject var store: Store
    var end: Date
    var body: some View {
        let days = (0..<7).map { store.addDays(end, $0 - 6) }
        let vals = days.map { store.total(day: $0) }
        let mx = max(3600, vals.max() ?? 0)
        VStack(alignment: .leading, spacing: 6) {
            Text("直近7日").font(.caption).foregroundColor(subText)
            HStack(alignment: .bottom, spacing: 6) {
                ForEach(0..<7, id: \.self) { i in
                    VStack(spacing: 4) {
                        Spacer(minLength: 0)
                        RoundedRectangle(cornerRadius: 4)
                            .fill(i == 6 ? accent : Color(red: 0.16, green: 0.2, blue: 0.31))
                            .frame(height: max(3, CGFloat(vals[i] / mx) * 80))
                        Text(weekdayJP(days[i])).font(.caption2).foregroundColor(i == 6 ? .white : subText)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .frame(height: 104)
        }
        .padding(10)
        .background(RoundedRectangle(cornerRadius: 10).fill(cardBG))
    }
}

// MARK: 記録
struct LogPage: View {
    @EnvironmentObject var store: Store
    @State private var day = Date()
    @State private var start = Date()
    @State private var end = Date()
    @State private var tag = ""
    @State private var lastDeleted: Session?

    var body: some View {
        let ds = store.dayStart(of: day)
        VStack(alignment: .leading, spacing: 12) {
            DatePicker("日付", selection: $day, displayedComponents: .date)
            DayStrip(day: ds)
            let segs = store.segments(day: ds)
            if segs.isEmpty { Text("まだ記録がありません．").foregroundColor(subText).font(.callout) }
            ForEach(segs) { s in
                HStack {
                    Circle().fill(store.color(s.tag)).frame(width: 8, height: 8)
                    Text(s.tag).lineLimit(1)
                    Spacer()
                    Text("\(hhmm(s.start))〜\(hhmm(s.end))").monospacedDigit().foregroundColor(subText).font(.callout)
                    Text(hm(s.duration)).monospacedDigit().font(.callout).frame(width: 74, alignment: .trailing)
                    if store.data.sessions.contains(where: { $0.id == s.id }) {
                        Button(action: { lastDeleted = s; store.delete(s) }) { Image(systemName: "trash") }
                            .buttonStyle(.borderless).help("この記録を消す")
                    } else {
                        Text("計測中").font(.caption).foregroundColor(accentLight)
                    }
                }
                .padding(.vertical, 4)
                Divider().opacity(0.3)
            }
            if let d = lastDeleted {
                Button("消した記録を元に戻す") { store.restore(d); lastDeleted = nil }.buttonStyle(.link)
            }
            VStack(alignment: .leading, spacing: 8) {
                Text("記録を足す（押し忘れたとき）").font(.caption).foregroundColor(subText)
                HStack {
                    DatePicker("開始", selection: $start, displayedComponents: .hourAndMinute)
                    DatePicker("終了", selection: $end, displayedComponents: .hourAndMinute)
                }
                Picker("分類", selection: $tag) {
                    ForEach(store.data.tags, id: \.self) { Text($0).tag($0) }
                }
                Button("足す") { add(ds) }.buttonStyle(.borderedProminent)
            }
            .padding(10)
            .background(RoundedRectangle(cornerRadius: 10).fill(cardBG))
        }
        .padding(.top, 4)
        .onAppear { if tag.isEmpty { tag = store.data.current } }
    }

    /// 選んだ日の「時刻」として組み立てる．区切りより前の時刻は翌日扱い
    private func add(_ ds: Date) {
        func at(_ t: Date) -> Date {
            let c = store.cal.dateComponents([.hour, .minute], from: t)
            var d = store.cal.date(bySettingHour: c.hour!, minute: c.minute!, second: 0, of: ds)!
            if c.hour! < store.data.dayStartHour { d = store.addDays(d, 1) }
            return d
        }
        store.addManual(start: at(start), end: at(end), tag: tag.isEmpty ? store.data.current : tag)
    }
}

struct DayStrip: View {
    @EnvironmentObject var store: Store
    var day: Date
    var body: some View {
        VStack(spacing: 3) {
            GeometryReader { g in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 6).fill(cardBG)
                    ForEach(store.segments(day: day)) { s in
                        Rectangle().fill(store.color(s.tag))
                            .frame(width: max(2, g.size.width * CGFloat(s.duration / 86400)))
                            .offset(x: g.size.width * CGFloat(s.start.timeIntervalSince(day) / 86400))
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: 6))
            }
            .frame(height: 22)
            HStack {
                ForEach([0, 6, 12, 18, 24], id: \.self) { h in
                    Text("\((store.data.dayStartHour + h) % 24)時").font(.caption2).foregroundColor(subText)
                    if h != 24 { Spacer() }
                }
            }
        }
    }
}

// MARK: 画像
struct ImagePage: View {
    @EnvironmentObject var store: Store
    @State private var day = Date()
    @State private var memo = ""
    @State private var message = ""

    var body: some View {
        let ds = store.dayStart(of: day)
        VStack(alignment: .leading, spacing: 12) {
            DatePicker("日付", selection: $day, displayedComponents: .date)
            TextField("画像に入れる名前（例：@your_id）", text: Binding(get: { store.data.displayName }, set: { store.data.displayName = $0 }))
            TextField("ひとこと（例：卒論 4章を書いた）", text: $memo)
            SummaryCard(store: store, day: ds, memo: memo)
                .frame(width: 1080, height: 1920)
                .scaleEffect(300.0 / 1080.0, anchor: .topLeading)
                .frame(width: 300, height: 1920 * 300 / 1080, alignment: .topLeading)
                .clipShape(RoundedRectangle(cornerRadius: 10))
            Button("画像を保存（1080×1920）") { save(ds) }.buttonStyle(.borderedProminent)
            if !message.isEmpty { Text(message).font(.caption).foregroundColor(subText) }
        }
        .padding(.top, 4)
    }

    @MainActor private func save(_ ds: Date) {
        let r = ImageRenderer(content: SummaryCard(store: store, day: ds, memo: memo).frame(width: 1080, height: 1920))
        r.scale = 1
        guard let img = r.nsImage, let tiff = img.tiffRepresentation,
              let rep = NSBitmapImageRep(data: tiff), let png = rep.representation(using: .png, properties: [:]) else {
            message = "画像を作れませんでした．"; return
        }
        let f = DateFormatter(); f.dateFormat = "yyyyMMdd"
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "research_\(f.string(from: ds)).png"
        panel.allowedContentTypes = [.png]
        panel.directoryURL = FileManager.default.urls(for: .desktopDirectory, in: .userDomainMask).first
        if panel.runModal() == .OK, let url = panel.url {
            do { try png.write(to: url); message = "保存しました：\(url.lastPathComponent)"; NSWorkspace.shared.activateFileViewerSelecting([url]) }
            catch { message = "保存できませんでした．" }
        }
    }
}

// MARK: 設定
struct SettingsPage: View {
    @EnvironmentObject var store: Store
    @State private var tagText = ""
    @State private var message = ""
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("分類（「，」かカンマで区切る）").font(.caption).foregroundColor(subText)
            TextField("", text: $tagText)
            Picker("一日の区切り", selection: Binding(get: { store.data.dayStartHour }, set: { store.data.dayStartHour = $0 })) {
                ForEach(0..<7, id: \.self) { Text("\($0)時").tag($0) }
            }
            Text("区切りの時刻より前の作業は前の日に数えます．").font(.caption).foregroundColor(subText)
            Button("分類を保存") {
                let t = tagText.split(whereSeparator: { ",，、".contains($0) }).map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
                var seen = Set<String>(); let u = t.filter { seen.insert($0).inserted }
                if !u.isEmpty {
                    store.data.tags = u
                    if !u.contains(store.data.current) { store.data.current = u[0] }
                    message = "保存しました．"
                }
            }
            if !message.isEmpty { Text(message).font(.caption).foregroundColor(subText) }
            Divider().opacity(0.3)
            Text("記録はこの Mac の中だけに保存します（ネット不要）．").font(.caption).foregroundColor(subText)
            Button("記録ファイルの場所を開く") { NSWorkspace.shared.activateFileViewerSelecting([store.dataFileURL]) }.buttonStyle(.link)
        }
        .padding(.top, 4)
        .onAppear { tagText = store.data.tags.joined(separator: "，") }
    }
}

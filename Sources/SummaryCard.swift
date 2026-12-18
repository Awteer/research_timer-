import SwiftUI

/// SNS 向けの縦長（1080×1920）まとめ画像
struct SummaryCard: View {
    @ObservedObject var store: Store
    var day: Date
    var memo: String

    var body: some View {
        let tot = store.total(day: day)
        let mins = Int((tot / 60).rounded())
        let cal = store.cal
        var tags = store.byTag(day: day)
        if tags.count > 4 {
            let rest = tags[3...].reduce(0) { $0 + $1.1 }
            tags = Array(tags[0..<3]) + [("その他", rest)]
        }
        let mx = tags.map { $0.1 }.max() ?? 1
        let days = (0..<7).map { store.addDays(day, $0 - 6) }
        let vals = days.map { store.total(day: $0) }
        let wm = max(3600, vals.max() ?? 0)
        let all = Int(store.totalAll(upTo: day) / 3600)
        let st = store.streak(at: day, allowEmptyToday: false)

        return ZStack(alignment: .topLeading) {
            bgBlack
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .firstTextBaseline) {
                    Text("\(String(cal.component(.year, from: day)))年\(cal.component(.month, from: day))月\(cal.component(.day, from: day))日（\(weekdayJP(day))）")
                        .font(.system(size: 44, weight: .bold))
                    Spacer()
                    Text(store.data.displayName).font(.system(size: 32, weight: .semibold, design: .rounded)).opacity(0.9)
                }
                Rectangle().fill(accent).frame(width: 120, height: 8).padding(.top, 26)
                Text("今日の研究時間").font(.system(size: 38, weight: .bold)).opacity(0.75).padding(.top, 40)
                HStack(alignment: .lastTextBaseline, spacing: 10) {
                    Text("\(mins / 60)").font(.system(size: 250, weight: .heavy, design: .rounded))
                    Text("時間").font(.system(size: 88, weight: .black))
                    Text(String(format: "%02d", mins % 60)).font(.system(size: 250, weight: .heavy, design: .rounded)).padding(.leading, 14)
                    Text("分").font(.system(size: 88, weight: .black))
                }
                .padding(.top, -10)

                // 24時間の帯
                GeometryReader { g in
                    ZStack(alignment: .leading) {
                        RoundedRectangle(cornerRadius: 14).fill(Color.white.opacity(0.08))
                        ForEach(store.segments(day: day)) { s in
                            Rectangle().fill(store.color(s.tag))
                                .frame(width: max(4, g.size.width * CGFloat(s.duration / 86400)))
                                .offset(x: g.size.width * CGFloat(s.start.timeIntervalSince(day) / 86400))
                        }
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                }
                .frame(height: 56)
                .padding(.top, 30)
                HStack {
                    ForEach([0, 6, 12, 18, 24], id: \.self) { h in
                        Text("\((store.data.dayStartHour + h) % 24)時").font(.system(size: 30, weight: .semibold, design: .rounded)).opacity(0.7)
                        if h != 24 { Spacer() }
                    }
                }
                .padding(.top, 12)

                Text("内訳").font(.system(size: 38, weight: .bold)).padding(.top, 60)
                if tags.isEmpty {
                    Text("記録なし").font(.system(size: 34)).opacity(0.6).padding(.top, 24)
                }
                ForEach(tags, id: \.0) { item in
                    let t = item.0, v = item.1
                    VStack(spacing: 14) {
                        HStack {
                            Text(t).font(.system(size: 36, weight: .bold))
                            Spacer()
                            Text(hm(v)).font(.system(size: 36, weight: .semibold, design: .rounded))
                        }
                        GeometryReader { g in
                            ZStack(alignment: .leading) {
                                Capsule().fill(Color.white.opacity(0.08))
                                Capsule().fill(t == "その他" ? Color.white.opacity(0.5) : store.color(t))
                                    .frame(width: max(22, g.size.width * CGFloat(v / mx)))
                            }
                        }
                        .frame(height: 22)
                    }
                    .padding(.top, 28)
                }

                Spacer(minLength: 40)

                Text("直近7日").font(.system(size: 38, weight: .bold))
                HStack(alignment: .bottom, spacing: 0) {
                    ForEach(0..<7, id: \.self) { i in
                        VStack(spacing: 14) {
                            RoundedRectangle(cornerRadius: 10)
                                .fill(i == 6 ? accent : Color.white.opacity(0.22))
                                .frame(width: 84, height: max(6, CGFloat(vals[i] / wm) * 180))
                            Text(weekdayJP(days[i])).font(.system(size: 30, weight: .bold)).opacity(0.8)
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
                .frame(height: 240, alignment: .bottom)
                .padding(.top, 20)

                if !memo.isEmpty {
                    Text("「\(memo)」").font(.system(size: 34, weight: .bold)).lineLimit(1).opacity(0.9).padding(.top, 34)
                }
                Spacer(minLength: 30)
            }
            .padding(.horizontal, 80)
            .padding(.top, 100)
            .padding(.bottom, 240)
            .frame(width: 1080, height: 1920, alignment: .topLeading)

            // 下の帯
            VStack { Spacer()
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("累積").font(.system(size: 32, weight: .bold))
                        HStack(alignment: .lastTextBaseline, spacing: 8) {
                            Text("\(all)").font(.system(size: 96, weight: .heavy, design: .rounded))
                            Text("時間").font(.system(size: 44, weight: .black))
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    VStack(alignment: .leading, spacing: 6) {
                        Text("連続").font(.system(size: 32, weight: .bold))
                        HStack(alignment: .lastTextBaseline, spacing: 8) {
                            Text("\(st)").font(.system(size: 96, weight: .heavy, design: .rounded))
                            Text("日").font(.system(size: 44, weight: .black))
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(.horizontal, 80)
                .padding(.top, 40)
                .frame(width: 1080, height: 240, alignment: .topLeading)
                .background(accent)
            }
        }
        .foregroundColor(.white)
        .frame(width: 1080, height: 1920)
        .environment(\.colorScheme, .dark)
    }
}

import SwiftUI
import AppKit

@main
struct ResearchTimerApp: App {
    @StateObject private var store = Store()

    var body: some Scene {
        Window("研究タイマー", id: "main") {
            ContentView()
                .environmentObject(store)
                .frame(minWidth: 340, idealWidth: 360, minHeight: 480, idealHeight: 580)
                .preferredColorScheme(.dark)
        }
        .defaultSize(width: 360, height: 580)
        .windowStyle(.hiddenTitleBar)

        MenuBarExtra {
            MenuContent().environmentObject(store)
        } label: {
            Text(store.menuTitle)
        }
        .menuBarExtraStyle(.menu)
    }
}

struct MenuContent: View {
    @EnvironmentObject var store: Store
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        Button(store.data.running != nil ? "停止" : "開始（\(store.data.current)）") { store.toggle() }
        Text("今日 \(hm(store.total(day: store.today)))")
        Text("累積 \(hm(store.totalAll()))")
        Divider()
        Menu("分類") {
            ForEach(store.data.tags, id: \.self) { t in
                Button((t == store.data.current ? "✓ " : "") + t) { store.select(tag: t) }
            }
        }
        Button("ウィンドウを開く") {
            openWindow(id: "main")
            NSApp.activate(ignoringOtherApps: true)
        }
        Divider()
        Button("終了") { NSApp.terminate(nil) }.keyboardShortcut("q")
    }
}

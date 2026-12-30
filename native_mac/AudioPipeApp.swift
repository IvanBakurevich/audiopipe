import AppKit
import SwiftUI

@main
struct AudioPipeApp: App {
    init() {
        NSApplication.shared.setActivationPolicy(.regular)
        NSApplication.shared.activate(ignoringOtherApps: true)
    }

    var body: some Scene {
        WindowGroup {
            MainContentView()
                .frame(minWidth: 900, maxWidth: .infinity, minHeight: 680, maxHeight: .infinity)
        }
        .defaultSize(width: 900, height: 700)
    }
}

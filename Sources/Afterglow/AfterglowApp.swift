import AppKit
import SwiftUI

@main
struct AfterglowApp: App {
    var body: some Scene {
        Window("Afterglow", id: "lighting-controls") {
            ScreenLight()
                .frame(minWidth: 690, minHeight: 460)
                .preferredColorScheme(.dark)
                .background(WindowSetup())
        }
        .windowStyle(.hiddenTitleBar)
        .defaultSize(width: 960, height: 585)
        .windowResizability(.contentMinSize)
    }
}

private struct WindowSetup: NSViewRepresentable {
    func makeNSView(context: Context) -> WindowView {
        WindowView()
    }

    func updateNSView(_ nsView: WindowView, context: Context) {}

    final class WindowView: NSView {
        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            window?.isRestorable = false
        }
    }
}

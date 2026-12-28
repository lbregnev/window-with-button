import Cocoa

class AppDelegate: NSObject, NSApplicationDelegate {
    var window: NSWindow!

    func applicationDidFinishLaunching(_ notification: Notification) {
        window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 360, height: 220),
            styleMask: [.titled, .closable, .miniaturizable],
            backing: .buffered,
            defer: false
        )
        window.title = "Привет от GigaChat"
        window.center()

        let label = NSTextField(labelWithString: "Окно с кнопкой — работает!")
        label.frame = NSRect(x: 20, y: 120, width: 320, height: 24)
        label.alignment = .center

        let button = NSButton(title: "Нажми меня", target: self, action: #selector(buttonClicked))
        button.frame = NSRect(x: 120, y: 60, width: 120, height: 32)
        button.bezelStyle = .rounded

        window.contentView?.addSubview(label)
        window.contentView?.addSubview(button)
        window.makeKeyAndOrderFront(nil)
    }

    @objc func buttonClicked(_ sender: Any) {
        let alert = NSAlert()
        alert.messageText = "Кнопка нажата"
        alert.informativeText = "Приложение для Mac работает."
        alert.runModal()
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        return true
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.regular)
app.run()

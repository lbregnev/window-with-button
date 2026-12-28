import Cocoa

class AppDelegate: NSObject, NSApplicationDelegate {
    var window: NSWindow!

    // Виджеты
    var scrollView: NSScrollView!
    var contentView: NSView!
    var plusButton: NSButton!

    // Данные
    var titles: [String] = []
    var nextIndex = 1
    let defaults = UserDefaults.standard
    let savedKey = "savedButtons"
    let nextKey = "nextButtonIndex"

    let rowHeight: CGFloat = 44
    let pad: CGFloat = 8
    let colWidth: CGFloat = 420

    class RowView: NSView {
        var actionButton: NSButton!
        var removeButton: NSButton!
    }

    var rows: [RowView] = []

    func makeRowView(index: Int, title: String) -> RowView {
        let row = RowView(frame: NSRect(x: 0, y: 0, width: colWidth, height: rowHeight))

        let action = NSButton(title: title, target: self, action: #selector(rowClicked(_:)))
        action.frame = NSRect(x: pad, y: 8, width: 280, height: 28)
        action.bezelStyle = .rounded
        action.tag = index
        row.actionButton = action

        let remove = NSButton(title: "Удалить", target: self, action: #selector(rowRemoved(_:)))
        remove.frame = NSRect(x: 296, y: 8, width: 116, height: 28)
        remove.bezelStyle = .rounded
        remove.tag = index
        row.removeButton = remove

        row.addSubview(action)
        row.addSubview(remove)
        return row
    }

    func rebuildRows() {
        for row in rows { row.removeFromSuperview() }
        rows.removeAll()
        for (i, title) in titles.enumerated() {
            let row = makeRowView(index: i, title: title)
            rows.append(row)
            contentView.addSubview(row)
        }
        let contentHeight = pad + max(1, CGFloat(titles.count)) * rowHeight
        contentView.frame.size.height = max(scrollView.contentSize.height, contentHeight)
        layoutRows()
        plusButton.title = "Добавить кнопку (\(titles.count))"
    }

    func layoutRows() {
        var y = contentView.frame.height - pad - rowHeight
        for row in rows {
            row.frame.origin.y = y
            y -= rowHeight
        }
    }

    func saveState() {
        defaults.set(titles, forKey: savedKey)
        defaults.set(nextIndex, forKey: nextKey)
    }

    func addRow() {
        titles.append("Кнопка \(nextIndex)")
        nextIndex += 1
        saveState()
        rebuildRows()
        let clip = scrollView.contentView
        clip.scroll(to: NSMakePoint(0, max(0, contentView.frame.height - scrollView.contentSize.height)))
    }

    func removeRow(at index: Int) {
        guard index >= 0 && index < titles.count else { return }
        titles.remove(at: index)
        if titles.isEmpty { nextIndex = 1 }
        saveState()
        rebuildRows()
    }

    @objc func rowClicked(_ sender: NSButton) {
        let alert = NSAlert()
        alert.messageText = "Нажата кнопка \(sender.tag + 1)"
        alert.informativeText = "Всего кнопок: \(titles.count)"
        alert.runModal()
    }

    @objc func rowRemoved(_ sender: NSButton) {
        removeRow(at: sender.tag)
    }

    @objc func addClicked(_ sender: Any) {
        addRow()
    }

    func loadState() {
        let hasKey = defaults.object(forKey: savedKey) != nil
        if hasKey {
            // Ключ есть: пусто — значит кнопок ноль (это легитимное состояние, не «первый запуск»).
            titles = defaults.array(forKey: savedKey) as? [String] ?? []
            if titles.isEmpty {
                // Кнопок нет — счётчик названия начинается с 1, старый номер из истории не тянется.
                nextIndex = 1
                saveState()
            } else {
                nextIndex = defaults.integer(forKey: nextKey)
                if nextIndex <= titles.count { nextIndex = titles.count + 1 }
            }
        } else {
            // Первый запуск приложения: дефолт — одна кнопка.
            titles = ["Кнопка 1"]
            nextIndex = 2
            saveState()
        }
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 440, height: 520),
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: false
        )
        window.title = "Кнопки (количество сохраняется)"
        window.center()

        let root = window.contentView!

        scrollView = NSScrollView(frame: NSRect(x: 0, y: 50, width: 440, height: 470))
        scrollView.hasVerticalScroller = true
        scrollView.autohidesScrollers = true
        scrollView.borderType = .lineBorder
        contentView = NSView(frame: NSRect(x: 0, y: 0, width: 440, height: 470))
        scrollView.documentView = contentView
        root.addSubview(scrollView)

        let plusRow = NSView(frame: NSRect(x: 0, y: 0, width: 440, height: 50))
        plusRow.wantsLayer = true
        plusRow.layer?.backgroundColor = NSColor.controlBackgroundColor.cgColor
        plusButton = NSButton(title: "Добавить кнопку (0)", target: self, action: #selector(addClicked(_:)))
        plusButton.frame = NSRect(x: 162, y: 11, width: 116, height: 28)
        plusButton.bezelStyle = .rounded
        plusRow.addSubview(plusButton)
        root.addSubview(plusRow)

        loadState()
        rebuildRows()

        window.makeKeyAndOrderFront(nil)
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

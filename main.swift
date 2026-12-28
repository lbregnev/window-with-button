import Cocoa

class AppDelegate: NSObject, NSApplicationDelegate {
    static var shared: AppDelegate!

    var window: NSWindow!
    var scrollView: NSScrollView!
    var contentView: NSView!
    var plusButton: NSButton!

    var titles: [String] = []
    var nextIndex = 1
    let defaults = UserDefaults.standard
    let savedKey = "savedButtons"
    let nextKey = "nextButtonIndex"

    let rowHeight: CGFloat = 44
    let pad: CGFloat = 8
    let colWidth: CGFloat = 420

    class RowView: NSView {
        var rowIndex = 0
        var actionButton: ActionButton!
        var highlightView: NSView!

        override func menu(for event: NSEvent) -> NSMenu? {
            return AppDelegate.shared?.contextMenu(forRow: rowIndex)
        }
    }

    class ActionButton: NSButton {
        var isHover = false { didSet { applyHover() } }

        override func menu(for event: NSEvent) -> NSMenu? {
            return (superview as? RowView)?.menu(for: event)
        }

        override func updateTrackingAreas() {
            super.updateTrackingAreas()
            for ta in trackingAreas { removeTrackingArea(ta) }
            addTrackingArea(NSTrackingArea(
                rect: bounds,
                options: [.mouseEnteredAndExited, .activeInActiveApp, .inVisibleRect],
                owner: self,
                userInfo: nil
            ))
        }

        override func mouseEntered(with event: NSEvent) { isHover = true }
        override func mouseExited(with event: NSEvent) { isHover = false }

        func applyHover() {
            guard let highlight = (superview as? RowView)?.highlightView else { return }
            highlight.layer?.backgroundColor = isHover
                ? NSColor.controlAccentColor.withAlphaComponent(0.18).cgColor
                : nil
        }
    }

    func contextMenu(forRow index: Int) -> NSMenu {
        let menu = NSMenu(title: "Строка")
        let rename = NSMenuItem(title: "Переименовать", action: #selector(renameRow(_:)), keyEquivalent: "")
        rename.target = self
        rename.tag = index
        let delete = NSMenuItem(title: "Удалить", action: #selector(deleteRow(_:)), keyEquivalent: "")
        delete.target = self
        delete.tag = index
        menu.addItem(rename)
        menu.addItem(delete)
        return menu
    }

    func makeRowView(index: Int, title: String) -> RowView {
        let row = RowView(frame: NSRect(x: 0, y: 0, width: colWidth, height: rowHeight))
        row.rowIndex = index
        row.wantsLayer = true

        let action = ActionButton(title: title, target: self, action: #selector(rowClicked(_:)))
        action.frame = NSRect(x: pad, y: 8, width: colWidth - 2 * pad, height: 28)

        // Подложка чуть меньше рамки кнопки (внутрь на 3px со всех сторон),
        // чтобы подсветка не выступала за её скруглённый контур ни по бокам, ни сверху/снизу.
        let highlight = NSView(frame: action.frame.insetBy(dx: 3, dy: 3))
        highlight.wantsLayer = true
        highlight.layer?.cornerRadius = 6
        highlight.layer?.masksToBounds = true
        row.highlightView = highlight
        row.addSubview(highlight)

        action.wantsLayer = true
        action.bezelStyle = .rounded
        action.tag = index
        row.actionButton = action
        row.addSubview(action)
        return row
    }

    var rows: [RowView] = []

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

    func renameRow(at index: Int) {
        guard index >= 0 && index < titles.count else { return }
        let field = NSTextField(frame: NSRect(x: 20, y: 52, width: 340, height: 26))
        field.stringValue = titles[index]
        field.placeholderString = "Название кнопки"
        let alert = NSAlert()
        alert.messageText = "Переименовать кнопку"
        alert.accessoryView = field
        alert.addButton(withTitle: "OK")
        alert.addButton(withTitle: "Отмена")
        field.becomeFirstResponder()
        let response = alert.runModal()
        let newTitle = field.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
        if response == .alertFirstButtonReturn && !newTitle.isEmpty {
            titles[index] = newTitle
            saveState()
            rebuildRows()
        }
    }

    @objc func rowClicked(_ sender: NSButton) {
        let alert = NSAlert()
        alert.messageText = "Нажата кнопка \(sender.tag + 1)"
        alert.informativeText = "Всего кнопок: \(titles.count)"
        alert.runModal()
    }

    @objc func renameRow(_ sender: NSMenuItem) {
        renameRow(at: sender.tag)
    }

    @objc func deleteRow(_ sender: NSMenuItem) {
        removeRow(at: sender.tag)
    }

    @objc func addClicked(_ sender: Any) {
        addRow()
    }

    func loadState() {
        let hasKey = defaults.object(forKey: savedKey) != nil
        if hasKey {
            titles = defaults.array(forKey: savedKey) as? [String] ?? []
            if titles.isEmpty {
                nextIndex = 1
                saveState()
            } else {
                nextIndex = defaults.integer(forKey: nextKey)
                if nextIndex <= titles.count { nextIndex = titles.count + 1 }
            }
        } else {
            titles = ["Кнопка 1"]
            nextIndex = 2
            saveState()
        }
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        AppDelegate.shared = self

        window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 440, height: 520),
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: false
        )
        window.title = "Кнопки (контекстное меню: переименовать, удалить)"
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

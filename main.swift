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
    var renameCommitted = false
    var renameCancelled = false

    let rowHeight: CGFloat = 44
    let pad: CGFloat = 8
    let colWidth: CGFloat = 420

    class RowView: NSView {
        var rowIndex = 0
        var actionButton: ActionButton!
        var editField: EditField!

        override func menu(for event: NSEvent) -> NSMenu? {
            return AppDelegate.shared?.contextMenu(forRow: rowIndex)
        }
    }

    // Поле переименования прямо на кнопке: Enter — сохранить (field.action), Escape — отменить (делегат поля).
    class EditField: NSTextField {
    }

    class ActionButton: NSButton {
        var isHover = false { didSet { applyHover() } }

        override func menu(for event: NSEvent) -> NSMenu? {
            return (superview as? RowView)?.menu(for: event)
        }

        // Двойной клик по кнопке — тоже переименование (как Enter на имени файла в Finder).
        override func mouseDown(with event: NSEvent) {
            if event.clickCount == 2 {
                print("[rename] double click")
                AppDelegate.shared?.beginInlineRename(for: self)
            } else {
                super.mouseDown(with: event)
            }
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
            isHighlighted = isHover
        }
    }

    func contextMenu(forRow index: Int) -> NSMenu {
        let menu = NSMenu(title: "Строка")
        let rename = NSMenuItem(title: "Переименовать", action: #selector(renameRow(_:)), keyEquivalent: "")
        rename.target = self
        rename.tag = index
        rename.image = NSImage(systemSymbolName: "pencil", accessibilityDescription: "Переименовать")
        let delete = NSMenuItem(title: "Удалить", action: #selector(deleteRow(_:)), keyEquivalent: "")
        delete.target = self
        delete.tag = index
        delete.image = NSImage(systemSymbolName: "trash", accessibilityDescription: "Удалить")
        menu.addItem(rename)
        menu.addItem(delete)
        return menu
    }

    func makeRowView(index: Int, title: String) -> RowView {
        let row = RowView(frame: NSRect(x: 0, y: 0, width: colWidth, height: rowHeight))
        row.rowIndex = index

        let action = ActionButton(title: title, target: self, action: #selector(rowClicked(_:)))
        action.frame = NSRect(x: pad, y: 8, width: colWidth - 2 * pad, height: 28)
        action.bezelStyle = .rounded
        action.font = NSFont.systemFont(ofSize: 13)
        action.wantsLayer = true
        action.tag = index
        row.actionButton = action
        row.addSubview(action)

        let field = EditField(frame: action.frame)
        field.isEditable = true
        field.isBordered = true
        field.isHidden = true
        field.tag = index
        field.target = self
        field.action = #selector(renameFieldEnter(_:))
        field.font = NSFont.systemFont(ofSize: 13)
        field.alignment = .center
        field.delegate = self
        NotificationCenter.default.addObserver(
            forName: NSControl.textDidEndEditingNotification,
            object: field,
            queue: .main
        ) { [weak self] note in self?.fieldDidEndEditing(note) }
        row.editField = field
        row.addSubview(field)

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
        renameCommitted = false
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

    // Переименование — ровно как в ОС при переименовании файла (Enter на имени в Finder):
    // кнопка остаётся, вокруг текста системное поле (рамка+подложка ОС, не квадрат кнопки),
    // имя выделено, курсор мигает; текст не сдвигается (поле отцентрировано в кнопке под текст).
    func beginInlineRename(at index: Int) {
        print("[rename] begin at", index, "rows:", rows.count)
        renameCommitted = false
        renameCancelled = false
        guard index >= 0 && index < rows.count else { return }
        let row = rows[index]
        guard let button = row.actionButton, let field = row.editField else { return }
        let title = titles[index]
        let font = button.font ?? NSFont.systemFont(ofSize: 13)
        let textW = (title as NSString).size(withAttributes: [.font: font]).width
        let padX: CGFloat = 10
        let fw = min(button.frame.width - 4, textW + padX * 2)
        let fh: CGFloat = 24
        let fx = button.frame.minX + (button.frame.width - fw) / 2
        let fy = button.frame.minY + (button.frame.height - fh) / 2

        button.isHidden = false
        field.font = font
        field.alignment = .center
        field.stringValue = title
        field.frame = NSRect(x: fx, y: fy, width: fw, height: fh)
        field.isBordered = true
        field.drawsBackground = true
        field.backgroundColor = NSColor.textBackgroundColor
        field.isHidden = false
        let became = window.makeFirstResponder(field)
        print("[rename] becameFirstResponder:", became)
        if !became { field.becomeFirstResponder() }
        field.selectText(nil) // имя выделено — как при Enter на файле
    }

    func beginInlineRename(for button: ActionButton) {
        guard let index = rows.firstIndex(where: { $0.actionButton === button }) else { return }
        beginInlineRename(at: index)
    }

    @objc func renameRow(_ sender: NSMenuItem) {
        print("[rename] from menu tag", sender.tag)
        beginInlineRename(at: sender.tag)
    }

    // Enter в поле: сохранить непустое имя и вернуть кнопку.
    @objc func renameFieldEnter(_ sender: NSTextField) {
        let index = sender.tag
        print("[rename] enter, tag:", index, "value:", sender.stringValue)
        renameCommitted = true
        if index >= 0 && index < titles.count {
            let newTitle = sender.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
            if !newTitle.isEmpty {
                titles[index] = newTitle
                saveState()
                print("[rename] saved:", newTitle)
            } else {
                print("[rename] empty — kept old name")
            }
        }
        rebuildRows()
    }

    // Выход из переименования: Escape (делегат поля) или клик по кнопке (rowClicked).
    func cancelRename() {
        let openField = rows.lazy.compactMap { $0.editField }.first { !$0.isHidden }
        print("[rename] cancel; open field:", openField != nil)
        if openField != nil { rebuildRows() }
    }

    // Командные клавиши поля (Escape и т.п.): поле редактируется field editor'ом, keyDown у поля не срабатывает.
    func control(_ control: NSControl, textView: NSTextView, doCommandBy commandSelector: Selector) -> Bool {
        if commandSelector == #selector(NSResponder.cancelOperation(_:)) {
            print("[rename] escape via delegate")
            cancelRename()
            return true
        }
        return false // Enter (insertNewline:) остаётся полю — сработает field.action (сохранение)
    }

    // Конец редактирования без Enter (клик вне поля, Tab, потеря фокуса) — как в Finder: сохранить непустое имя,
    // кроме случая Escape (renameCancelled). Если поле уже убрано из иерархии (Enter/намеренное закрытие) — ничего не делать.
    func fieldDidEndEditing(_ note: Notification) {
        guard let field = note.object as? EditField, field.superview != nil else { return }
        print("[rename] end editing; cancelled:", renameCancelled)
        if !renameCancelled, let row = field.superview as? RowView, let index = rows.firstIndex(where: { $0 === row }), index < titles.count {
            let newTitle = field.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
            if !newTitle.isEmpty { titles[index] = newTitle; saveState(); print("[rename] saved on resign:", newTitle) }
        }
        rebuildRows()
    }

    @objc func rowClicked(_ sender: NSButton) {
        // Клик по кнопке: закрыть открытое поле переименования (отмена без Enter), затем алерт.
        rebuildRows()
        let alert = NSAlert()
        alert.messageText = "Нажата кнопка \(sender.tag + 1)"
        alert.informativeText = "Всего кнопок: \(titles.count)"
        alert.runModal()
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
        window.title = "Кнопки (правый клик: переименовать/удалить, двойной клик — переименовать)"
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

extension AppDelegate: NSTextFieldDelegate {}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.regular)
app.run()

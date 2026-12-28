import Cocoa

class AppDelegate: NSObject, NSApplicationDelegate {
    var window: NSWindow!

    // Виджеты
    var scrollView: NSScrollView!
    var contentView: NSView!
    var plusRow: NSView!
    var plusButton: NSButton!

    // Данные
    var rows: [RowView] = []
    var nextIndex = 1

    let rowHeight: CGFloat = 44
    let pad: CGFloat = 8
    let colWidth: CGFloat = 420

    class RowView: NSView {
        var actionButton: NSButton!
        var removeButton: NSButton!
    }

    func makeRowView(index: Int) -> RowView {
        let row = RowView(frame: NSRect(x: 0, y: 0, width: colWidth, height: rowHeight))

        let action = NSButton(title: "Кнопка \(index)", target: self, action: #selector(rowClicked(_:)))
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

    func layoutRows() {
        let top = pad
        var y = contentView.frame.height - top - rowHeight
        for row in rows {
            row.frame.origin.y = y
            y -= rowHeight
        }
    }

    func addRow(index: Int) {
        let row = makeRowView(index: index)
        rows.append(row)
        contentView.addSubview(row)
        contentView.frame.size.height = max(scrollView.contentSize.height, pad + rowHeight + CGFloat(rows.count - 1) * rowHeight)
        layoutRows()
        let clip = scrollView.contentView
        clip.scroll(to: NSMakePoint(0, max(0, contentView.frame.height - scrollView.contentSize.height)))
    }

    func removeRow(index: Int) {
        guard let i = rows.firstIndex(where: { $0.actionButton.tag == index }) else { return }
        let row = rows.remove(at: i)
        row.removeFromSuperview()
        contentView.frame.size.height = max(scrollView.contentSize.height, pad + max(1, CGFloat(rows.count)) * rowHeight)
        layoutRows()
    }

    @objc func rowClicked(_ sender: NSButton) {
        let alert = NSAlert()
        alert.messageText = "Нажата кнопка \(sender.tag)"
        alert.informativeText = "Всего кнопок: \(rows.count)"
        alert.runModal()
    }

    @objc func rowRemoved(_ sender: NSButton) {
        removeRow(index: sender.tag)
    }

    @objc func addClicked(_ sender: Any) {
        addRow(index: nextIndex)
        nextIndex += 1
        plusButton.title = "Добавить кнопку (\(rows.count))"
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 440, height: 520),
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: false
        )
        window.title = "Кнопки (добавляй и удаляй)"
        window.center()

        let root = window.contentView!

        // Прокручиваемый список строк
        scrollView = NSScrollView(frame: NSRect(x: 0, y: 50, width: 440, height: 470))
        scrollView.hasVerticalScroller = true
        scrollView.autohidesScrollers = true
        scrollView.borderType = .lineBorder
        contentView = NSView(frame: NSRect(x: 0, y: 0, width: 440, height: 470))
        scrollView.documentView = contentView
        root.addSubview(scrollView)

        // Нижняя панель с кнопкой «Добавить»
        plusRow = NSView(frame: NSRect(x: 0, y: 0, width: 440, height: 50))
        plusRow.wantsLayer = true
        plusRow.layer?.backgroundColor = NSColor.controlBackgroundColor.cgColor
        plusButton = NSButton(title: "Добавить кнопку (0)", target: self, action: #selector(addClicked(_:)))
        plusButton.frame = NSRect(x: 162, y: 11, width: 116, height: 28)
        plusButton.bezelStyle = .rounded
        plusRow.addSubview(plusButton)
        root.addSubview(plusRow)

        // Первая кнопка — чтобы не было пустого окна
        addRow(index: nextIndex)
        nextIndex += 1
        plusButton.title = "Добавить кнопку (\(rows.count))"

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

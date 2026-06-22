import AppKit

final class SwitcherPanel: NSPanel, NSTableViewDataSource, NSTableViewDelegate, NSWindowDelegate {
    private let onConfirm: (GhosttyWindow) -> Void
    private let onDismiss: () -> Void

    private var windows: [GhosttyWindow] = []

    private let titleLabel = NSTextField(labelWithString: "Ghostty Windows")
    private let subtitleLabel = NSTextField(labelWithString: "Enter to focus, Esc to dismiss")
    private let scrollView = NSScrollView()
    private let tableView = NSTableView()
    private let backdropView = NSVisualEffectView()

    init(onConfirm: @escaping (GhosttyWindow) -> Void, onDismiss: @escaping () -> Void) {
        self.onConfirm = onConfirm
        self.onDismiss = onDismiss

        super.init(
            contentRect: NSRect(x: 0, y: 0, width: 720, height: 360),
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )

        isFloatingPanel = true
        level = .statusBar
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        isMovable = false
        isOpaque = false
        backgroundColor = .clear
        hasShadow = true
        hidesOnDeactivate = true
        delegate = self

        configureBackdrop()
        configureTable()
        configureLayout()
    }

    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }

    func show(windows: [GhosttyWindow]) {
        self.windows = windows
        tableView.reloadData()
        centerOnMainScreen()
        makeKeyAndOrderFront(nil)
        makeFirstResponder(tableView)

        if !windows.isEmpty {
            tableView.selectRowIndexes(IndexSet(integer: 0), byExtendingSelection: false)
            tableView.scrollRowToVisible(0)
        }
    }

    func dismiss() {
        orderOut(nil)
        windows = []
    }

    func numberOfRows(in tableView: NSTableView) -> Int {
        windows.count
    }

    func tableView(_ tableView: NSTableView, viewFor tableColumn: NSTableColumn?, row: Int) -> NSView? {
        let identifier = NSUserInterfaceItemIdentifier("WindowCell")
        let cell = tableView.makeView(withIdentifier: identifier, owner: self) as? WindowCellView ?? WindowCellView(frame: .zero)
        cell.identifier = identifier
        cell.configure(title: windows[row].title, isSelected: row == tableView.selectedRow)
        return cell
    }

    func tableViewSelectionDidChange(_ notification: Notification) {
        refreshSelectionAppearance()
    }

    func tableView(_ tableView: NSTableView, heightOfRow row: Int) -> CGFloat {
        42
    }

    func tableView(_ tableView: NSTableView, shouldSelectRow row: Int) -> Bool {
        true
    }

    override func keyDown(with event: NSEvent) {
        switch event.keyCode {
        case 53:
            onDismiss()
        case 36:
            confirmSelection()
        case 49:
            confirmSelection()
        case 125:
            moveSelection(delta: 1)
        case 126:
            moveSelection(delta: -1)
        case 40:
            moveSelection(delta: 1)
        case 37:
            moveSelection(delta: -1)
        default:
            super.keyDown(with: event)
        }
    }

    func windowDidResignKey(_ notification: Notification) {
        onDismiss()
    }

    @objc private func rowDoubleClicked() {
        confirmSelection()
    }

    private func configureBackdrop() {
        backdropView.material = .hudWindow
        backdropView.blendingMode = .behindWindow
        backdropView.state = .active
        backdropView.wantsLayer = true
        backdropView.layer?.cornerRadius = 18
        backdropView.layer?.masksToBounds = true
        contentView = backdropView
    }

    private func configureTable() {
        let column = NSTableColumn(identifier: NSUserInterfaceItemIdentifier("Title"))
        column.isEditable = false
        column.width = 680

        tableView.headerView = nil
        tableView.addTableColumn(column)
        tableView.backgroundColor = .clear
        tableView.selectionHighlightStyle = .none
        tableView.focusRingType = .none
        tableView.intercellSpacing = NSSize(width: 0, height: 6)
        tableView.rowSizeStyle = .default
        tableView.dataSource = self
        tableView.delegate = self
        tableView.target = self
        tableView.doubleAction = #selector(rowDoubleClicked)

        scrollView.drawsBackground = false
        scrollView.borderType = .noBorder
        scrollView.hasVerticalScroller = true
        scrollView.documentView = tableView
    }

    private func configureLayout() {
        guard let contentView else { return }

        titleLabel.font = .systemFont(ofSize: 22, weight: .semibold)
        titleLabel.textColor = .white

        subtitleLabel.font = .systemFont(ofSize: 12, weight: .regular)
        subtitleLabel.textColor = NSColor.white.withAlphaComponent(0.7)

        [titleLabel, subtitleLabel, scrollView].forEach {
            $0.translatesAutoresizingMaskIntoConstraints = false
            contentView.addSubview($0)
        }

        NSLayoutConstraint.activate([
            titleLabel.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 20),
            titleLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 24),
            titleLabel.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -24),

            subtitleLabel.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 4),
            subtitleLabel.leadingAnchor.constraint(equalTo: titleLabel.leadingAnchor),
            subtitleLabel.trailingAnchor.constraint(equalTo: titleLabel.trailingAnchor),

            scrollView.topAnchor.constraint(equalTo: subtitleLabel.bottomAnchor, constant: 16),
            scrollView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 18),
            scrollView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -18),
            scrollView.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -18)
        ])
    }

    private func confirmSelection() {
        let row = tableView.selectedRow
        guard row >= 0, row < windows.count else { return }
        onConfirm(windows[row])
    }

    private func moveSelection(delta: Int) {
        guard !windows.isEmpty else { return }
        let current = max(tableView.selectedRow, 0)
        let next = min(max(current + delta, 0), windows.count - 1)
        tableView.selectRowIndexes(IndexSet(integer: next), byExtendingSelection: false)
        tableView.scrollRowToVisible(next)
        refreshSelectionAppearance()
    }

    private func refreshSelectionAppearance() {
        for row in 0..<windows.count {
            guard let cell = tableView.view(atColumn: 0, row: row, makeIfNecessary: false) as? WindowCellView else {
                continue
            }
            cell.configure(title: windows[row].title, isSelected: row == tableView.selectedRow)
        }
    }

    private func centerOnMainScreen() {
        let screen = NSScreen.main ?? NSScreen.screens.first
        guard let screen else { return }
        let frame = screen.visibleFrame
        let width: CGFloat = 720
        let height: CGFloat = min(max(CGFloat(windows.count) * 48 + 92, 180), 440)
        setFrame(
            NSRect(
                x: frame.midX - width / 2,
                y: frame.midY - height / 2,
                width: width,
                height: height
            ),
            display: true
        )
    }
}

private final class WindowCellView: NSTableCellView {
    private let background = NSView()
    private let titleField = NSTextField(labelWithString: "")

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        setup()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setup()
    }

    func configure(title: String, isSelected: Bool) {
        titleField.stringValue = title
        background.layer?.backgroundColor = isSelected
            ? NSColor.white.withAlphaComponent(0.18).cgColor
            : NSColor.white.withAlphaComponent(0.06).cgColor
        titleField.textColor = .white
    }

    private func setup() {
        wantsLayer = true

        background.translatesAutoresizingMaskIntoConstraints = false
        background.wantsLayer = true
        background.layer?.cornerRadius = 10

        titleField.translatesAutoresizingMaskIntoConstraints = false
        titleField.font = .monospacedSystemFont(ofSize: 14, weight: .medium)
        titleField.lineBreakMode = .byTruncatingTail
        titleField.maximumNumberOfLines = 1

        addSubview(background)
        addSubview(titleField)

        NSLayoutConstraint.activate([
            background.leadingAnchor.constraint(equalTo: leadingAnchor),
            background.trailingAnchor.constraint(equalTo: trailingAnchor),
            background.topAnchor.constraint(equalTo: topAnchor),
            background.bottomAnchor.constraint(equalTo: bottomAnchor),

            titleField.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 14),
            titleField.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -14),
            titleField.centerYAnchor.constraint(equalTo: centerYAnchor)
        ])
    }
}

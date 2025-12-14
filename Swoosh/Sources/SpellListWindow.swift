import Cocoa

// Table cell view for spell list
class SpellTableCellView: NSTableCellView {
    var nameLabel: NSTextField!
    var commandPreviewLabel: NSTextField!
    var dateLabel: NSTextField!
    
    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        setupViews()
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupViews()
    }
    
    func setupViews() {
        // Name label
        nameLabel = NSTextField(labelWithString: "")
        nameLabel.font = NSFont.systemFont(ofSize: 14, weight: .semibold)
        nameLabel.textColor = .white
        nameLabel.lineBreakMode = .byTruncatingTail
        addSubview(nameLabel)
        
        // Command preview label
        commandPreviewLabel = NSTextField(labelWithString: "")
        commandPreviewLabel.font = NSFont.systemFont(ofSize: 12)
        commandPreviewLabel.textColor = NSColor(white: 0.6, alpha: 1.0)
        commandPreviewLabel.lineBreakMode = .byTruncatingTail
        addSubview(commandPreviewLabel)
        
        // Date label
        dateLabel = NSTextField(labelWithString: "")
        dateLabel.font = NSFont.systemFont(ofSize: 10)
        dateLabel.textColor = NSColor(white: 0.4, alpha: 1.0)
        addSubview(dateLabel)
    }
    
    override func layout() {
        super.layout()
        let padding: CGFloat = 12
        nameLabel.frame = NSRect(x: padding, y: bounds.height - 24, width: bounds.width - padding * 2, height: 18)
        commandPreviewLabel.frame = NSRect(x: padding, y: bounds.height - 42, width: bounds.width - padding * 2, height: 16)
        dateLabel.frame = NSRect(x: padding, y: 8, width: bounds.width - padding * 2, height: 14)
    }
    
    func configure(with spell: Spell) {
        nameLabel.stringValue = spell.name.isEmpty ? "Untitled Spell" : spell.name
        commandPreviewLabel.stringValue = spell.command.isEmpty ? "(no command)" : spell.command.replacingOccurrences(of: "\n", with: " ")
        
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        dateLabel.stringValue = formatter.string(from: spell.updatedAt)
    }
}

// Main window for viewing spell list
class SpellListWindow: NSWindow {
    var tableView: NSTableView!
    var scrollView: NSScrollView!
    var detailView: NSView!
    var gesturePreviewView: GesturePreviewView!
    var commandTextView: NSTextView!
    var commandScrollView: NSScrollView!
    var nameField: NSTextField!
    var emptyStateLabel: NSTextField!
    var deleteButton: NSButton!
    var saveButton: NSButton!
    var cancelButton: NSButton!
    var detailTitleLabel: NSTextField!
    
    var spells: [Spell] = []
    var selectedSpell: Spell?
    var onSpellSelected: ((Spell) -> Void)?
    
    // New spell creation
    var isCreatingNewSpell = false
    var newSpellGesturePoints: [NSPoint] = []
    var onNewSpellSaved: (() -> Void)?
    var onNewSpellCancelled: (() -> Void)?
    
    init() {
        let windowWidth: CGFloat = 900
        let windowHeight: CGFloat = 600
        
        let screenRect = NSScreen.main?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1920, height: 1080)
        let windowRect = NSRect(
            x: screenRect.midX - windowWidth / 2,
            y: screenRect.midY - windowHeight / 2,
            width: windowWidth,
            height: windowHeight
        )
        
        super.init(
            contentRect: windowRect,
            styleMask: [.titled, .closable, .resizable, .miniaturizable],
            backing: .buffered,
            defer: false
        )
        
        self.title = "🪄 Spell Book"
        self.isReleasedWhenClosed = false
        self.minSize = NSSize(width: 700, height: 450)
        self.level = .normal
        
        setupUI()
        loadSpells()
        
        // Listen for spell changes
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(spellsDidChange),
            name: SpellStorage.spellsDidChangeNotification,
            object: nil
        )
    }
    
    deinit {
        NotificationCenter.default.removeObserver(self)
    }
    
    @objc func spellsDidChange() {
        loadSpells()
    }
    
    func setupUI() {
        let contentView = NSView(frame: self.contentView!.bounds)
        contentView.wantsLayer = true
        contentView.layer?.backgroundColor = NSColor(white: 0.12, alpha: 1.0).cgColor
        
        let listWidth: CGFloat = 280
        
        // Left side - Spell List
        let listContainer = NSView(frame: NSRect(
            x: 0,
            y: 0,
            width: listWidth,
            height: contentView.bounds.height
        ))
        listContainer.wantsLayer = true
        listContainer.layer?.backgroundColor = NSColor(white: 0.08, alpha: 1.0).cgColor
        listContainer.autoresizingMask = [.height]
        
        // List header
        let listHeader = NSTextField(labelWithString: "Saved Spells")
        listHeader.font = NSFont.systemFont(ofSize: 13, weight: .semibold)
        listHeader.textColor = NSColor(white: 0.5, alpha: 1.0)
        listHeader.frame = NSRect(x: 16, y: listContainer.bounds.height - 36, width: listWidth - 32, height: 20)
        listHeader.autoresizingMask = [.minYMargin]
        listContainer.addSubview(listHeader)
        
        // Table view
        scrollView = NSScrollView(frame: NSRect(
            x: 0,
            y: 0,
            width: listWidth,
            height: listContainer.bounds.height - 50
        ))
        scrollView.autoresizingMask = [.height, .width]
        scrollView.hasVerticalScroller = true
        scrollView.hasHorizontalScroller = false
        scrollView.autohidesScrollers = true
        scrollView.borderType = .noBorder
        scrollView.backgroundColor = .clear
        scrollView.drawsBackground = false
        
        tableView = NSTableView()
        tableView.backgroundColor = .clear
        tableView.headerView = nil
        tableView.rowHeight = 70
        tableView.intercellSpacing = NSSize(width: 0, height: 1)
        tableView.selectionHighlightStyle = .regular
        tableView.delegate = self
        tableView.dataSource = self
        
        let column = NSTableColumn(identifier: NSUserInterfaceItemIdentifier("SpellColumn"))
        column.width = listWidth
        tableView.addTableColumn(column)
        
        scrollView.documentView = tableView
        listContainer.addSubview(scrollView)
        
        contentView.addSubview(listContainer)
        
        // Right side - Detail View
        detailView = NSView(frame: NSRect(
            x: listWidth,
            y: 0,
            width: contentView.bounds.width - listWidth,
            height: contentView.bounds.height
        ))
        detailView.wantsLayer = true
        detailView.autoresizingMask = [.width, .height]
        
        setupDetailView()
        
        contentView.addSubview(detailView)
        
        // Divider
        let divider = NSView(frame: NSRect(x: listWidth, y: 0, width: 1, height: contentView.bounds.height))
        divider.wantsLayer = true
        divider.layer?.backgroundColor = NSColor(white: 0.2, alpha: 1.0).cgColor
        divider.autoresizingMask = [.height]
        contentView.addSubview(divider)
        
        self.contentView = contentView
    }
    
    func setupDetailView() {
        let detailPadding: CGFloat = 20
        let detailWidth = detailView.bounds.width
        let detailHeight = detailView.bounds.height
        
        // Empty state
        emptyStateLabel = NSTextField(labelWithString: "Select a spell to view details\nor create a new one with ESC + drag")
        emptyStateLabel.font = NSFont.systemFont(ofSize: 14)
        emptyStateLabel.textColor = NSColor(white: 0.4, alpha: 1.0)
        emptyStateLabel.alignment = .center
        emptyStateLabel.frame = NSRect(
            x: detailPadding,
            y: detailHeight / 2 - 30,
            width: detailWidth - detailPadding * 2,
            height: 60
        )
        emptyStateLabel.autoresizingMask = [.width, .minYMargin, .maxYMargin]
        detailView.addSubview(emptyStateLabel)
        
        // Name field
        let nameLabel = NSTextField(labelWithString: "Spell Name")
        nameLabel.font = NSFont.systemFont(ofSize: 12, weight: .medium)
        nameLabel.textColor = NSColor(white: 0.5, alpha: 1.0)
        nameLabel.frame = NSRect(x: detailPadding, y: detailHeight - 40, width: 100, height: 16)
        nameLabel.autoresizingMask = [.minYMargin]
        nameLabel.isHidden = true
        nameLabel.tag = 100
        detailView.addSubview(nameLabel)
        
        nameField = NSTextField()
        nameField.frame = NSRect(x: detailPadding, y: detailHeight - 72, width: detailWidth - detailPadding * 2, height: 28)
        nameField.font = NSFont.systemFont(ofSize: 16, weight: .semibold)
        nameField.textColor = .white
        nameField.backgroundColor = NSColor(white: 0.15, alpha: 1.0)
        nameField.isBordered = false
        nameField.focusRingType = .none
        nameField.bezelStyle = .roundedBezel
        nameField.wantsLayer = true
        nameField.layer?.cornerRadius = 6
        nameField.autoresizingMask = [.width, .minYMargin]
        nameField.isHidden = true
        nameField.placeholderString = "Enter spell name..."
        detailView.addSubview(nameField)
        
        // Gesture preview
        let gestureLabel = NSTextField(labelWithString: "Gesture")
        gestureLabel.font = NSFont.systemFont(ofSize: 12, weight: .medium)
        gestureLabel.textColor = NSColor(white: 0.5, alpha: 1.0)
        gestureLabel.frame = NSRect(x: detailPadding, y: detailHeight - 100, width: 100, height: 16)
        gestureLabel.autoresizingMask = [.minYMargin]
        gestureLabel.isHidden = true
        gestureLabel.tag = 101
        detailView.addSubview(gestureLabel)
        
        gesturePreviewView = GesturePreviewView(frame: NSRect(
            x: detailPadding,
            y: detailHeight - 280,
            width: detailWidth - detailPadding * 2,
            height: 170
        ))
        gesturePreviewView.autoresizingMask = [.width, .minYMargin]
        gesturePreviewView.isHidden = true
        detailView.addSubview(gesturePreviewView)
        
        // Command text
        let commandLabel = NSTextField(labelWithString: "Command / Action")
        commandLabel.font = NSFont.systemFont(ofSize: 12, weight: .medium)
        commandLabel.textColor = NSColor(white: 0.5, alpha: 1.0)
        commandLabel.frame = NSRect(x: detailPadding, y: detailHeight - 305, width: 150, height: 16)
        commandLabel.autoresizingMask = [.minYMargin]
        commandLabel.isHidden = true
        commandLabel.tag = 102
        detailView.addSubview(commandLabel)
        
        commandScrollView = NSScrollView(frame: NSRect(
            x: detailPadding,
            y: 70,
            width: detailWidth - detailPadding * 2,
            height: detailHeight - 385
        ))
        commandScrollView.autoresizingMask = [.width, .height]
        commandScrollView.hasVerticalScroller = true
        commandScrollView.hasHorizontalScroller = false
        commandScrollView.autohidesScrollers = true
        commandScrollView.borderType = .noBorder
        commandScrollView.wantsLayer = true
        commandScrollView.layer?.cornerRadius = 8
        commandScrollView.layer?.backgroundColor = NSColor(white: 0.08, alpha: 1.0).cgColor
        commandScrollView.isHidden = true
        
        commandTextView = NSTextView(frame: NSRect(
            x: 0,
            y: 0,
            width: commandScrollView.contentSize.width,
            height: commandScrollView.contentSize.height
        ))
        commandTextView.minSize = NSSize(width: 0, height: commandScrollView.contentSize.height)
        commandTextView.maxSize = NSSize(width: CGFloat.greatestFiniteMagnitude, height: CGFloat.greatestFiniteMagnitude)
        commandTextView.isVerticallyResizable = true
        commandTextView.isHorizontallyResizable = false
        commandTextView.autoresizingMask = [.width]
        commandTextView.textContainer?.containerSize = NSSize(width: commandScrollView.contentSize.width, height: CGFloat.greatestFiniteMagnitude)
        commandTextView.textContainer?.widthTracksTextView = true
        commandTextView.textContainerInset = NSSize(width: 12, height: 12)
        commandTextView.backgroundColor = NSColor(white: 0.08, alpha: 1.0)
        commandTextView.textColor = .white
        commandTextView.insertionPointColor = NSColor(red: 1.0, green: 0.84, blue: 0.0, alpha: 1.0)
        commandTextView.font = NSFont.monospacedSystemFont(ofSize: 14, weight: .regular)
        commandTextView.isEditable = true
        commandTextView.isSelectable = true
        commandTextView.allowsUndo = true
        
        commandScrollView.documentView = commandTextView
        detailView.addSubview(commandScrollView)
        
        // Buttons
        deleteButton = NSButton(frame: NSRect(x: detailPadding, y: 20, width: 100, height: 32))
        deleteButton.title = "Delete"
        deleteButton.bezelStyle = .rounded
        deleteButton.target = self
        deleteButton.action = #selector(deleteSpell)
        deleteButton.isHidden = true
        deleteButton.autoresizingMask = [.maxXMargin]
        detailView.addSubview(deleteButton)
        
        // Cancel button (for new spell creation)
        cancelButton = NSButton(frame: NSRect(x: detailPadding, y: 20, width: 100, height: 32))
        cancelButton.title = "Cancel"
        cancelButton.bezelStyle = .rounded
        cancelButton.target = self
        cancelButton.action = #selector(cancelNewSpell)
        cancelButton.isHidden = true
        cancelButton.autoresizingMask = [.maxXMargin]
        detailView.addSubview(cancelButton)
        
        saveButton = NSButton(frame: NSRect(x: detailWidth - detailPadding - 100, y: 20, width: 100, height: 32))
        saveButton.title = "Save"
        saveButton.bezelStyle = .rounded
        saveButton.target = self
        saveButton.action = #selector(saveChanges)
        saveButton.isHidden = true
        saveButton.autoresizingMask = [.minXMargin]
        detailView.addSubview(saveButton)
        
        // Detail title label (for "New Spell" vs editing)
        detailTitleLabel = NSTextField(labelWithString: "")
        detailTitleLabel.font = NSFont.systemFont(ofSize: 18, weight: .bold)
        detailTitleLabel.textColor = NSColor(red: 1.0, green: 0.84, blue: 0.0, alpha: 1.0)
        detailTitleLabel.frame = NSRect(x: detailPadding, y: detailHeight - 30, width: detailWidth - detailPadding * 2, height: 24)
        detailTitleLabel.autoresizingMask = [.width, .minYMargin]
        detailTitleLabel.isHidden = true
        detailView.addSubview(detailTitleLabel)
    }
    
    func loadSpells() {
        spells = SpellStorage.shared.getAllSpells()
        tableView.reloadData()
        
        // If we had a selection, try to keep it
        if let selected = selectedSpell,
           let index = spells.firstIndex(where: { $0.id == selected.id }) {
            tableView.selectRowIndexes(IndexSet(integer: index), byExtendingSelection: false)
        } else if spells.isEmpty {
            showEmptyState()
        }
    }
    
    func showEmptyState() {
        isCreatingNewSpell = false
        newSpellGesturePoints = []
        selectedSpell = nil
        
        emptyStateLabel.isHidden = false
        detailTitleLabel.isHidden = true
        
        // Hide detail views
        nameField.isHidden = true
        gesturePreviewView.isHidden = true
        commandScrollView.isHidden = true
        deleteButton.isHidden = true
        cancelButton.isHidden = true
        saveButton.isHidden = true
        
        // Hide labels
        detailView.subviews.filter { $0.tag >= 100 && $0.tag <= 102 }.forEach { $0.isHidden = true }
    }
    
    func showSpellDetail(_ spell: Spell) {
        isCreatingNewSpell = false
        newSpellGesturePoints = []
        selectedSpell = spell
        emptyStateLabel.isHidden = true
        detailTitleLabel.isHidden = true
        
        // Show detail views
        nameField.isHidden = false
        nameField.stringValue = spell.name
        
        gesturePreviewView.isHidden = false
        gesturePreviewView.gesturePoints = spell.nsPoints
        
        commandScrollView.isHidden = false
        commandTextView.string = spell.command
        
        // Show delete button, hide cancel (for existing spells)
        deleteButton.isHidden = false
        cancelButton.isHidden = true
        saveButton.isHidden = false
        saveButton.title = "Save Changes"
        
        // Show labels
        detailView.subviews.filter { $0.tag >= 100 && $0.tag <= 102 }.forEach { $0.isHidden = false }
    }
    
    func showNewSpellCreation(gesturePoints: [NSPoint]) {
        isCreatingNewSpell = true
        newSpellGesturePoints = gesturePoints
        selectedSpell = nil
        
        // Deselect any selected spell in the list
        tableView.deselectAll(nil)
        
        emptyStateLabel.isHidden = true
        detailTitleLabel.isHidden = false
        detailTitleLabel.stringValue = "✨ New Spell"
        
        // Show detail views with empty values
        nameField.isHidden = false
        nameField.stringValue = ""
        nameField.placeholderString = "Enter spell name..."
        
        gesturePreviewView.isHidden = false
        gesturePreviewView.gesturePoints = gesturePoints
        
        commandScrollView.isHidden = false
        commandTextView.string = ""
        
        // Show cancel button, hide delete (for new spells)
        deleteButton.isHidden = true
        cancelButton.isHidden = false
        saveButton.isHidden = false
        saveButton.title = "Save Spell"
        
        // Show labels
        detailView.subviews.filter { $0.tag >= 100 && $0.tag <= 102 }.forEach { $0.isHidden = false }
        
        // Focus the name field
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { [weak self] in
            self?.makeFirstResponder(self?.nameField)
        }
    }
    
    @objc func cancelNewSpell() {
        isCreatingNewSpell = false
        newSpellGesturePoints = []
        onNewSpellCancelled?()
        
        // Return to normal state
        if spells.isEmpty {
            showEmptyState()
        } else {
            tableView.selectRowIndexes(IndexSet(integer: 0), byExtendingSelection: false)
        }
    }
    
    @objc func deleteSpell() {
        guard let spell = selectedSpell else { return }
        
        let alert = NSAlert()
        alert.messageText = "Delete Spell?"
        alert.informativeText = "Are you sure you want to delete \"\(spell.name.isEmpty ? "Untitled Spell" : spell.name)\"? This cannot be undone."
        alert.alertStyle = .warning
        alert.addButton(withTitle: "Delete")
        alert.addButton(withTitle: "Cancel")
        
        if alert.runModal() == .alertFirstButtonReturn {
            SpellStorage.shared.deleteSpell(id: spell.id)
            selectedSpell = nil
            loadSpells()
            
            if spells.isEmpty {
                showEmptyState()
            } else {
                tableView.selectRowIndexes(IndexSet(integer: 0), byExtendingSelection: false)
            }
        }
    }
    
    @objc func saveChanges() {
        if isCreatingNewSpell {
            // Create new spell
            let name = nameField.stringValue
            let command = commandTextView.string
            
            let spell = Spell(name: name, command: command, gesturePoints: newSpellGesturePoints)
            SpellStorage.shared.addSpell(spell)
            
            isCreatingNewSpell = false
            newSpellGesturePoints = []
            onNewSpellSaved?()
            
            // Reload and select the new spell
            loadSpells()
            if let index = spells.firstIndex(where: { $0.id == spell.id }) {
                tableView.selectRowIndexes(IndexSet(integer: index), byExtendingSelection: false)
            }
            
            // Show brief save confirmation
            saveButton.title = "Saved ✓"
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { [weak self] in
                self?.saveButton.title = "Save Changes"
            }
        } else {
            // Update existing spell
            guard var spell = selectedSpell else { return }
            
            spell.name = nameField.stringValue
            spell.command = commandTextView.string
            
            SpellStorage.shared.updateSpell(spell)
            selectedSpell = spell
            
            // Reload to update the list
            loadSpells()
            
            // Show brief save confirmation
            let originalTitle = saveButton.title
            saveButton.title = "Saved ✓"
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { [weak self] in
                self?.saveButton.title = originalTitle
            }
        }
    }
    
    func showWindow() {
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
        self.makeKeyAndOrderFront(nil)
        self.orderFrontRegardless()
        
        // Refresh the spell list and select the first one (most recent)
        loadSpells()
        if !isCreatingNewSpell && !spells.isEmpty {
            tableView.selectRowIndexes(IndexSet(integer: 0), byExtendingSelection: false)
        }
    }
    
    func showWindowWithNewSpell(gesturePoints: [NSPoint]) {
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
        self.makeKeyAndOrderFront(nil)
        self.orderFrontRegardless()
        
        // Refresh the spell list first
        loadSpells()
        
        // Show new spell creation UI
        showNewSpellCreation(gesturePoints: gesturePoints)
    }
    
    override func close() {
        super.close()
        NSApp.setActivationPolicy(.accessory)
    }
    
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
}

// MARK: - NSTableViewDataSource
extension SpellListWindow: NSTableViewDataSource {
    func numberOfRows(in tableView: NSTableView) -> Int {
        return spells.count
    }
}

// MARK: - NSTableViewDelegate
extension SpellListWindow: NSTableViewDelegate {
    func tableView(_ tableView: NSTableView, viewFor tableColumn: NSTableColumn?, row: Int) -> NSView? {
        let cellIdentifier = NSUserInterfaceItemIdentifier("SpellCell")
        
        var cellView = tableView.makeView(withIdentifier: cellIdentifier, owner: nil) as? SpellTableCellView
        
        if cellView == nil {
            cellView = SpellTableCellView(frame: NSRect(x: 0, y: 0, width: tableColumn?.width ?? 280, height: 70))
            cellView?.identifier = cellIdentifier
        }
        
        let spell = spells[row]
        cellView?.configure(with: spell)
        
        return cellView
    }
    
    func tableView(_ tableView: NSTableView, rowViewForRow row: Int) -> NSTableRowView? {
        let rowView = NSTableRowView()
        rowView.isEmphasized = false
        return rowView
    }
    
    func tableViewSelectionDidChange(_ notification: Notification) {
        let selectedRow = tableView.selectedRow
        if selectedRow >= 0 && selectedRow < spells.count {
            showSpellDetail(spells[selectedRow])
        } else {
            showEmptyState()
        }
    }
}


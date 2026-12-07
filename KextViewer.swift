import AppKit
import Foundation

@main
final class KextViewer: NSObject, NSApplicationDelegate {
    private var item: NSStatusItem!
    private var showApple = false
    private var advanced = false
    private var busy = false
    private var result: KextParseResult?
    private var failure: String?

    static func main() {
        let app = NSApplication.shared
        let delegate = KextViewer()
        app.delegate = delegate
        app.setActivationPolicy(.accessory)
        withExtendedLifetime(delegate) { app.run() }
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        guard let button = item.button else { return }
        // Original monochrome floppy disk glyph, drawn at menu bar size.
        let image = NSImage(size: NSSize(width: 18, height: 18), flipped: false) { _ in
            NSColor.black.setStroke()
            let outline = NSBezierPath()
            outline.move(to: NSPoint(x: 2, y: 2))
            outline.line(to: NSPoint(x: 16, y: 2))
            outline.line(to: NSPoint(x: 16, y: 13))
            outline.line(to: NSPoint(x: 13, y: 16))
            outline.line(to: NSPoint(x: 2, y: 16))
            outline.close()
            outline.lineWidth = 1.4
            outline.lineJoinStyle = .round
            outline.stroke()

            let shutter = NSBezierPath(rect: NSRect(x: 5, y: 11, width: 7, height: 5))
            shutter.lineWidth = 1.2
            shutter.stroke()
            let label = NSBezierPath(rect: NSRect(x: 5, y: 2, width: 8, height: 6))
            label.lineWidth = 1.2
            label.stroke()
            return true
        }
        image.isTemplate = true
        image.accessibilityDescription = "Kext Viewer"
        button.image = image
        button.toolTip = "Kext Viewer — Option-click for UUIDs"
        button.target = self
        button.action = #selector(clicked(_:))
    }

    @objc private func clicked(_ sender: NSStatusBarButton) {
        guard !busy else { return }
        advanced = (NSApp.currentEvent?.modifierFlags ?? NSEvent.modifierFlags).contains(.option)
        refresh()
    }

    @objc private func refresh() {
        guard !busy else { return }
        busy = true
        result = nil
        failure = nil
        // Only triggered by a user click. No shell, polling or privileged commands.
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            let process = Process()
            process.executableURL = URL(fileURLWithPath: "/usr/bin/kmutil")
            process.arguments = ["showloaded"]
            let pipe = Pipe()
            process.standardOutput = pipe
            process.standardError = pipe
            process.standardInput = FileHandle.nullDevice
            var parsed: KextParseResult?
            var errorText: String?
            do {
                try process.run()
                // Drain before waiting, so a full pipe cannot deadlock the child.
                let data = pipe.fileHandleForReading.readDataToEndOfFile()
                process.waitUntilExit()
                if process.terminationStatus != 0 {
                    errorText = "kmutil returned exit status \(process.terminationStatus)."
                } else {
                    let decoded = String(decoding: data, as: UTF8.self)
                    let rows = KextParser.parse(decoded)
                    if rows.entries.isEmpty {
                        errorText = "No recognizable kext rows; output format may differ."
                    } else { parsed = rows }
                }
            } catch { errorText = "Unable to launch kmutil." }
            let finalResult = parsed
            let finalError = errorText
            DispatchQueue.main.async {
                guard let self = self else { return }
                self.result = finalResult
                self.failure = finalError
                self.busy = false
                self.presentMenu()
            }
        }
    }

    private func visibleEntries() -> [LoadedKext] {
        (result?.entries ?? []).filter { showApple || !$0.applePrefix }
    }

    private func add(_ title: String, action: Selector? = nil, to menu: NSMenu,
                     payload: String? = nil) {
        let row = NSMenuItem(title: title, action: action, keyEquivalent: "")
        row.target = self
        row.representedObject = payload
        row.isEnabled = action != nil
        menu.addItem(row)
    }

    private func presentMenu() {
        guard let button = item.button else { return }
        let menu = NSMenu(title: "Kext Viewer")
        menu.autoenablesItems = false
        let entries = visibleEntries()
        add(advanced ? "Kext Viewer — UUID view" : "Kext Viewer", to: menu)
        if busy { add("Reading loaded kexts…", to: menu) }
        else if let failure = failure { add(failure, to: menu) }
        else {
            add("\(entries.count) displayed — click a row to copy", to: menu)
            if let result = result, result.unrecognizedRows > 0 {
                add("Warning: \(result.unrecognizedRows) unrecognized rows", to: menu)
            }
            if entries.isEmpty { add("No matching entries", to: menu) }
            menu.addItem(.separator())
            for kext in entries {
                // Use full identifiers in tooltips and copy payload; short names are display-only.
                let label = "\(kext.name)  \(kext.version)"
                let title = advanced ? "\(label)  —  \(kext.uuid ?? "UUID unavailable")" : label
                add(title, action: #selector(copyRow(_:)), to: menu,
                    payload: advanced ? kext.details : "\(kext.identifier) (\(kext.version))")
                menu.items.last?.toolTip = kext.identifier
            }
        }
        menu.addItem(.separator())
        add(showApple ? "Hide Apple-prefix entries" : "Show Apple-prefix entries",
            action: #selector(toggleApple), to: menu)
        add("Refresh", action: busy ? nil : #selector(refresh), to: menu)
        add("Copy displayed list", action: entries.isEmpty ? nil : #selector(copyList), to: menu)
        add("Quit Kext Viewer", action: #selector(quit), to: menu)
        menu.popUp(positioning: nil, at: NSPoint(x: 0, y: 0), in: button)
    }

    @objc private func toggleApple() {
        showApple.toggle()
        // Reopen after the current menu has finished tracking.
        DispatchQueue.main.async { [weak self] in self?.presentMenu() }
    }

    @objc private func copyRow(_ sender: NSMenuItem) {
        guard let text = sender.representedObject as? String else { return }
        copy(text)
    }

    @objc private func copyList() {
        copy(visibleEntries().map {
            advanced ? $0.details : "\($0.identifier) (\($0.version))"
        }.joined(separator: "\n"))
    }

    private func copy(_ text: String) {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
    }

    @objc private func quit() { NSApp.terminate(nil) }
}

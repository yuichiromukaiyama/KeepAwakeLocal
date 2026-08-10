import AppKit
import Foundation
import ServiceManagement

@MainActor
final class KeepAwakeController: NSObject, NSApplicationDelegate {
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)

    private let statusMenuItem = NSMenuItem(title: "状態: オフ", action: nil, keyEquivalent: "")
    private let stopMenuItem = NSMenuItem(title: "停止", action: #selector(stopAction), keyEquivalent: "s")
    private let loginItemMenuItem = NSMenuItem(title: "ログイン時に起動", action: #selector(toggleLoginItem), keyEquivalent: "")

    private var caffeinateProcess: Process?
    private var endDate: Date?
    private var displayTimer: Timer?
    private var appearanceObservation: NSKeyValueObservation?

    func applicationDidFinishLaunching(_ notification: Notification) {
        configureStatusItem()
        configureMenu()
        appearanceObservation = NSApp.observe(\.effectiveAppearance, options: [.new]) { [weak self] _, _ in
            Task { @MainActor in
                self?.refreshStatus()
                self?.updateApplicationIcon()
            }
        }
        updateApplicationIcon()
        refreshStatus()
    }

    func applicationWillTerminate(_ notification: Notification) {
        stopCaffeinate()
    }

    private func configureStatusItem() {
        guard let button = statusItem.button else { return }

        updateStatusImage(active: false)
        button.toolTip = "Keep Awake"
    }

    private func configureMenu() {
        let menu = NSMenu()
        menu.autoenablesItems = false

        statusMenuItem.isEnabled = false
        menu.addItem(statusMenuItem)
        menu.addItem(.separator())

        menu.addItem(makeMenuItem("無期限で開始", action: #selector(startIndefinitely), key: "i"))
        menu.addItem(makeMenuItem("30分", action: #selector(start30Minutes)))
        menu.addItem(makeMenuItem("1時間", action: #selector(start1Hour)))
        menu.addItem(makeMenuItem("2時間", action: #selector(start2Hours)))
        menu.addItem(.separator())
        menu.addItem(makeMenuItem("時間を指定...", action: #selector(startCustomDuration)))
        menu.addItem(makeMenuItem("終了日時を指定...", action: #selector(startUntilDate)))
        menu.addItem(.separator())

        stopMenuItem.target = self
        stopMenuItem.isEnabled = false
        menu.addItem(stopMenuItem)
        menu.addItem(.separator())
        loginItemMenuItem.target = self
        updateLoginItemMenuItem()
        menu.addItem(loginItemMenuItem)
        menu.addItem(.separator())
        menu.addItem(makeMenuItem("Keep Awake を終了", action: #selector(quitAction), key: "q"))

        statusItem.menu = menu
    }

    private func makeMenuItem(_ title: String, action: Selector, key: String = "") -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: key)
        item.target = self
        return item
    }

    @objc private func startIndefinitely() {
        startCaffeinate(duration: nil)
    }

    @objc private func start30Minutes() {
        startCaffeinate(duration: 30 * 60)
    }

    @objc private func start1Hour() {
        startCaffeinate(duration: 60 * 60)
    }

    @objc private func start2Hours() {
        startCaffeinate(duration: 2 * 60 * 60)
    }

    @objc private func startCustomDuration() {
        let alert = NSAlert()
        alert.messageText = "時間を指定"
        alert.informativeText = "指定した時間だけMacのスリープを防止します。"
        alert.addButton(withTitle: "開始")
        alert.addButton(withTitle: "キャンセル")

        let container = NSView(frame: NSRect(x: 0, y: 0, width: 280, height: 30))

        let valueField = NSTextField(frame: NSRect(x: 0, y: 2, width: 165, height: 24))
        valueField.stringValue = "30"
        valueField.placeholderString = "時間"
        valueField.alignment = .right

        let unitPopup = NSPopUpButton(frame: NSRect(x: 175, y: 0, width: 105, height: 28), pullsDown: false)
        unitPopup.addItems(withTitles: ["分", "時間"])

        container.addSubview(valueField)
        container.addSubview(unitPopup)
        alert.accessoryView = container
        alert.window.initialFirstResponder = valueField

        guard alert.runModal() == .alertFirstButtonReturn else { return }

        let rawValue = valueField.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let value = Double(rawValue), value > 0, value.isFinite else {
            showError("0より大きい数値を入力してください。")
            return
        }

        let multiplier = unitPopup.indexOfSelectedItem == 0 ? 60.0 : 3600.0
        let seconds = value * multiplier

        guard seconds <= Double(Int.max) else {
            showError("指定時間が大きすぎます。")
            return
        }

        startCaffeinate(duration: max(1, Int(seconds.rounded(.up))))
    }

    @objc private func startUntilDate() {
        let alert = NSAlert()
        alert.messageText = "終了日時を指定"
        alert.informativeText = "スリープ防止を終了する日時を指定してください。"
        alert.addButton(withTitle: "開始")
        alert.addButton(withTitle: "キャンセル")

        let picker = NSDatePicker(frame: NSRect(x: 0, y: 0, width: 300, height: 28))
        picker.datePickerStyle = .textFieldAndStepper
        picker.datePickerElements = [.yearMonthDay, .hourMinute]
        picker.dateValue = Calendar.current.date(byAdding: .hour, value: 1, to: Date()) ?? Date().addingTimeInterval(3600)
        picker.minDate = Date()
        alert.accessoryView = picker

        guard alert.runModal() == .alertFirstButtonReturn else { return }

        let seconds = picker.dateValue.timeIntervalSinceNow
        guard seconds > 0 else {
            showError("現在より後の日時を指定してください。")
            return
        }

        guard seconds <= Double(Int.max) else {
            showError("指定日時が遠すぎます。")
            return
        }

        startCaffeinate(duration: Int(seconds.rounded(.up)))
    }

    @objc private func stopAction() {
        stopCaffeinate()
        refreshStatus()
    }

    @objc private func quitAction() {
        stopCaffeinate()
        NSApplication.shared.terminate(nil)
    }

    @objc private func toggleLoginItem() {
        let service = SMAppService.mainApp

        do {
            switch service.status {
            case .enabled:
                try service.unregister()
            case .notRegistered, .notFound:
                try service.register()
            case .requiresApproval:
                showError("システム設定 > 一般 > ログイン項目と機能拡張で、このアプリの起動を許可してください。")
            @unknown default:
                showError("ログイン時の起動状態を確認できません。")
            }
        } catch {
            showError("ログイン時の起動設定を変更できませんでした: \(error.localizedDescription)")
        }

        updateLoginItemMenuItem()
    }

    private func updateLoginItemMenuItem() {
        loginItemMenuItem.state = SMAppService.mainApp.status == .enabled ? .on : .off
    }

    private func startCaffeinate(duration: Int?) {
        stopCaffeinate()

        guard let helperURL = Bundle.main.url(forResource: "caffeinate-helper-v1", withExtension: "sh") else {
            showError("同梱の caffeinate ヘルパースクリプトが見つかりません。")
            return
        }

        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/bin/zsh")

        var arguments = [helperURL.path, String(ProcessInfo.processInfo.processIdentifier)]
        if let duration {
            arguments.append(String(duration))
        }
        process.arguments = arguments
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice

        process.terminationHandler = { [weak self, weak process] _ in
            DispatchQueue.main.async {
                guard let self, self.caffeinateProcess === process else { return }
                self.caffeinateProcess = nil
                self.endDate = nil
                self.refreshStatus()
            }
        }

        do {
            try process.run()
            caffeinateProcess = process
            endDate = duration.map { Date().addingTimeInterval(TimeInterval($0)) }
            beginDisplayTimer()
            refreshStatus()
        } catch {
            caffeinateProcess = nil
            endDate = nil
            showError("caffeinate を開始できませんでした: \(error.localizedDescription)")
            refreshStatus()
        }
    }

    private func stopCaffeinate() {
        displayTimer?.invalidate()
        displayTimer = nil

        if let process = caffeinateProcess, process.isRunning {
            process.terminate()
        }

        caffeinateProcess = nil
        endDate = nil
    }

    private func beginDisplayTimer() {
        displayTimer?.invalidate()

        let timer = Timer(timeInterval: 1, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.refreshStatus()
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        displayTimer = timer
    }

    private func refreshStatus() {
        let active = caffeinateProcess?.isRunning == true
        stopMenuItem.isEnabled = active

        if active {
            if let endDate {
                let remaining = max(0, Int(endDate.timeIntervalSinceNow.rounded(.up)))
                statusMenuItem.title = "状態: オン - 残り \(formatDuration(remaining))"
            } else {
                statusMenuItem.title = "状態: オン - 無期限"
            }

            updateStatusImage(active: true)
            statusItem.button?.toolTip = statusMenuItem.title
        } else {
            displayTimer?.invalidate()
            displayTimer = nil
            statusMenuItem.title = "状態: オフ"

            updateStatusImage(active: false)
            statusItem.button?.toolTip = "Keep Awake"
        }
    }

    private func updateStatusImage(active: Bool) {
        guard let button = statusItem.button else { return }

        let isDark = NSApp.effectiveAppearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
        let resourceName = isDark ? "KeepAwakeLogoDark" : "KeepAwakeLogoLight"

        if let url = Bundle.main.url(forResource: resourceName, withExtension: "png"),
           let image = NSImage(contentsOf: url) {
            let scale = 18 / max(image.size.width, image.size.height)
            image.size = NSSize(width: image.size.width * scale, height: image.size.height * scale)
            button.image = image
            button.title = ""
            return
        }

        let symbolName = active ? "cup.and.saucer.fill" : "cup.and.saucer"
        button.image = NSImage(systemSymbolName: symbolName, accessibilityDescription: "Keep Awake")
        button.title = button.image == nil ? "Awake" : ""
    }

    private func updateApplicationIcon() {
        let isDark = NSApp.effectiveAppearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
        let resourceName = isDark ? "KeepAwakeLogoDark" : "KeepAwakeLogoLight"

        guard let url = Bundle.main.url(forResource: resourceName, withExtension: "png"),
              let image = NSImage(contentsOf: url) else {
            return
        }

        NSApp.applicationIconImage = image
    }

    private func formatDuration(_ seconds: Int) -> String {
        let hours = seconds / 3600
        let minutes = (seconds % 3600) / 60
        let secs = seconds % 60

        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, secs)
        }
        return String(format: "%d:%02d", minutes, secs)
    }

    private func showError(_ message: String) {
        let alert = NSAlert()
        alert.alertStyle = .warning
        alert.messageText = "Keep Awake"
        alert.informativeText = message
        alert.addButton(withTitle: "OK")
        alert.runModal()
    }
}

@main
@MainActor
struct KeepAwakeApp {
    static func main() {
        let app = NSApplication.shared
        let delegate = KeepAwakeController()
        app.delegate = delegate
        app.setActivationPolicy(.accessory)
        app.run()
    }
}

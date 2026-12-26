import AppKit
import CoreGraphics

private let version = "0.1.0"
private let finderBundleID = "com.apple.finder"

private func runningFinder() -> NSRunningApplication? {
    NSRunningApplication
        .runningApplications(withBundleIdentifier: finderBundleID)
        .first(where: { !$0.isTerminated })
}

private func realFinderWindowCount(pid: pid_t) -> Int {
    let list = CGWindowListCopyWindowInfo([.optionAll, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] ?? []
    var count = 0
    for entry in list {
        guard (entry[kCGWindowOwnerPID as String] as? pid_t) == pid else { continue }
        guard (entry[kCGWindowLayer as String] as? Int) == 0 else { continue }
        guard let bounds = entry[kCGWindowBounds as String] as? [String: Double] else { continue }
        // 120x75 at layer 0 skips Finder's 1696x30 menu-bar backing windows and 64x64 drag buffer.
        if (bounds["Width"] ?? 0) >= 120 && (bounds["Height"] ?? 0) >= 75 {
            count += 1
        }
    }
    return count
}

@discardableResult
private func terminateFinder(_ finder: NSRunningApplication) -> Bool {
    // Never forceTerminate() or SIGTERM/SIGKILL Finder; com.apple.Finder.plist restarts non-zero exits.
    return finder.terminate()
}

private func writeStderr(_ message: String) {
    if let data = "\(message)\n".data(using: .utf8) {
        FileHandle.standardError.write(data)
    }
}

private func printHelp() {
    print("""
    usage: finder-autoquit [--status | --once | --version | --help]

    Run with no arguments to start the background daemon.
      --status       Print whether Finder is running, its window count, and focus state.
      --once         Quit Finder once if it is running with 0 real windows.
      --version, -v  Print version information.
      --help, -h     Print this help message.
    """)
}

private final class FinderAutoQuitController: NSObject, NSApplicationDelegate {
    private var hadOpenWindow = false
    private var launchTime = Date.distantPast
    private var lastTerminateAttempt = Date.distantPast
    private var pollTimer: DispatchSourceTimer?
    private var pendingQuitWorkItem: DispatchWorkItem?

    func applicationDidFinishLaunching(_ notification: Notification) {
        let center = NSWorkspace.shared.notificationCenter
        center.addObserver(
            self,
            selector: #selector(handleAppLaunch(_:)),
            name: NSWorkspace.didLaunchApplicationNotification,
            object: nil
        )
        center.addObserver(
            self,
            selector: #selector(handleAppTerminate(_:)),
            name: NSWorkspace.didTerminateApplicationNotification,
            object: nil
        )
        center.addObserver(
            self,
            selector: #selector(handleAppFocusChange(_:)),
            name: NSWorkspace.didActivateApplicationNotification,
            object: nil
        )
        center.addObserver(
            self,
            selector: #selector(handleAppFocusChange(_:)),
            name: NSWorkspace.didDeactivateApplicationNotification,
            object: nil
        )

        if let finder = runningFinder() {
            hadOpenWindow = realFinderWindowCount(pid: finder.processIdentifier) > 0
            launchTime = Date().addingTimeInterval(-10)
            startMonitoring()
            evaluate()
        }
    }

    @objc private func handleAppLaunch(_ notification: Notification) {
        guard isFinderNotification(notification) else { return }
        cancelPendingQuit()
        hadOpenWindow = false
        launchTime = Date()
        startMonitoring()
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) { [weak self] in
            self?.evaluate()
        }
    }

    @objc private func handleAppTerminate(_ notification: Notification) {
        guard isFinderNotification(notification) else { return }
        cancelPendingQuit()
        stopMonitoring()
        hadOpenWindow = false
    }

    @objc private func handleAppFocusChange(_ notification: Notification) {
        guard isFinderNotification(notification) else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { [weak self] in
            self?.evaluate()
        }
    }

    private func isFinderNotification(_ notification: Notification) -> Bool {
        let app = notification.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication
        return app?.bundleIdentifier == finderBundleID
    }

    private func startMonitoring() {
        guard pollTimer == nil else { return }
        let timer = DispatchSource.makeTimerSource(queue: .main)
        timer.schedule(deadline: .now() + .milliseconds(750), repeating: .milliseconds(750), leeway: .milliseconds(200))
        timer.setEventHandler { [weak self] in
            self?.evaluate()
        }
        timer.resume()
        pollTimer = timer
    }

    private func stopMonitoring() {
        pollTimer?.cancel()
        pollTimer = nil
    }

    private func cancelPendingQuit() {
        pendingQuitWorkItem?.cancel()
        pendingQuitWorkItem = nil
    }

    private func requestQuit(_ finder: NSRunningApplication) {
        lastTerminateAttempt = Date()
        if !terminateFinder(finder) {
            writeStderr("terminate returned false for pid=\(finder.processIdentifier)")
        }
    }

    private func evaluate() {
        guard let finder = runningFinder() else {
            cancelPendingQuit()
            stopMonitoring()
            hadOpenWindow = false
            return
        }

        let count = realFinderWindowCount(pid: finder.processIdentifier)
        if count > 0 {
            cancelPendingQuit()
            hadOpenWindow = true
            return
        }

        if Date().timeIntervalSince(lastTerminateAttempt) < 3.0 {
            return
        }

        if hadOpenWindow {
            guard pendingQuitWorkItem == nil else { return }
            let item = DispatchWorkItem { [weak self] in
                guard let self else { return }
                self.pendingQuitWorkItem = nil
                guard let current = runningFinder() else { return }
                guard realFinderWindowCount(pid: current.processIdentifier) == 0 else { return }
                self.requestQuit(current)
            }
            pendingQuitWorkItem = item
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35, execute: item)
        } else if finder.isActive {
            cancelPendingQuit()
        } else if Date().timeIntervalSince(launchTime) >= 1.5 {
            requestQuit(finder)
        }
    }
}

let args = Array(CommandLine.arguments.dropFirst())
if args == ["--version"] || args == ["-v"] {
    print("finder-autoquit \(version)")
    exit(0)
}

if args == ["--help"] || args == ["-h"] {
    printHelp()
    exit(0)
}

if args == ["--status"] {
    if let finder = runningFinder() {
        let count = realFinderWindowCount(pid: finder.processIdentifier)
        print("running pid=\(finder.processIdentifier) windows=\(count) active=\(finder.isActive)")
    } else {
        print("stopped")
    }
    exit(0)
}

if args == ["--once"] {
    guard let finder = runningFinder() else {
        print("stopped")
        exit(0)
    }
    let count = realFinderWindowCount(pid: finder.processIdentifier)
    if count > 0 {
        print("kept pid=\(finder.processIdentifier) windows=\(count)")
        exit(0)
    }
    _ = terminateFinder(finder)
    for _ in 0..<25 {
        usleep(100_000)
        if runningFinder() == nil {
            print("terminated")
            exit(0)
        }
    }
    writeStderr("terminate-failed")
    exit(1)
}

if !args.isEmpty {
    writeStderr("usage: finder-autoquit [--status | --once | --version | --help]")
    exit(2)
}

let app = NSApplication.shared
app.setActivationPolicy(.prohibited)
private let controller = FinderAutoQuitController()
app.delegate = controller
app.run()

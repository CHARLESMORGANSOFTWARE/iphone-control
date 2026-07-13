import AppKit
import CoreGraphics
import Foundation

enum ControlError: Error, CustomStringConvertible {
    case usage(String)
    case invalidCoordinate(String)
    case invalidWindow(String)

    var description: String {
        switch self {
        case .usage(let message), .invalidCoordinate(let message), .invalidWindow(let message): return message
        }
    }
}

struct WindowBounds {
    let x: CGFloat
    let y: CGFloat
    let width: CGFloat
    let height: CGFloat

    init(_ value: String) throws {
        let pieces = value.split(separator: ",").map(String.init)
        guard pieces.count == 4, let x = Double(pieces[0]), let y = Double(pieces[1]),
              let width = Double(pieces[2]), let height = Double(pieces[3]), width >= 180, height >= 300 else {
            throw ControlError.invalidWindow("Invalid fixture window; use X,Y,W,H with W >= 180 and H >= 300.")
        }
        self.x = x; self.y = y; self.width = width; self.height = height
    }

    init(dictionary: [String: Any]) throws {
        guard let bounds = dictionary[kCGWindowBounds as String] as? [String: CGFloat],
              let x = bounds["X"], let y = bounds["Y"], let width = bounds["Width"], let height = bounds["Height"],
              width >= 180, height >= 300, height > width else {
            throw ControlError.invalidWindow("iPhone Mirroring window does not have expected phone-like bounds.")
        }
        self.x = x; self.y = y; self.width = width; self.height = height
    }

    func global(_ local: CGPoint) -> CGPoint { CGPoint(x: x + local.x, y: y + local.y) }
    var description: String { "\(Int(x)),\(Int(y)),\(Int(width)),\(Int(height))" }
}

enum TimingProfile: String {
    case quick, standard, deliberate
    var sourceHoldMicroseconds: useconds_t {
        switch self { case .quick: return 180_000; case .standard: return 350_000; case .deliberate: return 650_000 }
    }
    var movementMicroseconds: useconds_t {
        switch self { case .quick: return 90_000; case .standard: return 180_000; case .deliberate: return 260_000 }
    }
    var folderHoverMicroseconds: useconds_t { self == .deliberate ? 850_000 : 550_000 }
}

func point(_ value: String) throws -> CGPoint {
    let pieces = value.split(separator: ",").map(String.init)
    guard pieces.count == 2, let x = Double(pieces[0]), let y = Double(pieces[1]) else {
        throw ControlError.invalidCoordinate("Invalid coordinate '\(value)'; use X,Y.")
    }
    return CGPoint(x: x, y: y)
}

func positionalPoint(_ values: [String]) throws -> CGPoint {
    guard values.count == 2, let x = Double(values[0]), let y = Double(values[1]) else {
        throw ControlError.invalidCoordinate("Use numeric X Y coordinates.")
    }
    return CGPoint(x: x, y: y)
}

func discoverWindow() throws -> WindowBounds {
    let windows = (CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] ?? [])
        .filter { dictionary in
            guard let pid = (dictionary[kCGWindowOwnerPID as String] as? NSNumber)?.int32Value else { return false }
            return NSRunningApplication(processIdentifier: pid_t(pid))?.bundleIdentifier == "com.apple.ScreenContinuity"
        }
    let candidates = windows.compactMap { dictionary -> WindowBounds? in
        guard let layer = dictionary[kCGWindowLayer as String] as? Int, layer == 0 else { return nil }
        return try? WindowBounds(dictionary: dictionary)
    }.sorted { $0.width * $0.height > $1.width * $1.height }
    guard let largest = candidates.first else {
        throw ControlError.invalidWindow(candidates.isEmpty
            ? "iPhone Mirroring window not found. Open the running iPhone Mirroring app and reconnect the phone."
            : "iPhone Mirroring window is ambiguous; leave one phone-like window visible.")
    }
    if candidates.count > 1, candidates[1].width * candidates[1].height >= largest.width * largest.height * 0.9 {
        throw ControlError.invalidWindow("iPhone Mirroring window is ambiguous; leave one phone-like window visible.")
    }
    return largest
}

func postMouse(_ type: CGEventType, at point: CGPoint, button: CGMouseButton = .left) {
    CGEvent(mouseEventSource: nil, mouseType: type, mouseCursorPosition: point, mouseButton: button)?.post(tap: .cghidEventTap)
}

func requireAccessibility() throws {
    guard AXIsProcessTrusted() else {
        throw ControlError.usage("Accessibility permission is required. Grant access to the shell host in System Settings > Privacy & Security > Accessibility.")
    }
}

func printStage(_ name: String, _ point: CGPoint? = nil) {
    if let point { print("\(name) global=\(Int(point.x)),\(Int(point.y))") } else { print(name) }
}

func performDrag(_ globalPath: [CGPoint], timing: TimingProfile, dryRun: Bool, folderHoverAt: CGPoint? = nil) throws {
    guard let source = globalPath.first, let destination = globalPath.last else { return }
    printStage("mouseDown", source)
    for location in globalPath.dropFirst() { printStage("move", location) }
    if let folderHoverAt { printStage("hover", folderHoverAt) }
    printStage("mouseUp", destination)
    guard !dryRun else { return }
    try requireAccessibility()
    postMouse(.leftMouseDown, at: source); usleep(timing.sourceHoldMicroseconds)
    for location in globalPath.dropFirst() { postMouse(.leftMouseDragged, at: location); usleep(timing.movementMicroseconds) }
    if folderHoverAt != nil { usleep(timing.folderHoverMicroseconds) }
    postMouse(.leftMouseUp, at: destination)
}

func performShortcut(_ key: UInt16, label: String, dryRun: Bool) throws {
    print("keyDown command-\(label)")
    print("keyUp command-\(label)")
    guard !dryRun else { return }
    try requireAccessibility()
    let down = CGEvent(keyboardEventSource: nil, virtualKey: key, keyDown: true)
    down?.flags = .maskCommand; down?.post(tap: .cghidEventTap)
    let up = CGEvent(keyboardEventSource: nil, virtualKey: key, keyDown: false)
    up?.flags = .maskCommand; up?.post(tap: .cghidEventTap)
}

func run() throws {
    var arguments = Array(CommandLine.arguments.dropFirst())
    var dryRun = false
    var fixture: WindowBounds?
    var timing = TimingProfile.standard
    while let first = arguments.first {
        if first == "--dry-run" { dryRun = true; arguments.removeFirst(); continue }
        if first == "--fixture-window" {
            arguments.removeFirst()
            guard let value = arguments.first else { throw ControlError.usage("--fixture-window requires X,Y,W,H.") }
            fixture = try WindowBounds(value); arguments.removeFirst(); continue
        }
        if first == "--timing" {
            arguments.removeFirst()
            guard let value = arguments.first, let profile = TimingProfile(rawValue: value) else {
                throw ControlError.usage("--timing requires quick, standard, or deliberate.")
            }
            timing = profile; arguments.removeFirst(); continue
        }
        break
    }
    if fixture != nil && !dryRun { throw ControlError.usage("--fixture-window is only available with --dry-run.") }
    guard let command = arguments.first else { throw ControlError.usage("Usage: iphone-control [--dry-run] status|tap|right-click|swipe|drag|folder-drop|shortcut ...") }
    arguments.removeFirst()
    let window: WindowBounds
    if let fixture { window = fixture }
    else { window = try discoverWindow() }
    print("window=\(window.description)")

    switch command {
    case "status":
        guard arguments.isEmpty else { throw ControlError.usage("status takes no arguments.") }
        print("status connected window=\(window.description)")
    case "tap":
        let target = window.global(try positionalPoint(arguments))
        printStage("tap", target)
        if !dryRun { try requireAccessibility(); postMouse(.leftMouseDown, at: target); postMouse(.leftMouseUp, at: target) }
    case "right-click":
        let target = window.global(try positionalPoint(arguments))
        printStage("rightClick", target)
        if !dryRun { try requireAccessibility(); postMouse(.rightMouseDown, at: target, button: .right); postMouse(.rightMouseUp, at: target, button: .right) }
    case "swipe":
        guard arguments.count == 1, let direction = arguments.first else { throw ControlError.usage("swipe requires left, right, up, or down.") }
        let center = CGPoint(x: window.width / 2, y: window.height / 2)
        let offset: CGPoint
        switch direction {
        case "left": offset = CGPoint(x: -120, y: 0)
        case "right": offset = CGPoint(x: 120, y: 0)
        case "up": offset = CGPoint(x: 0, y: -160)
        case "down": offset = CGPoint(x: 0, y: 160)
        default: throw ControlError.usage("swipe requires left, right, up, or down.")
        }
        try performDrag([window.global(center), window.global(CGPoint(x: center.x + offset.x, y: center.y + offset.y))], timing: .quick, dryRun: dryRun)
    case "drag":
        var from: CGPoint?; var to: CGPoint?; var via: [CGPoint] = []
        while !arguments.isEmpty {
            let flag = arguments.removeFirst()
            guard let value = arguments.first else { throw ControlError.usage("\(flag) requires X,Y.") }
            arguments.removeFirst()
            if flag == "--from" { from = try point(value) }
            else if flag == "--to" { to = try point(value) }
            else if flag == "--via" { via.append(try point(value)) }
            else { throw ControlError.usage("Unknown drag option \(flag).") }
        }
        guard let source = from, let destination = to else { throw ControlError.usage("drag requires --from X,Y and --to X,Y.") }
        try performDrag(([source] + via + [destination]).map(window.global), timing: timing, dryRun: dryRun)
    case "folder-drop":
        var from: CGPoint?; var folder: CGPoint?; var slot: CGPoint?; var via: [CGPoint] = []
        while !arguments.isEmpty {
            let flag = arguments.removeFirst()
            guard let value = arguments.first else { throw ControlError.usage("\(flag) requires X,Y.") }
            arguments.removeFirst()
            if flag == "--from" { from = try point(value) }
            else if flag == "--folder" { folder = try point(value) }
            else if flag == "--slot" { slot = try point(value) }
            else if flag == "--via" { via.append(try point(value)) }
            else { throw ControlError.usage("Unknown folder-drop option \(flag).") }
        }
        guard let source = from, let targetFolder = folder, let targetSlot = slot else {
            throw ControlError.usage("folder-drop requires --from X,Y --folder X,Y --slot X,Y.")
        }
        let path = ([source] + via + [targetFolder, targetSlot]).map(window.global)
        try performDrag(path, timing: timing, dryRun: dryRun, folderHoverAt: window.global(targetFolder))
    case "shortcut":
        guard arguments.count == 1, let shortcut = arguments.first else { throw ControlError.usage("shortcut requires home, switcher, or spotlight.") }
        switch shortcut {
        case "home": try performShortcut(18, label: "1", dryRun: dryRun)
        case "switcher": try performShortcut(19, label: "2", dryRun: dryRun)
        case "spotlight": try performShortcut(20, label: "3", dryRun: dryRun)
        default: throw ControlError.usage("shortcut requires home, switcher, or spotlight.")
        }
    default:
        throw ControlError.usage("Unsupported command '\(command)'.")
    }
}

do { try run() }
catch { fputs("iphone-control: \(error)\n", stderr); exit(2) }

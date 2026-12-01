import Foundation

/// 读写 Dock 的偏好设置并重启 Dock 使之生效。
///
/// 机制（未公开 API，Apple 可能在未来版本移除）：
///   - `com.apple.dock no-bouncing`  : true 时禁止 App 通过 requestUserAttention 触发的“求关注”跳动
///   - `com.apple.dock launchanim`   : false 时禁止 App 启动时的跳动动画
/// 修改后必须重启 Dock（`killall Dock`）才会生效，Dock 会闪一下后自动由 launchd 拉起。
///
/// 系统偏好本身就是唯一真相源（single source of truth）：本 App 不另存状态，
/// 每次显示都从 `com.apple.dock` 域重新读取，因此用 Terminal 手动改过也能正确反映。
enum DockController {
    static let domain = "com.apple.dock" as CFString
    static let noBouncingKey = "no-bouncing"
    static let launchAnimKey = "launchanim"

    enum DockError: LocalizedError {
        case commandFailed(String, Int32, String)
        case verifyFailed(String)

        var errorDescription: String? {
            switch self {
            case let .commandFailed(cmd, code, stderr):
                return tr("Command failed (\(code)): \(cmd)\n\(stderr)",
                          "命令失败 (\(code)): \(cmd)\n\(stderr)")
            case let .verifyFailed(key):
                return tr("Setting did not stick after writing: \(key)", "写入后校验失败: \(key)")
            }
        }
    }

    // MARK: - 读取

    /// 当前是否禁止“求关注”跳动（= 专注模式）。键不存在时系统默认是会跳动 → false。
    static var isBouncingDisabled: Bool {
        readBool(noBouncingKey) ?? false
    }

    /// 当前是否禁用启动跳动动画。键不存在时系统默认有动画 → false。
    static var isLaunchAnimationDisabled: Bool {
        !(readBool(launchAnimKey) ?? true)
    }

    private static func readBool(_ key: String) -> Bool? {
        // 先同步，避免读到 cfprefsd 中过期的缓存（其他进程如 `defaults` 写入后）。
        CFPreferencesAppSynchronize(domain)
        guard let value = CFPreferencesCopyAppValue(key as CFString, domain) else { return nil }
        if let b = value as? Bool { return b }
        if let n = value as? NSNumber { return n.boolValue }
        if let s = value as? String { return ["1", "true", "yes"].contains(s.lowercased()) }
        return nil
    }

    // MARK: - 写入

    /// 设置专注模式。
    /// - Parameters:
    ///   - focus: true = 禁止跳动；false = 恢复系统默认（删除键，而不是写 false，保持偏好干净）。
    ///   - includeLaunchAnimation: 是否同时禁止启动跳动。
    static func setFocus(_ focus: Bool, includeLaunchAnimation: Bool) throws {
        if focus {
            try run("/usr/bin/defaults", ["write", "com.apple.dock", noBouncingKey, "-bool", "true"])
            if includeLaunchAnimation {
                try run("/usr/bin/defaults", ["write", "com.apple.dock", launchAnimKey, "-bool", "false"])
            } else {
                try deleteKeyIgnoringMissing(launchAnimKey)
            }
        } else {
            try deleteKeyIgnoringMissing(noBouncingKey)
            try deleteKeyIgnoringMissing(launchAnimKey)
        }

        // 校验：写入确实落盘到 cfprefsd，否则不重启 Dock，避免状态与 UI 不一致。
        guard isBouncingDisabled == focus else { throw DockError.verifyFailed(noBouncingKey) }
        guard isLaunchAnimationDisabled == (focus && includeLaunchAnimation) else {
            throw DockError.verifyFailed(launchAnimKey)
        }

        try restartDock()
    }

    static func restartDock() throws {
        // Dock 由 launchd 守护，被 kill 后会立即重新启动并读取新偏好。
        try run("/usr/bin/killall", ["Dock"])
    }

    private static func deleteKeyIgnoringMissing(_ key: String) throws {
        guard readBool(key) != nil else { return }
        try run("/usr/bin/defaults", ["delete", "com.apple.dock", key])
    }

    @discardableResult
    private static func run(_ path: String, _ args: [String]) throws -> String {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: path)
        p.arguments = args
        let out = Pipe(), err = Pipe()
        p.standardOutput = out
        p.standardError = err
        try p.run()
        p.waitUntilExit()
        let stdout = String(data: out.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8) ?? ""
        let stderr = String(data: err.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8) ?? ""
        guard p.terminationStatus == 0 else {
            throw DockError.commandFailed(([path] + args).joined(separator: " "), p.terminationStatus, stderr)
        }
        return stdout
    }
}

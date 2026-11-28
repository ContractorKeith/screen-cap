import ScreenCapKit

struct LaunchArguments: Equatable {
    var capture: CaptureMode?
    var action: AfterCaptureAction?
    var windowApp: String?
    var quitAfterCapture = false
    var problems: [String] = []
    var warnings: [String] = []

    static let regionUsage = "--region must be x,y,w,h in plain decimals with a positive size"

    static func parse(_ arguments: [String]) -> LaunchArguments {
        var result = LaunchArguments()
        var badRegion: String?
        var index = 1
        while index < arguments.count {
            let option = arguments[index]
            let next = index + 1 < arguments.count ? arguments[index + 1] : nil
            let value = next.flatMap { $0.hasPrefix("--") ? nil : $0 }
            if value != nil, ["--capture", "--action", "--window", "--region"].contains(option) { index += 1 }
            result.apply(option, value: value, badRegion: &badRegion)
            index += 1
        }
        result.report(badRegion: badRegion)
        return result
    }

    private mutating func apply(_ option: String, value: String?, badRegion: inout String?) {
        switch option {
        case "--capture":
            capture = value.flatMap(CaptureMode.init(rawValue:))
            if capture == nil { problems.append("--capture needs a kind, got \(value ?? "nothing")") }
        case "--action":
            action = value.flatMap(AfterCaptureAction.init(rawValue:))
            if action == nil { problems.append("--action needs an action, got \(value ?? "nothing")") }
        case "--window":
            windowApp = value
            if value == nil { problems.append("--window needs an app name") }
        case "--region":
            badRegion = value.flatMap(ScrollingLaunchOptions.parseRect) == nil ? value ?? "nothing" : nil
        case "--quit":
            quitAfterCapture = true
        default:
            break
        }
    }

    private mutating func report(badRegion: String?) {
        guard let badRegion else { return }
        let message = "\(Self.regionUsage), got \(badRegion)"
        if quitAfterCapture {
            problems.append(message)
        } else {
            warnings.append("\(message); selecting the region interactively")
        }
    }

    var requestsCapture: Bool { capture != nil || !problems.isEmpty }
}

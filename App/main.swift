import AppKit

MainActor.assumeIsolated {
    ResourceBundles.install()
    let app = NSApplication.shared
    let delegate = AppDelegate(launch: LaunchArguments.parse(CommandLine.arguments))
    app.delegate = delegate
    app.run()
}

import Foundation
import ObjectiveC

enum ResourceBundles {
    static func redirect(_ requested: String, appPath: String, resourcesPath: String,
                         exists: (String) -> Bool) -> String? {
        let url = URL(fileURLWithPath: requested)
        guard url.pathExtension == "bundle",
              url.deletingLastPathComponent().standardizedFileURL.path
                == URL(fileURLWithPath: appPath).standardizedFileURL.path,
              !exists(requested) else { return nil }
        let candidate = URL(fileURLWithPath: resourcesPath).appendingPathComponent(url.lastPathComponent).path
        return exists(candidate) ? candidate : nil
    }

    private typealias InitWithPath = @convention(c) (Unmanaged<AnyObject>, Selector, NSString?) -> Unmanaged<AnyObject>?
    nonisolated(unsafe) private static var original: InitWithPath?

    static func install() {
        guard original == nil, Bundle.main.bundlePath.hasSuffix(".app"),
              let resources = Bundle.main.resourcePath,
              let method = class_getInstanceMethod(Bundle.self, NSSelectorFromString("initWithPath:")) else { return }
        let appPath = Bundle.main.bundlePath
        let forward = unsafeBitCast(method_getImplementation(method), to: InitWithPath.self)
        let selector = NSSelectorFromString("initWithPath:")
        original = forward
        let replacement: @convention(block) (Unmanaged<AnyObject>, NSString?) -> Unmanaged<AnyObject>? = { obj, path in
            let fixed = path.flatMap {
                redirect($0 as String, appPath: appPath, resourcesPath: resources,
                         exists: { FileManager.default.fileExists(atPath: $0) })
            }
            return forward(obj, selector, fixed.map { $0 as NSString } ?? path)
        }
        method_setImplementation(method, imp_implementationWithBlock(replacement))
    }
}

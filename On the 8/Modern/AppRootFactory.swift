import SwiftUI

/// Factory that creates the SwiftUI root view controller.
/// Called from SceneDelegate (Obj-C) since SwiftUI views can't be
/// instantiated directly from Objective-C.
@objcMembers
final class AppRootFactory: NSObject {
    static func makeRootViewController() -> UIViewController {
        return UIHostingController(rootView: SongsHostingView())
    }
}

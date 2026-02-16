import SwiftUI

/// Wraps the UIKit SongsViewController inside a UINavigationController
/// so that push/pop (Bluetooth MIDI) still works.
///
/// The inner navigation controller's toolbar and navbar are hidden;
/// the SwiftUI NavigationStack provides the toolbar instead.
struct SongsViewControllerRepresentable: UIViewControllerRepresentable {
    let toolbarState: ToolbarState

    func makeUIViewController(context: Context) -> UINavigationController {
        let storyboard = UIStoryboard(name: "Main", bundle: nil)
        let songsVC = storyboard.instantiateViewController(
            withIdentifier: "SongsViewController"
        ) as! SongsViewController

        songsVC.toolbarState = toolbarState

        let nav = UINavigationController(rootViewController: songsVC)
        nav.isNavigationBarHidden = true
        nav.isToolbarHidden = true
        return nav
    }

    func updateUIViewController(_ nav: UINavigationController, context: Context) {
        // No dynamic updates needed — ToolbarState is observed directly
    }
}

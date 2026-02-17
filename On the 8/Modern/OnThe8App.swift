import SwiftUI

@main
struct OnThe8App: App {
    init() {
        SongsDataStore.shared.bootstrapDefaults()
        SongsDataStore.shared.migrateLegacyLibraryIfNeeded()
        UIApplication.shared.isIdleTimerDisabled = true
        configureAppearance()
    }

    var body: some Scene {
        WindowGroup {
            SongsHostingView()
        }
    }

    private func configureAppearance() {
        let descriptor = UIFont.systemFont(ofSize: 21, weight: .regular).fontDescriptor.withDesign(.rounded)!
        let font = UIFont(descriptor: descriptor, size: 21)
        UINavigationBar.appearance().titleTextAttributes = [
            .font: font,
            .foregroundColor: UIColor.secondaryLabel
        ]
        UINavigationBar.appearance().barTintColor = .systemBackground

        let textAttrs: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: UIColor.systemYellow
        ]
        UIBarButtonItem.appearance().setTitleTextAttributes(textAttrs, for: .normal)
    }
}

import SwiftUI

/// SwiftUI root view. Hosts the pure SwiftUI SongsView.
struct SongsHostingView: View {
    var body: some View {
        SongsView()
            .preferredColorScheme(.dark)
    }
}

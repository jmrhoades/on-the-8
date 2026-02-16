import SwiftUI
import WebKit

/// SwiftUI About & Help screen. Wraps the existing info_view.html in
/// a WKWebView with a close button. Replaces the ObjC AboutViewController.
struct AboutView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack(alignment: .topLeading) {
            AboutWebView()
                .ignoresSafeArea()

            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(Color(uiColor: DesignTokens.gray0))
            }
            .padding(.top, 12)
            .padding(.leading, 12)
        }
        .background(Color.black)
        .preferredColorScheme(.dark)
    }
}

// MARK: - WKWebView wrapper

private struct AboutWebView: UIViewRepresentable {
    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        let webView = WKWebView(frame: .zero, configuration: config)
        webView.isOpaque = false
        webView.backgroundColor = .clear
        webView.scrollView.backgroundColor = .clear
        webView.navigationDelegate = context.coordinator

        if let url = Bundle.main.url(forResource: "info_view", withExtension: "html") {
            webView.loadFileURL(url, allowingReadAccessTo: url.deletingLastPathComponent())
        }
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator() }

    class Coordinator: NSObject, WKNavigationDelegate {
        func webView(
            _ webView: WKWebView,
            decidePolicyFor navigationAction: WKNavigationAction,
            decisionHandler: @escaping (WKNavigationActionPolicy) -> Void
        ) {
            guard let url = navigationAction.request.url else {
                decisionHandler(.allow)
                return
            }

            if navigationAction.navigationType == .linkActivated {
                // Allow local file URLs and fragment-only anchors within the page
                if url.isFileURL ||
                    (url.fragment != nil && url.path == webView.url?.path) {
                    decisionHandler(.allow)
                    return
                }
                // Open external links in Safari
                UIApplication.shared.open(url)
                decisionHandler(.cancel)
                return
            }
            decisionHandler(.allow)
        }
    }
}

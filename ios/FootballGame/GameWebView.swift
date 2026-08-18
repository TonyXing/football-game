import SwiftUI
import WebKit

/// Hosts the bundled single-file football game in a WKWebView.
///
/// The web game is loaded straight from the app bundle, so the app works with
/// no network connection at all.
struct GameWebView: UIViewRepresentable {

    func makeUIView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        configuration.allowsInlineMediaPlayback = true
        configuration.mediaTypesRequiringUserActionForPlayback = []
        configuration.suppressesIncrementalRendering = false

        // The game shows its on-screen joystick when it detects a touch-only
        // device. Force the flag on so the controls are guaranteed to appear
        // even if WKWebView reports an unexpected pointer type.
        let enableTouchControls = WKUserScript(
            source: """
            (function () {
              var arm = function () {
                if (document.body) {
                  document.body.classList.add('touch-mode');
                }
              };
              arm();
              document.addEventListener('DOMContentLoaded', arm);
              window.addEventListener('load', arm);
            })();
            """,
            injectionTime: .atDocumentEnd,
            forMainFrameOnly: true
        )
        configuration.userContentController.addUserScript(enableTouchControls)

        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.navigationDelegate = context.coordinator
        webView.isOpaque = false
        webView.backgroundColor = .systemBackground
        webView.scrollView.backgroundColor = .systemBackground

        // Stop the page rubber-banding or zooming while a thumb is dragging the
        // joystick.
        webView.scrollView.bounces = false
        webView.scrollView.alwaysBounceVertical = false
        webView.scrollView.alwaysBounceHorizontal = false
        webView.scrollView.contentInsetAdjustmentBehavior = .never
        webView.scrollView.maximumZoomScale = 1
        webView.scrollView.minimumZoomScale = 1
        webView.scrollView.delegate = context.coordinator
        webView.allowsBackForwardNavigationGestures = false

        if #available(iOS 16.4, *) {
            // Lets you attach Safari Web Inspector from a Mac while debugging.
            webView.isInspectable = true
        }

        load(into: webView)
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {
        // The game is a static bundled page; nothing to push on SwiftUI updates.
    }

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    private func load(into webView: WKWebView) {
        guard let url = Bundle.main.url(forResource: "index", withExtension: "html") else {
            let message = "index.html is missing from the app bundle."
            webView.loadHTMLString("<h2 style=\"font-family:-apple-system\">\(message)</h2>", baseURL: nil)
            return
        }
        webView.loadFileURL(url, allowingReadAccessTo: url.deletingLastPathComponent())
    }

    final class Coordinator: NSObject, WKNavigationDelegate, UIScrollViewDelegate {
        // Returning nil disables pinch-to-zoom entirely.
        func viewForZooming(in scrollView: UIScrollView) -> UIView? {
            nil
        }

        // Keep every link inside the app; the game has none today, but this
        // stops a stray tap from navigating away from the match.
        func webView(
            _ webView: WKWebView,
            decidePolicyFor navigationAction: WKNavigationAction,
            decisionHandler: @escaping (WKNavigationActionPolicy) -> Void
        ) {
            if navigationAction.navigationType == .linkActivated,
               let url = navigationAction.request.url,
               url.scheme == "http" || url.scheme == "https" {
                UIApplication.shared.open(url)
                decisionHandler(.cancel)
                return
            }
            decisionHandler(.allow)
        }
    }
}

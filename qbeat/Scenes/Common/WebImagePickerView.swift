//
//  WebImagePickerView.swift
//  qbeat
//

import SwiftUI
import WebKit
import Combine

/// A reusable sheet that opens DuckDuckGo Images in a WKWebView and lets the user
/// tap an image to select it. A "Use This Photo" toolbar button confirms the selection.
struct WebImagePickerView: View {
    let searchQuery: String
    let onImageSelected: (Data) -> Void

    @Environment(\.dismiss) private var dismiss

    @StateObject private var coordinator = WebImageCoordinator()

    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottom) {
                WebImageWebView(
                    searchQuery: searchQuery,
                    coordinator: coordinator
                )
                .ignoresSafeArea(edges: .bottom)

                if coordinator.isLoading {
                    ProgressView()
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background(Color(.systemBackground).opacity(0.4))
                }
            }
            .navigationTitle("Search Image")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") { dismiss() }
                }

                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Use This Photo") {
                        guard let data = coordinator.selectedImageData else { return }
                        onImageSelected(data)
                        dismiss()
                    }
                    .fontWeight(.semibold)
                    .disabled(coordinator.selectedImageData == nil)
                }
            }
        }
    }
}

// MARK: - Coordinator (ObservableObject shared between SwiftUI and UIKit)

@MainActor
final class WebImageCoordinator: ObservableObject {
    @Published var selectedImageData: Data?
    @Published var isLoading = false

    func downloadImage(from src: String) {
        isLoading = true
        selectedImageData = nil

        Task {
            let data = await Self.fetchImageData(from: src)
            self.selectedImageData = data
            self.isLoading = false
        }
    }

    private static func fetchImageData(from src: String) async -> Data? {
        // Handle base64 data URIs (e.g. "data:image/jpeg;base64,...")
        if src.hasPrefix("data:") {
            return decodeDataURI(src)
        }

        guard let url = URL(string: src) else { return nil }

        guard let (data, response) = try? await URLSession.shared.data(from: url),
              let http = response as? HTTPURLResponse,
              http.statusCode == 200,
              !data.isEmpty
        else { return nil }

        // Validate it's actually an image and compress to JPEG
        guard let image = UIImage(data: data) else { return nil }
        return image.jpegData(compressionQuality: 0.85)
    }

    private static func decodeDataURI(_ uri: String) -> Data? {
        // Format: data:[<mediatype>][;base64],<data>
        guard let commaIndex = uri.firstIndex(of: ",") else { return nil }
        let base64String = String(uri[uri.index(after: commaIndex)...])
        guard let data = Data(base64Encoded: base64String, options: .ignoreUnknownCharacters),
              let image = UIImage(data: data)
        else { return nil }
        return image.jpegData(compressionQuality: 0.85)
    }
}

// MARK: - Injected JavaScript

/// JavaScript injected into every loaded page.
/// - Adds tap handlers to all `<img>` elements.
/// - On tap: highlights the image with a blue border and sends its `src` to native.
/// - Uses a MutationObserver to handle dynamically loaded images.
private let imagePickerJS = """
(function() {
    if (window.__qbeatImagePickerInstalled) return;
    window.__qbeatImagePickerInstalled = true;

    var selectedEl = null;
    var minSize = 40;

    function handleImageTap(e) {
        e.preventDefault();
        e.stopPropagation();

        var img = e.currentTarget;
        if (img.naturalWidth < minSize && img.naturalHeight < minSize) return;

        // Remove previous selection
        if (selectedEl) {
            selectedEl.style.outline = '';
            selectedEl.style.outlineOffset = '';
            selectedEl.style.opacity = '';
        }

        // Highlight new selection
        img.style.outline = '4px solid #007AFF';
        img.style.outlineOffset = '2px';
        selectedEl = img;

        // Try to get the highest-res src available
        var src = img.getAttribute('data-src')
            || img.getAttribute('data-srcset')
            || img.currentSrc
            || img.src;

        // If the image is wrapped in a link to a larger version, prefer that
        var parent = img.parentElement;
        if (parent && parent.tagName === 'A') {
            var href = parent.href;
            if (href && /\\.(jpg|jpeg|png|webp)/i.test(href)) {
                src = href;
            }
        }

        window.webkit.messageHandlers.imageTapped.postMessage(src);
    }

    function attachHandlers(root) {
        var images = (root || document).querySelectorAll('img');
        images.forEach(function(img) {
            if (img.__qbeatBound) return;
            img.__qbeatBound = true;
            img.addEventListener('click', handleImageTap, true);
            img.style.cursor = 'pointer';
        });
    }

    // Initial scan
    attachHandlers();

    // Watch for dynamically added images
    var observer = new MutationObserver(function(mutations) {
        attachHandlers();
    });
    observer.observe(document.body, { childList: true, subtree: true });
})();
""";

// MARK: - UIViewRepresentable wrapping WKWebView

private struct WebImageWebView: UIViewRepresentable {
    let searchQuery: String
    let coordinator: WebImageCoordinator

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()

        // Inject image-selection JavaScript at document end on every page
        let script = WKUserScript(
            source: imagePickerJS,
            injectionTime: .atDocumentEnd,
            forMainFrameOnly: false
        )
        config.userContentController.addUserScript(script)

        // Use a weak wrapper to avoid the retain cycle between
        // WKUserContentController and the message handler.
        let handler = WeakScriptMessageHandler(delegate: context.coordinator)
        config.userContentController.add(handler, name: "imageTapped")

        let webView = WKWebView(frame: .zero, configuration: config)
        webView.allowsBackForwardNavigationGestures = true
        webView.navigationDelegate = context.coordinator

        // Load DuckDuckGo Image search
        let encoded = searchQuery.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? searchQuery
        if let url = URL(string: "https://duckduckgo.com/?q=\(encoded)&iax=images&ia=images") {
            webView.load(URLRequest(url: url))
        }

        return webView
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {}

    func makeCoordinator() -> WebViewDelegate {
        WebViewDelegate(imageCoordinator: coordinator)
    }
}

// MARK: - Weak Script Message Handler

/// Breaks the retain cycle between `WKUserContentController` and the real handler.
private final class WeakScriptMessageHandler: NSObject, WKScriptMessageHandler {
    weak var delegate: WKScriptMessageHandler?

    init(delegate: WKScriptMessageHandler) {
        self.delegate = delegate
    }

    func userContentController(
        _ userContentController: WKUserContentController,
        didReceive message: WKScriptMessage
    ) {
        delegate?.userContentController(userContentController, didReceive: message)
    }
}

// MARK: - WKWebView Delegate

final class WebViewDelegate: NSObject, WKNavigationDelegate, WKScriptMessageHandler {
    let imageCoordinator: WebImageCoordinator

    init(imageCoordinator: WebImageCoordinator) {
        self.imageCoordinator = imageCoordinator
    }

    // Re-inject JS after each navigation (covers SPA-style page transitions)
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        webView.evaluateJavaScript(imagePickerJS, completionHandler: nil)
    }

    // MARK: - WKScriptMessageHandler

    @MainActor
    func userContentController(
        _ userContentController: WKUserContentController,
        didReceive message: WKScriptMessage
    ) {
        guard message.name == "imageTapped",
              let src = message.body as? String,
              !src.isEmpty
        else { return }

        imageCoordinator.downloadImage(from: src)
    }
}

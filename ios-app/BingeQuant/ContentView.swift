import SwiftUI
import WebKit
import UIKit

// 斌哥量化监控工具 iOS 壳：WKWebView 加载 Muse 手机版公开链接（与手机版同一套代码）
// 手机版更新后需在 Muse 点 Sync updates，APP 打开即最新，不用重新打包。
let kHomeURL = URL(string: "https://muse.ai/s/zhuan-zhai-yi-jia-jian-kong-gong-ju-dv7bxgo1xzmlh/i4ktQ5YO7sk8rA_61GvFuVGBkpCgPfbB7pxH0zHmNHA")!

struct ContentView: View {
    var body: some View {
        WebView(url: kHomeURL)
            .ignoresSafeArea(.container, edges: [.bottom])
            .background(Color(red: 0.04, green: 0.05, blue: 0.12))
    }
}

struct WebView: UIViewRepresentable {
    let url: URL
    func makeCoordinator() -> Coordinator { Coordinator() }
    func makeUIView(context: Context) -> WKWebView {
        let cfg = WKWebViewConfiguration()
        cfg.websiteDataStore = .default()          // localStorage/cookie 持久（试用/授权/自选）
        cfg.allowsInlineMediaPlayback = true
        cfg.mediaTypesRequiringUserActionForPlayback = []
        cfg.allowsAirPlayForMediaPlayback = true
        cfg.preferences.javaScriptCanOpenWindowsAutomatically = true
        let wv = WKWebView(frame: .zero, configuration: cfg)
        wv.navigationDelegate = context.coordinator
        wv.uiDelegate = context.coordinator
        wv.allowsBackForwardNavigationGestures = true
        wv.scrollView.contentInsetAdjustmentBehavior = .never
        wv.isOpaque = false
        wv.backgroundColor = UIColor(red: 0.04, green: 0.05, blue: 0.12, alpha: 1)
        wv.customUserAgent = (wv.value(forKey: "userAgent") as? String ?? "") + " BingeQuantApp/1.1"
        var req = URLRequest(url: url)
        req.cachePolicy = .reloadRevalidatingCacheData
        wv.load(req)
        context.coordinator.webView = wv
        return wv
    }
    func updateUIView(_ uiView: WKWebView, context: Context) {}

    final class Coordinator: NSObject, WKNavigationDelegate, WKUIDelegate {
        weak var webView: WKWebView?

        // 外链（微信 weixin://、电话、短信、支付宝等）跳系统打开，不在壳里白屏
        func webView(_ webView: WKWebView,
                     decidePolicyFor navigationAction: WKNavigationAction,
                     decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
            guard let u = navigationAction.request.url else { decisionHandler(.allow); return }
            let scheme = (u.scheme ?? "").lowercased()
            if ["http", "https", "about", "blob", "data", "javascript"].contains(scheme) {
                decisionHandler(.allow); return
            }
            UIApplication.shared.open(u, options: [:], completionHandler: nil)
            decisionHandler(.cancel)
        }

        // target=_blank 新窗口在当前页打开
        func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration,
                     for navigationAction: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
            if navigationAction.targetFrame == nil, let u = navigationAction.request.url {
                let scheme = (u.scheme ?? "").lowercased()
                if scheme == "http" || scheme == "https" { webView.load(URLRequest(url: u)) }
                else { UIApplication.shared.open(u, options: [:], completionHandler: nil) }
            }
            return nil
        }

        // JS alert / confirm / prompt（网页里用到的弹窗）
        private func topVC() -> UIViewController? {
            UIApplication.shared.connectedScenes
                .compactMap { $0 as? UIWindowScene }
                .flatMap { $0.windows }
                .first { $0.isKeyWindow }?.rootViewController
        }
        func webView(_ webView: WKWebView, runJavaScriptAlertPanelWithMessage message: String,
                     initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping () -> Void) {
            let a = UIAlertController(title: nil, message: message, preferredStyle: .alert)
            a.addAction(UIAlertAction(title: "知道了", style: .default) { _ in completionHandler() })
            topVC()?.present(a, animated: true) ?? completionHandler()
        }
        func webView(_ webView: WKWebView, runJavaScriptConfirmPanelWithMessage message: String,
                     initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping (Bool) -> Void) {
            let a = UIAlertController(title: nil, message: message, preferredStyle: .alert)
            a.addAction(UIAlertAction(title: "取消", style: .cancel) { _ in completionHandler(false) })
            a.addAction(UIAlertAction(title: "确定", style: .default) { _ in completionHandler(true) })
            topVC()?.present(a, animated: true) ?? completionHandler(false)
        }
        func webView(_ webView: WKWebView, runJavaScriptTextInputPanelWithPrompt prompt: String,
                     defaultText: String?, initiatedByFrame frame: WKFrameInfo,
                     completionHandler: @escaping (String?) -> Void) {
            let a = UIAlertController(title: nil, message: prompt, preferredStyle: .alert)
            a.addTextField { $0.text = defaultText }
            a.addAction(UIAlertAction(title: "取消", style: .cancel) { _ in completionHandler(nil) })
            a.addAction(UIAlertAction(title: "确定", style: .default) { _ in completionHandler(a.textFields?.first?.text) })
            topVC()?.present(a, animated: true) ?? completionHandler(nil)
        }

        // 加载失败自动重试一次（网络抖动）
        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
            DispatchQueue.main.asyncAfter(deadline: .now() + 2) { [weak webView] in
                webView?.load(URLRequest(url: kHomeURL))
            }
        }
    }
}

//
//  InstantWebViewApp.swift
//  InstantWebViewApp
//
//  Created by Dmitrii Makarkin on 23.11.2025.
//

import SwiftUI
import WebKit
import Combine

// MARK: - Configuration
// 🔧 CHANGE THIS URL TO YOUR WEB APP'S ADDRESS
let WEB_APP_URL = "https://example.com"

// ⚙️ CACHING STRATEGY
enum CacheStrategy {
    case alwaysFresh              // Always load from server (no cache)
    case sessionCache             // Session cache (15 minutes)
    case staleWhileRevalidate     // Show from cache + refresh in background
    case revalidateOnClose        // Revalidate cache when BottomSheet closes
}

// 🎯 CHOOSE A STRATEGY:
let CACHE_STRATEGY: CacheStrategy = .staleWhileRevalidate
let CACHE_DURATION_MINUTES = 15  // Cache lifetime in minutes

// MARK: - Main App
@main
struct InstantWebViewApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}

// MARK: - Main Screen
struct ContentView: View {
    @StateObject private var webViewManager = WebViewManager()
    @State private var showBottomSheet = false
    @State private var showLogoutAlert = false
    
    var body: some View {
        ZStack {
            VStack(spacing: 20) {
                Text("Performant WebView Demo")
                    .font(.largeTitle)
                    .fontWeight(.bold)
                
                Text("WebView preloaded in background")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                
                // Loading status
                if webViewManager.isLoading {
                    ProgressView("Preloading...")
                        .padding()
                } else {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(.green)
                        .font(.title)
                    Text("Ready!")
                        .foregroundColor(.green)
                }
                
                // Cache and strategy information
                VStack(spacing: 8) {
                    Text(getStrategyDescription())
                        .font(.caption)
                        .foregroundColor(.blue)
                        .multilineTextAlignment(.center)
                    
                    if let cacheInfo = webViewManager.cacheInfo {
                        Text(cacheInfo)
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    
                    // Background refresh indicator
                    if webViewManager.isBackgroundRefreshing {
                        HStack(spacing: 6) {
                            ProgressView()
                                .scaleEffect(0.7)
                            Text("Refreshing in background...")
                                .font(.caption2)
                                .foregroundColor(.orange)
                        }
                        .padding(.top, 4)
                    }
                }
                .padding(.top, 10)
                
                // Button to open web app
                Button(action: {
                    showBottomSheet = true
                }) {
                    HStack {
                        Image(systemName: "globe")
                        Text("Open Web App")
                    }
                    .font(.headline)
                    .foregroundColor(.white)
                    .padding()
                    .frame(maxWidth: .infinity)
                    .background(Color.blue)
                    .cornerRadius(12)
                }
                .padding(.horizontal, 40)
                .padding(.top, 20)
                .disabled(webViewManager.isLoading)
                
                // Logout button
                Button(action: {
                    showLogoutAlert = true
                }) {
                    HStack {
                        Image(systemName: "arrow.right.square")
                        Text("Logout (clear cache)")
                    }
                    .font(.headline)
                    .foregroundColor(.white)
                    .padding()
                    .frame(maxWidth: .infinity)
                    .background(Color.red)
                    .cornerRadius(12)
                }
                .padding(.horizontal, 40)
                .padding(.top, 10)
                
                // Force refresh button
                Button(action: {
                    webViewManager.forceRefresh()
                }) {
                    HStack {
                        Image(systemName: "arrow.clockwise")
                        Text("Force Refresh")
                    }
                    .font(.subheadline)
                    .foregroundColor(.blue)
                    .padding()
                }
            }
            .padding()
        }
        .sheet(isPresented: $showBottomSheet) {
            // onDismiss - called when the sheet is dismissed
            BottomSheetWebView(webViewManager: webViewManager)
                .onDisappear {
                    // When the sheet is closed, revalidate cache in background (for revalidateOnClose)
                    webViewManager.onBottomSheetClosed()
                }
        }
        .alert("Log out?", isPresented: $showLogoutAlert) {
            Button("Cancel", role: .cancel) { }
            Button("Log out", role: .destructive) {
                webViewManager.logout()
            }
        } message: {
            Text("All cached data will be removed and the page will reload.")
        }
    }
    
    // Description of the current caching strategy
    private func getStrategyDescription() -> String {
        switch CACHE_STRATEGY {
        case .alwaysFresh:
            return "Mode: Always fresh data"
        case .sessionCache:
            return "Mode: Cache for \(CACHE_DURATION_MINUTES) minutes"
        case .staleWhileRevalidate:
            return "Mode: Stale-While-Revalidate\\n(instant from cache + background refresh)"
        case .revalidateOnClose:
            return "Mode: Revalidate on close\\n(cache refreshes after closing)"
        }
    }
}

// MARK: - Bottom Sheet with WebView
struct BottomSheetWebView: View {
    @ObservedObject var webViewManager: WebViewManager
    @Environment(\.dismiss) var dismiss
    @State private var canGoBack = false
    @State private var canGoForward = false
    
    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                // Loading progress bar
                if webViewManager.isLoading {
                    ProgressView(value: webViewManager.loadingProgress)
                        .progressViewStyle(LinearProgressViewStyle())
                }
                
                // Background refresh indicator
                if webViewManager.isBackgroundRefreshing {
                    HStack(spacing: 8) {
                        ProgressView()
                            .scaleEffect(0.7)
                        Text("Refreshing in background...")
                            .font(.caption)
                            .foregroundColor(.orange)
                    }
                    .padding(.vertical, 4)
                    .frame(maxWidth: .infinity)
                    .background(Color.orange.opacity(0.1))
                }
                
                // WebView
                WebViewContainer(webViewManager: webViewManager)
                    .onChange(of: webViewManager.webView) { _ in
                        updateNavigationState()
                    }
                
                // Navigation controls
                HStack(spacing: 30) {
                    Button(action: {
                        webViewManager.webView?.goBack()
                    }) {
                        Image(systemName: "chevron.left")
                            .font(.title2)
                    }
                    .disabled(!canGoBack)
                    
                    Button(action: {
                        webViewManager.webView?.goForward()
                    }) {
                        Image(systemName: "chevron.right")
                            .font(.title2)
                    }
                    .disabled(!canGoForward)
                    
                    Spacer()
                    
                    Button(action: {
                        webViewManager.webView?.reload()
                    }) {
                        Image(systemName: "arrow.clockwise")
                            .font(.title2)
                    }
                }
                .padding()
                .background(Color(UIColor.systemBackground))
            }
            .navigationTitle("Web App")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Ready") {
                        dismiss()
                    }
                }
            }
        }
        .onAppear {
            updateNavigationState()
            // On sheet appear: start stale-while-revalidate if needed
            webViewManager.onBottomSheetOpened()
        }
    }
    
    private func updateNavigationState() {
        canGoBack = webViewManager.webView?.canGoBack ?? false
        canGoForward = webViewManager.webView?.canGoForward ?? false
    }
}

// MARK: - WebView Container
struct WebViewContainer: UIViewRepresentable {
    @ObservedObject var webViewManager: WebViewManager
    
    func makeUIView(context: Context) -> WKWebView {
        return webViewManager.webView ?? WKWebView()
    }
    
    func updateUIView(_ uiView: WKWebView, context: Context) {
        // Managed via WebViewManager
    }
}

// MARK: - WebViewManager with smart caching
class WebViewManager: NSObject, ObservableObject {
    @Published var webView: WKWebView?
    @Published var isLoading = true
    @Published var loadingProgress: Double = 0
    @Published var cacheInfo: String?
    @Published var isBackgroundRefreshing = false  // Background refresh flag
    
    private var lastLoadTime: Date?
    private var progressObserver: NSKeyValueObservation?
    private var cacheExpirationTimer: Timer?
    
    // For stale-while-revalidate: hidden WebView for background loading
    private var backgroundWebView: WKWebView?
    private var isBottomSheetOpen = false
    
    override init() {
        super.init()
        setupWebView()
        preloadContent()
        startCacheExpirationTimer()
    }
    
    // Setup main WebView
    private func setupWebView() {
        let config = WKWebViewConfiguration()
        config.processPool = WKProcessPool()
        config.preferences.javaScriptEnabled = true
        config.preferences.javaScriptCanOpenWindowsAutomatically = false
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []
        config.suppressesIncrementalRendering = false
        
        let dataStore = WKWebsiteDataStore.default()
        config.websiteDataStore = dataStore
        
        webView = WKWebView(frame: .zero, configuration: config)
        webView?.navigationDelegate = self
        webView?.allowsBackForwardNavigationGestures = true
        
        progressObserver = webView?.observe(\.estimatedProgress, options: .new) { [weak self] _, change in
            DispatchQueue.main.async {
                self?.loadingProgress = change.newValue ?? 0
            }
        }
    }
    
    // Preload content at app launch
    private func preloadContent() {
        loadContent(forced: false, isInitialLoad: true)
    }
    
    // Main content loading method
    private func loadContent(forced: Bool, isInitialLoad: Bool = false) {
        guard let url = URL(string: WEB_APP_URL) else {
            print("❌ Invalid URL: \(WEB_APP_URL)")
            isLoading = false
            return
        }
        
        var request = URLRequest(url: url)
        
        // Select cache policy depending on strategy
        switch CACHE_STRATEGY {
        case .alwaysFresh:
            // Always from server
            request.cachePolicy = .reloadIgnoringLocalCacheData
            print("🔄 Loading from server (no cache)")
            
        case .sessionCache:
            // Cache with lifetime checking
            if forced {
                request.cachePolicy = .reloadIgnoringLocalCacheData
            } else if shouldUseCachedVersion() {
                request.cachePolicy = .returnCacheDataElseLoad
                print("✅ Loaded from cache")
            } else {
                request.cachePolicy = .reloadIgnoringLocalCacheData
                print("🔄 Cache expired - loading from server")
            }
            
        case .staleWhileRevalidate:
            // Always use cache if present (fast)
            // Background refresh is triggered separately
            if forced {
                request.cachePolicy = .reloadIgnoringLocalCacheData
                print("🔄 Forced load from server")
            } else {
                request.cachePolicy = .returnCacheDataElseLoad
                print("⚡ Loading from cache (SWR)")
            }
            
        case .revalidateOnClose:
            // On open: use cache, revalidate on close
            if forced {
                request.cachePolicy = .reloadIgnoringLocalCacheData
            } else {
                request.cachePolicy = .returnCacheDataElseLoad
                print("✅ Loaded from cache (will refresh on close)")
            }
        }
        
        webView?.customUserAgent = "Mozilla/5.0 (iPhone; CPU iPhone OS 16_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/16.0 Mobile/15E148 Safari/604.1"
        webView?.load(request)
        
        // Update lastLoadTime only on forced loads
        // For SWR, lastLoadTime is updated in finishBackgroundRevalidation
        if forced {
            lastLoadTime = Date()
            print("📅 lastLoadTime set (forced refresh): \(lastLoadTime!)")
        }
        
        updateCacheInfo()
    }
    
    // Check whether cached version is still valid
    private func shouldUseCachedVersion() -> Bool {
        guard let lastLoad = lastLoadTime else {
            return false
        }
        
        let now = Date()
        let timeElapsed = now.timeIntervalSince(lastLoad)
        let cacheLifetime = TimeInterval(CACHE_DURATION_MINUTES * 60)
        
        return timeElapsed < cacheLifetime
    }
    
    // Update cache information
    private func updateCacheInfo() {
        switch CACHE_STRATEGY {
        case .alwaysFresh:
            cacheInfo = "Cache disabled"
            
        case .sessionCache:
            guard let lastLoad = lastLoadTime else {
                cacheInfo = "Cache: not loaded"
                return
            }
            
            let now = Date()
            let timeElapsed = now.timeIntervalSince(lastLoad)
            let minutesElapsed = Int(timeElapsed / 60)
            let minutesRemaining = CACHE_DURATION_MINUTES - minutesElapsed
            
            if minutesRemaining > 0 {
                cacheInfo = "Cache valid for another \(minutesRemaining) min"
            } else {
                cacheInfo = "Cache expired"
            }
            
        case .staleWhileRevalidate:
            if let lastLoad = lastLoadTime {
                let formatter = DateFormatter()
                formatter.timeStyle = .short
                cacheInfo = "Last updated: \(formatter.string(from: lastLoad))"
            } else {
                cacheInfo = "Loading..."
            }
            
        case .revalidateOnClose:
            if let lastLoad = lastLoadTime {
                let formatter = DateFormatter()
                formatter.timeStyle = .short
                cacheInfo = "Cache from: \(formatter.string(from: lastLoad))"
            } else {
                cacheInfo = "Cache empty"
            }
        }
    }
    
    // Timer to refresh cache information
    private func startCacheExpirationTimer() {
        cacheExpirationTimer = Timer.scheduledTimer(withTimeInterval: 60, repeats: true) { [weak self] _ in
            DispatchQueue.main.async {
                self?.updateCacheInfo()
            }
        }
    }
    
    // MARK: - Stale-While-Revalidate Logic
    
    // Create hidden WebView for background loading
    private func setupBackgroundWebView() {
        guard backgroundWebView == nil else { return }
        
        let config = WKWebViewConfiguration()
        config.processPool = webView?.configuration.processPool ?? WKProcessPool()
        config.preferences.javaScriptEnabled = true
        config.websiteDataStore = WKWebsiteDataStore.default()
        
        backgroundWebView = WKWebView(frame: .zero, configuration: config)
        backgroundWebView?.navigationDelegate = self
        
        print("🔧 Created background WebView for revalidation")
    }
    
    // Background revalidation for stale-while-revalidate
    private func startBackgroundRevalidation() {
        guard CACHE_STRATEGY == .staleWhileRevalidate else { return }
        guard !isBackgroundRefreshing else {
            print("⏳ Background revalidation already in progress")
            return
        }
        
        // Check whether update is needed
        if shouldUseCachedVersion() && lastLoadTime != nil {
            print("✅ Cache is fresh, background revalidation not required")
            return
        }
        
        setupBackgroundWebView()
        
        guard let url = URL(string: WEB_APP_URL),
              let bgWebView = backgroundWebView else { return }
        
        isBackgroundRefreshing = true
        print("🔄 Started background revalidation (SWR)")
        
        var request = URLRequest(url: url)
        request.cachePolicy = .reloadIgnoringLocalCacheData
        
        bgWebView.customUserAgent = "Mozilla/5.0 (iPhone; CPU iPhone OS 16_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/16.0 Mobile/15E148 Safari/604.1"
        bgWebView.load(request)
    }
    
    // Finish background revalidation
    private func finishBackgroundRevalidation(success: Bool) {
        guard isBackgroundRefreshing else { return }
        
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            
            self.isBackgroundRefreshing = false
            
            if success {
                print("✅ Background revalidation completed successfully")
                // IMPORTANT: Update the last load time
                self.lastLoadTime = Date()
                self.updateCacheInfo()
                
                print("📅 lastLoadTime updated: \(self.lastLoadTime!)")
                
                // If the user is still viewing the page, we may notify them
                // or silently refresh depending on UX requirements
            } else {
                print("⚠️ Background revalidation failed")
            }
            
            // Clean up background WebView
            self.backgroundWebView?.stopLoading()
            self.backgroundWebView = nil
        }
    }
    
    // MARK: - Public methods (lifecycle callbacks)
    
    // Called when BottomSheet is opened
    func onBottomSheetOpened() {
        isBottomSheetOpen = true
        
        if CACHE_STRATEGY == .staleWhileRevalidate {
            // Start background revalidation after a short delay
            // so the user first sees cached content
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
                self?.startBackgroundRevalidation()
            }
        }
    }
    
    // Called when BottomSheet is closed
    func onBottomSheetClosed() {
        isBottomSheetOpen = false
        
        if CACHE_STRATEGY == .revalidateOnClose {
            // Revalidate cache in background for next opening
            print("🔄 BottomSheet closed - revalidating cache in background")
            startBackgroundRevalidation()
        }
    }
    
    // Force refresh
    func forceRefresh() {
        print("🔄 Forcing refresh...")
        isBackgroundRefreshing = false
        backgroundWebView?.stopLoading()
        backgroundWebView = nil
        loadContent(forced: true)
    }
    
    // Logout - full cleanup
    func logout() {
        print("🚪 Logout - clearing all data...")
        
        isBackgroundRefreshing = false
        backgroundWebView?.stopLoading()
        backgroundWebView = nil
        
        let dataStore = WKWebsiteDataStore.default()
        let dataTypes = WKWebsiteDataStore.allWebsiteDataTypes()
        
        dataStore.removeData(ofTypes: dataTypes, modifiedSince: Date(timeIntervalSince1970: 0)) { [weak self] in
            DispatchQueue.main.async {
                print("✅ Cache fully cleared")
                self?.lastLoadTime = nil
                self?.loadContent(forced: true)
            }
        }
    }
    
    deinit {
        progressObserver?.invalidate()
        cacheExpirationTimer?.invalidate()
        backgroundWebView?.stopLoading()
        backgroundWebView = nil
    }
}

// MARK: - WKNavigationDelegate
extension WebViewManager: WKNavigationDelegate {
    func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
        // Check whether this is the main or the background WebView
        if webView == self.webView {
            DispatchQueue.main.async {
                self.isLoading = true
            }
        }
    }
    
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        DispatchQueue.main.async {
            // Main WebView finished loading
            if webView == self.webView {
                self.isLoading = false
                self.loadingProgress = 1.0
                
                // Update lastLoadTime for initial and forced loads
                // For SWR, lastLoadTime is updated in finishBackgroundRevalidation
                if CACHE_STRATEGY != .staleWhileRevalidate || self.lastLoadTime == nil {
                    self.lastLoadTime = Date()
                    print("📅 Main WebView loaded, lastLoadTime: \(self.lastLoadTime!)")
                }

                self.updateCacheInfo()
                print("✅ Main page loaded")
            }
            // Background WebView finished loading
            else if webView == self.backgroundWebView {
                self.finishBackgroundRevalidation(success: true)
            }
        }
    }
    
    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        DispatchQueue.main.async {
                if webView == self.webView {
                self.isLoading = false
                print("❌ Load error: \(error.localizedDescription)")
            } else if webView == self.backgroundWebView {
                self.finishBackgroundRevalidation(success: false)
            }
        }
    }
    
    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        DispatchQueue.main.async {
                if webView == self.webView {
                self.isLoading = false
                print("❌ Preload error: \(error.localizedDescription)")
            } else if webView == self.backgroundWebView {
                self.finishBackgroundRevalidation(success: false)
            }
        }
    }
}

/*
 Advanced Caching Strategies

 Four strategies (configured at the top of the file):

 1) .alwaysFresh - NO CACHE
    - Always loads from server
    - Slower, but always fresh
    - Use for: development, highly dynamic content

 2) .sessionCache - SESSION CACHE
    - Cache lives for N minutes
    - After expiration, loads from server
    - Use for: balance between speed and freshness

 3) .staleWhileRevalidate - STALE-WHILE-REVALIDATE ⭐
    - Instantly shows from cache
    - Refreshes a new version in background
    - Once ready, cache is updated for next time
    - Best UX: fast + fresh
    - Similar to HTTP header: Cache-Control: stale-while-revalidate

 4) .revalidateOnClose - REVALIDATE ON CLOSE
    - On open: instant from cache
    - On close: background cache refresh
    - Next open: fresh cache
    - Use for: resource savings without interrupting the user

 Recommendations:

 Development:
 let CACHE_STRATEGY = .alwaysFresh

 Production (best UX):
 let CACHE_STRATEGY = .staleWhileRevalidate

 Production (resource saving):
 let CACHE_STRATEGY = .revalidateOnClose

 SWR lifecycle example:
 - First load from server
 - Later open shows cached page immediately and triggers background refresh
 - After background refresh completes, cache is updated for next open

 Revalidate-on-close lifecycle example:
 - First load from server
 - Open shows cached page instantly
 - On close, background refresh occurs
 - Next open shows updated cache

 Technical details:
 - Use two WKWebView instances: visible (main) + hidden (background)
 - Background WebView loads fresh content into the shared dataStore
 - Main WebView reads from updated cache on next load

 Important:
 WebView cannot hot-swap content while the user is viewing it.
 Therefore updates apply either on next open (SWR)
 or via an explicit refresh UI action after background load.
*/
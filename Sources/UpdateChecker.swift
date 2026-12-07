import Foundation

/// Looks for a newer release on GitHub. It only notifies: builds are ad-hoc signed, so the app
/// doesn't replace itself; "Download" opens the release page.
final class UpdateChecker: ObservableObject {
    struct Release: Equatable {
        let version: String
        let url: URL
    }

    @Published private(set) var available: Release?
    @Published private(set) var checking = false
    @Published private(set) var lastResult: String?

    private static let endpoint = URL(string: "https://api.github.com/repos/amarsakore/BudsControl/releases/latest")!
    private var timer: Timer?

    static var currentVersion: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0"
    }

    /// Checks at launch and then every 24 h, while automatic checks are on.
    func startAutomaticChecks(enabled: @escaping () -> Bool) {
        timer?.invalidate()
        let t = Timer(timeInterval: 24 * 3600, repeats: true) { [weak self] _ in
            if enabled() { self?.check() }
        }
        RunLoop.main.add(t, forMode: .common)
        timer = t
        if enabled() { check() }
    }

    func check() {
        guard !checking else { return }
        checking = true
        var request = URLRequest(url: Self.endpoint, timeoutInterval: 15)
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        URLSession.shared.dataTask(with: request) { [weak self] data, _, error in
            var release: Release?
            var message: String
            if let data, let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let tag = json["tag_name"] as? String,
               let page = (json["html_url"] as? String).flatMap(URL.init(string:)) {
                let version = tag.hasPrefix("v") ? String(tag.dropFirst()) : tag
                if Self.isNewer(version, than: Self.currentVersion) {
                    release = Release(version: version, url: page)
                    message = "Version \(version) is available."
                } else {
                    message = "You're up to date (\(Self.currentVersion))."
                }
            } else {
                message = "Couldn't check for updates" + (error.map { ": \($0.localizedDescription)" } ?? ".")
            }
            DispatchQueue.main.async {
                self?.available = release
                self?.lastResult = message
                self?.checking = false
            }
        }.resume()
    }

    static func isNewer(_ a: String, than b: String) -> Bool {
        let x = a.split(separator: ".").map { Int($0) ?? 0 }, y = b.split(separator: ".").map { Int($0) ?? 0 }
        for i in 0..<max(x.count, y.count) {
            let l = i < x.count ? x[i] : 0, r = i < y.count ? y[i] : 0
            if l != r { return l > r }
        }
        return false
    }
}

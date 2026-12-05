import Foundation

/// Reads and writes PendingShare data to the App Group shared container.
/// Compiled into both the main app target and the Share Extension target.
enum SharedContainerStore {
    /// The App Group this build talks to. Defaults to the upstream group,
    /// which only the original author's provisioning can grant. A re-signed
    /// build whose own profile carries a *different* group can point the app
    /// at it by setting `MinisAppGroupID` in Info.plist before signing —
    /// main app and Share Extension plists must carry the same value, and
    /// the FileProvider's `NSExtensionFileProviderDocumentGroup` must be set
    /// to match. Empty/absent keeps the upstream default (and the fallback
    /// below keeps the app launching when no group is granted at all).
    static let appGroupID: String = {
        if let override = Bundle.main.object(forInfoDictionaryKey: "MinisAppGroupID") as? String,
           !override.isEmpty {
            return override
        }
        return "group.com.openminis.app"
    }()

    private static let pendingShareKey = "pendingShare"

    static var sharedDefaults: UserDefaults? {
        UserDefaults(suiteName: appGroupID)
    }

    /// App Group container, or a private fallback directory when the current
    /// provisioning profile does not include the app group (e.g. re-signed /
    /// sideloaded builds, where `containerURL` returns nil). Added so the app
    /// can launch instead of crashing on a force-unwrapped nil container.
    static var containerOrFallback: URL {
        if let url = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroupID) {
            return url
        }
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let dir = base.appendingPathComponent("MinisAppGroupFallback", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    /// Directory in the shared container for transferring attachment files.
    static var sharedFileDirectory: URL? {
        FileManager.default
            .containerURL(forSecurityApplicationGroupIdentifier: appGroupID)?
            .appendingPathComponent("ShareExtension", isDirectory: true)
    }

    // MARK: - Write (called by Share Extension)

    static func savePendingShare(_ share: PendingShare) {
        guard let defaults = sharedDefaults else { return }
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        if let data = try? encoder.encode(share) {
            defaults.set(data, forKey: pendingShareKey)
            defaults.synchronize()
        }
    }

    // MARK: - Read & Consume (called by main app)

    static func loadPendingShare() -> PendingShare? {
        guard let defaults = sharedDefaults,
              let data = defaults.data(forKey: pendingShareKey) else { return nil }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try? decoder.decode(PendingShare.self, from: data)
    }

    static func clearPendingShare() {
        sharedDefaults?.removeObject(forKey: pendingShareKey)
        sharedDefaults?.synchronize()
    }

    /// Remove all files from the shared transfer directory.
    static func cleanSharedFiles() {
        guard let dir = sharedFileDirectory else { return }
        let fm = FileManager.default
        if let files = try? fm.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil) {
            for file in files {
                try? fm.removeItem(at: file)
            }
        }
    }
}

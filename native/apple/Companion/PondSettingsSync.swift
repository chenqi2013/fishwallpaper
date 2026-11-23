import Foundation
import Combine
import WatchConnectivity

/// Phone-owned preferences: latest context for eventual delivery, plus messages for live updates.
final class PondSettingsSync: NSObject, ObservableObject, WCSessionDelegate {
    static let shared = PondSettingsSync()
    @Published private(set) var settings: PondInteractionSettings
    private let cache: PondSettingsCache
    private let connection: WCSession?

    private override init() {
        let cache = PondSettingsCache()
        #if os(iOS)
        if let raw = UserDefaults.standard.string(forKey: "pondBackup"), let settings = PondInteractionSettings(webSave: raw) {
            cache.publish(settings)
        }
        #endif
        self.cache = cache
        settings = cache.latest?.settings ?? .init()
        connection = WCSession.isSupported() ? WCSession.default : nil
        super.init()
        connection?.delegate = self
    }

    func start() {
        guard let connection else { return }
        if connection.activationState == .activated { synchronize() }
        else { connection.activate() }
    }

    #if os(iOS)
    func updateFromPhone(_ raw: String) {
        guard let next = PondInteractionSettings(webSave: raw), cache.publish(next) else { return }
        settings = next
        broadcast()
    }
    #endif

    private var payload: [String: Any] {
        guard let update = cache.latest, let data = try? JSONEncoder().encode(update) else { return [:] }
        return ["type": "pond.settings.v1", "payload": data]
    }
    private func synchronize() {
        #if os(iOS)
        broadcast()
        #else
        if let connection { receive(connection.receivedApplicationContext) }
        requestLatest()
        #endif
    }
    private func broadcast() {
        #if os(iOS)
        guard let connection, connection.activationState == .activated,
              connection.isPaired, connection.isWatchAppInstalled, !payload.isEmpty else { return }
        let message = payload
        do { try connection.updateApplicationContext(message) }
        catch { NSLog("Watch settings context failed: %@", error.localizedDescription) }
        if connection.isReachable {
            connection.sendMessage(message, replyHandler: nil, errorHandler: { error in
                NSLog("Watch settings live delivery deferred: %@", error.localizedDescription)
            })
        }
        #endif
    }
    private func requestLatest() {
        #if os(watchOS)
        guard let connection, connection.activationState == .activated, connection.isReachable else { return }
        connection.sendMessage(["request": "pond.settings.v1"], replyHandler: { [weak self] message in
            self?.receive(message)
        }, errorHandler: { error in NSLog("Phone settings request deferred: %@", error.localizedDescription) })
        #endif
    }
    private func receive(_ message: [String: Any]) {
        #if os(watchOS)
        guard message["type"] as? String == "pond.settings.v1", let data = message["payload"] as? Data,
              let update = try? JSONDecoder().decode(PondSettingsUpdate.self, from: data) else { return }
        DispatchQueue.main.async { [weak self] in
            guard let self, self.cache.accept(update) else { return }
            self.settings = update.settings
        }
        #endif
    }

    func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {
        if let error { NSLog("Companion settings activation failed: %@", error.localizedDescription) }
        guard activationState == .activated else { return }
        DispatchQueue.main.async { [weak self] in self?.synchronize() }
    }
    func sessionReachabilityDidChange(_ session: WCSession) {
        DispatchQueue.main.async { [weak self] in self?.synchronize() }
    }
    func session(_ session: WCSession, didReceiveApplicationContext applicationContext: [String: Any]) {
        receive(applicationContext)
    }
    func session(_ session: WCSession, didReceiveMessage message: [String: Any]) { receive(message) }
    func session(_ session: WCSession, didReceiveMessage message: [String: Any], replyHandler: @escaping ([String: Any]) -> Void) {
        #if os(iOS)
        DispatchQueue.main.async { [weak self] in
            replyHandler(message["request"] as? String == "pond.settings.v1" ? self?.payload ?? [:] : [:])
        }
        #else
        receive(message); replyHandler([:])
        #endif
    }
    #if os(iOS)
    func sessionDidBecomeInactive(_ session: WCSession) {}
    func sessionDidDeactivate(_ session: WCSession) { session.activate() }
    func sessionWatchStateDidChange(_ session: WCSession) {
        DispatchQueue.main.async { [weak self] in self?.broadcast() }
    }
    #endif
}

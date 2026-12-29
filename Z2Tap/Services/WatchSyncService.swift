import Foundation
import WatchConnectivity
import Z2Core

final class WatchSyncService: NSObject, WCSessionDelegate {
    private var pending: Z2Settings?

    func activate() {
        guard WCSession.isSupported() else { return }
        WCSession.default.delegate = self
        WCSession.default.activate()
    }

    func push(_ settings: Z2Settings) {
        pending = settings
        guard WCSession.isSupported(), WCSession.default.activationState == .activated else { return }
        let payload = settings.toDictionary()
        try? WCSession.default.updateApplicationContext(payload)
        if WCSession.default.isReachable {
            WCSession.default.sendMessage(payload, replyHandler: nil, errorHandler: nil)
        }
    }

    func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {
        if activationState == .activated, let pending { push(pending) }
    }

    func sessionDidBecomeInactive(_ session: WCSession) {}
    func sessionDidDeactivate(_ session: WCSession) { session.activate() }
}

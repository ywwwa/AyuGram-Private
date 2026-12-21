import Foundation
import CryptoKit
import SwiftSignalKit
import TelegramCore
import AccountContext

// Older builds registered a Telegram web push subscription that pointed at the developer relay.
// Telegram keeps sending to it until it is unregistered. This rebuilds the exact subscription
// strings from the locally stored keys and unregisters them. Nothing is sent to the relay:
// its address is only part of the identifier that Telegram has to delete.
private let relayEndpoint = "https://relay.mapixdev.com" + "/p/"
private let barkKeyDefaultsKey = "ayuGram.pushRelay.barkKey"
private let keysDefaultsKey = "ayuGram.pushRelay.keys"
private let subscriptionDefaultsKey = "ayuGram.pushRelay.subscription"

private func base64url(_ data: Data) -> String {
    return data.base64EncodedString().replacingOccurrences(of: "+", with: "-").replacingOccurrences(of: "/", with: "_").replacingOccurrences(of: "=", with: "")
}

private func oldSubscription(keys: Data, barkKey: String, account: EnginePeer.Id?) -> String {
    let endpoint = relayEndpoint + base64url(keys + Data(barkKey.utf8)) + (account.map { "?a=" + ayuGramPushAccountTag($0) } ?? "")
    let json: [String: Any] = ["endpoint": endpoint, "keys": ["p256dh": base64url(keys.subdata(in: 32 ..< 97)), "auth": base64url(keys.subdata(in: 97 ..< 113))]]
    guard let data = try? JSONSerialization.data(withJSONObject: json, options: [.sortedKeys, .withoutEscapingSlashes]) else {
        return ""
    }
    return String(decoding: data, as: UTF8.self)
}

func ayuGramRemoveRelayPushSubscriptions(context: AccountContext) {
    let defaults = UserDefaults.standard
    let barkKey = defaults.string(forKey: barkKeyDefaultsKey) ?? ""
    let stored = defaults.string(forKey: subscriptionDefaultsKey)
    let keys = defaults.data(forKey: keysDefaultsKey)
    if barkKey.isEmpty && stored == nil {
        return
    }
    let _ = (context.sharedContext.activeAccountContexts
    |> take(1)
    |> mapToSignal { _, accounts, _ -> Signal<[Bool], NoError> in
        var requests: [Signal<Bool, NoError>] = []
        for (_, accountContext, _) in accounts {
            let engine = accountContext.engine
            var old: [String] = []
            if let stored {
                old.append(stored)
            }
            if let keys, keys.count == 113, !barkKey.isEmpty {
                old.append(oldSubscription(keys: keys, barkKey: barkKey, account: nil))
                old.append(oldSubscription(keys: keys, barkKey: barkKey, account: engine.account.peerId))
            }
            for subscription in Set(old) {
                requests.append(engine.accountData.ayuUnregisterWebPush(subscription: subscription) |> take(1))
            }
        }
        if requests.isEmpty {
            return .single([])
        }
        return combineLatest(requests)
    }
    |> take(1)
    |> deliverOnMainQueue).startStandalone(next: { results in
        // Keep the keys until Telegram has confirmed, so the next launch can retry.
        if !results.isEmpty && results.allSatisfy({ $0 }) {
            defaults.removeObject(forKey: barkKeyDefaultsKey)
            defaults.removeObject(forKey: keysDefaultsKey)
            defaults.removeObject(forKey: subscriptionDefaultsKey)
        }
    })
}

/// A short one-way tag for an account, so the push relay can tell accounts apart without their ids.
public func ayuGramPushAccountTag(_ peerId: EnginePeer.Id) -> String {
    let digest = SHA256.hash(data: Data("ayugram-push-account|\(peerId.toInt64())".utf8))
    return String(digest.map { String(format: "%02x", $0) }.joined().prefix(12))
}

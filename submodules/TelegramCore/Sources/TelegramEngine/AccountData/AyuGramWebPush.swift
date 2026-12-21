import Foundation
import SwiftSignalKit
internal import TelegramApi
import MtProtoKit

/// Subscribes this session to Telegram's Web Push (token type 10) with a subscription JSON
/// (`endpoint`, `keys.p256dh`, `keys.auth`). A sideloaded AyuGram has no APNs key on
/// Telegram's side, so notifications reach the AyuGram push relay instead. Returns nil on
/// success, else the server's error.
/// Emits once the server has answered, whatever the answer.
func _internal_ayuUnregisterWebPush(account: Account, subscription: String) -> Signal<Bool, NoError> {
    return account.network.request(Api.functions.account.unregisterDevice(tokenType: 10, token: subscription, otherUids: []))
    |> `catch` { _ -> Signal<Api.Bool, NoError> in
        return .single(.boolFalse)
    }
    |> map { result -> Bool in
        if case .boolTrue = result {
            return true
        }
        return false
    }
}

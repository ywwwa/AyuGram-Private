import Foundation
import SwiftSignalKit

import SGConfig
import SGLogging
import SGSimpleSettings
import SGWebAppExtensions
import SGWebSettingsScheme
import SGRequests
import SGRegDateScheme

private let API_VERSION: String = "0"

private func buildApiUrl(_ endpoint: String) -> String {
    return "\(SG_CONFIG.apiUrl)/v\(API_VERSION)/\(endpoint)"
}

public let SG_API_AUTHORIZATION_HEADER = "Authorization"
public let SG_API_DEVICE_TOKEN_HEADER = "Device-Token"

private enum HTTPRequestError {
    case network
}

public enum SGAPIError {
    case generic(String? = nil)
}

public func getSGSettings(token: String) -> Signal<SGWebSettings, SGAPIError> {
    return .fail(.generic())
}



public func postSGSettings(token: String, data: [String:Any]) -> Signal<Void, SGAPIError> {
    return .fail(.generic())
}

public func getSGAPIRegDate(token: String, deviceToken: String, userId: Int64) -> Signal<RegDate, SGAPIError> {
    return .fail(.generic())
}


public func postSGReceipt(token: String, deviceToken: String, encodedReceiptData: Data) -> Signal<Void, SGAPIError> {
    return .fail(.generic())
}

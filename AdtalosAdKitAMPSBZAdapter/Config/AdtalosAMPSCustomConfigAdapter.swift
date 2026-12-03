import AdtalosAdKit
import AMPSAdSDK
import Foundation

@objc(AdtalosAMPSCustomConfigAdapter)
public final class AdtalosAMPSCustomConfigAdapter: NSObject, AMPSCustomConfigureProtocol {
  private static var state: AdScopeMediationAdapterInitSDKState = .normal
  private static var personalizedRecommend = true
  private static var pendingResults: [AMPSCustomAdapterSDKInitStatusResults] = []
  private static var presetIdfa = ""
  private static var acquireIDFA = true
  private static var acquireIDFV = true
  private static var acquireUserAgent = true
  private static var acquireGeoInfo = true
  private static var acquireInstalledApps = true
  private static var enableLocalLog = true
  private static var presetJoinKey: JoinKey?
  private static var presetJoinKey2: JoinKey?
  static var nativeTemplateAdSize: CGSize?

  @objc public static func setIdfa(_ idfa: String) {
    presetIdfa = idfa
  }

  @objc public static func setAcquireIDFA(_ enabled: Bool) {
    acquireIDFA = enabled
  }

  @objc public static func setAcquireIDFV(_ enabled: Bool) {
    acquireIDFV = enabled
  }

  @objc public static func setAcquireUserAgent(_ enabled: Bool) {
    acquireUserAgent = enabled
  }

  @objc public static func setAcquireGeoInfo(_ enabled: Bool) {
    acquireGeoInfo = enabled
  }

  @objc public static func setAcquireInstalledApps(_ enabled: Bool) {
    acquireInstalledApps = enabled
  }

  @objc public static func setEnableLocalLog(_ enabled: Bool) {
    enableLocalLog = enabled
  }

  @objc public static func setJoinKey(_ joinKey: JoinKey?) {
    presetJoinKey = joinKey
  }

  @objc public static func getJoinKey() -> JoinKey? {
    presetJoinKey
  }

  @objc public static func setJoinKey2(_ joinKey: JoinKey?) {
    presetJoinKey2 = joinKey
  }

  @objc public static func getJoinKey2() -> JoinKey? {
    presetJoinKey2
  }

  @objc public static var initState: AdScopeMediationAdapterInitSDKState {
    get {
      state
    }
    set {
      state = newValue
    }
  }

  @objc public static func startAsync(withAppId appId: String, configuration: AMPSAdSDKConfiguration, results adapterResult: @escaping AMPSCustomAdapterSDKInitStatusResults) {
    DispatchQueue.main.async {
      let custom: [String: Any]? = {
        if let custom = configuration.customExtraDict["adtalos"] as? [String: Any] {
          return custom
        }
        guard let data = configuration.optionalInfo.data(using: .utf8),
          let optionalInfo = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
        else { return nil }
        return (optionalInfo["adtalos"] as? [String: Any]) ?? optionalInfo
      }()
      let feedWidth = (custom?["feedWidth"] as? NSNumber)?.doubleValue ?? 0
      let feedHeight = (custom?["feedHeight"] as? NSNumber)?.doubleValue ?? 0
      nativeTemplateAdSize = feedWidth > 0 && feedHeight > 0
        ? CGSize(width: feedWidth, height: feedHeight) : nil
      if state == .success {
        adapterResult(true)
        return
      }
      pendingResults.append(adapterResult)
      guard state != .load else { return }

      state = .load
      let token = (custom?["token"] as? String) ?? ""
      let appToken = (custom?["appToken"] as? String) ?? ""
      let idfa = (custom?["idfa"] as? String) ?? (presetIdfa.isEmpty ? configuration.customIDFA : presetIdfa)
      let config = Configuration(
        token: token,
        appToken: appToken,
        idfa: idfa,
        acquireIDFA: custom?["acquireIDFA"] as? Bool ?? acquireIDFA,
        acquireIDFV: custom?["acquireIDFV"] as? Bool ?? acquireIDFV,
        acquireUserAgent: custom?["acquireUserAgent"] as? Bool ?? acquireUserAgent,
        acquireGeoInfo: custom?["acquireGeoInfo"] as? Bool ?? acquireGeoInfo,
        acquireInstalledApps: custom?["acquireInstalledApps"] as? Bool ?? acquireInstalledApps,
        enableLocalLog: custom?["enableLocalLog"] as? Bool ?? enableLocalLog,
        joinKey: presetJoinKey ?? JoinKey(),
        joinKey2: presetJoinKey2 ?? JoinKey()
      )
      SDK.setAdnInfo(
        platform: "ampsbz",
        version: AdtalosAMPSAdapterSupport.adapterVersion
      )
      SDK.initialize(config)
      AdtalosAMPSAdapterSupport.reportEvent(.ampsbzInit, ad: nil)
      state = .success
      let results = pendingResults
      pendingResults.removeAll()
      results.forEach { $0(true) }
    }
  }

  @objc public static func setPersonalizedRecommendState(_ state: Bool) {
    personalizedRecommend = state
  }

  @objc public static func sdkVersion() -> String {
    SDK.sdkVersion
  }
  @objc public static func adapterVersion() -> String {
    AdtalosAMPSAdapterSupport.adapterVersion
  }
}

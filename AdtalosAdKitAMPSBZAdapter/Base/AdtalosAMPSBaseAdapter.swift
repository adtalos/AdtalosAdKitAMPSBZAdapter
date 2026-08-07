import AdtalosAdKit
import AMPSAdSDK
import Foundation

enum AMPSBZAdapterEvent: Int32 {
  case ampsbzInit = 520
  case ampsbzLoad = 521
  case ampsbzShow = 522
  case ampsbzDestroy = 523
}

enum AdtalosAMPSAdapterSupport {
  static let adapterVersion = "1.0.2"

  static func error(_ message: String, code: Int) -> NSError {
    NSError(
      domain: "com.adtalos.ampsAdapter",
      code: code,
      userInfo: [NSLocalizedDescriptionKey: message]
    )
  }

  static func int64(_ value: Any?) -> Int64? {
    if let value = value as? NSNumber { return value.int64Value }
    if let value = value as? String { return Int64(value) }
    return nil
  }

  static func lossReason(_ value: Any?) -> LossReason {
    switch int64(value) {
    case 1: return .priceLowFilter
    case 3: return .timeoutFilter
    default: return .otherFilter
    }
  }

  static func reportEvent(_ eventType: AMPSBZAdapterEvent, ad: BaseAd?) {
    DispatchQueue.main.async {
      EventReporter.apply(
        eventType: eventType.rawValue,
        adToken: ad?.unitID ?? "",
        eventID: ad?.adResponseEventID ?? "",
        requestID: ad?.adResponseRequestID ?? ""
      )
    }
  }
}

public class AdtalosAMPSBaseAdapter: NSObject, AMPSCustomBaseProtocol {
  @objc public var adapterModel: Any = NSObject()
  @objc public var isLoadAdSuccess = false
  @objc public var appId = ""
  @objc public var sdkConfiguration = AMPSAdSDKConfiguration()
  @objc public weak var bidDelegate: AMPSCustomBiddingDelegate?

  var ad: BaseAd?
  var adConfiguration: AMPSAdConfiguration?
  var isBiddingRequest = false

  @objc public func requestBiddingPrice(
    withSpaceId spaceId: String,
    adConfiguration: AMPSAdConfiguration
  ) {
    isBiddingRequest = true
    loadAd(withSpaceId: spaceId, adConfiguration: adConfiguration)
  }

  @objc public func loadAd(withSpaceId spaceId: String, adConfiguration: AMPSAdConfiguration) {}

  @objc public func loadC2SAd(
    withSpaceId spaceId: String,
    biddingToken: Any,
    adConfiguration: AMPSAdConfiguration
  ) {
    guard isLoadAdSuccess else { return }
    DispatchQueue.main.async { [weak self] in
      self?.reportLoadSuccess()
    }
  }

  @objc public func loadS2SAd(
    withSpaceId spaceId: String,
    biddingToken: Any,
    adConfiguration: AMPSAdConfiguration
  ) {}

  func loadAfterSDKInitialization(
    configuration: AMPSAdConfiguration,
    _ load: @escaping @MainActor () -> Void
  ) {
    adConfiguration = configuration
    if AdtalosAMPSCustomConfigAdapter.initState == .success {
      DispatchQueue.main.async { load() }
      return
    }
    AdtalosAMPSCustomConfigAdapter.startAsync(
      withAppId: appId,
      configuration: sdkConfiguration
    ) { [weak self] success in
      guard success else {
        self?.didFail(
          AdtalosAMPSAdapterSupport.error("Adtalos SDK initialization failed", code: -9001))
        return
      }
      DispatchQueue.main.async { load() }
    }
  }

  @objc public func isValid() -> Bool {
    return ad?.isLoaded ?? false
  }
  @objc public func eCPM() -> Int {
    return Int(ad?.price ?? 0)
  }

  @objc public func sendWinNotification(withInfo winInfo: [AnyHashable: Any]) {
    if let price = AdtalosAMPSAdapterSupport.int64(winInfo[AMPS_WIN_PRICE]), price > 0 {
      ad?.sendWinNotice(price)
    } else {
      ad?.sendWinNotice()
    }
  }

  @objc public func sendLossNotification(withInfo lossInfo: [AnyHashable: Any]) {
    ad?.sendLossNotice(AdtalosAMPSAdapterSupport.lossReason(lossInfo[AMPS_LOSS_REASON]))
    removeAd()
  }

  @objc public func removeAd() {
    isLoadAdSuccess = false
    let oldAd = ad
    ad = nil
    oldAd?.listener = nil
    oldAd?.videoListener = nil
    guard let oldAd else { return }
    AdtalosAMPSAdapterSupport.reportEvent(.ampsbzDestroy, ad: oldAd)
    DispatchQueue.main.async { oldAd.destroy() }
  }

  func prepare(_ ad: BaseAd, configuration: AMPSAdConfiguration) {
    removeAd()
    self.ad = ad
    AdtalosAMPSAdapterSupport.reportEvent(.ampsbzLoad, ad: ad)
    adConfiguration = configuration
    isLoadAdSuccess = false
    ad.autoRetry = 0
  }

  @MainActor func didLoad() {
    isLoadAdSuccess = true
    guard isBiddingRequest else {
      reportLoadSuccess()
      return
    }
    guard eCPM() > 0 else {
      bidDelegate?.requestBiddingPriceFail?(
        self,
        error: AdtalosAMPSAdapterSupport.error("Adtalos bidding price is invalid", code: 250401),
        ext: adConfiguration?.ext ?? [:]
      )
      removeAd()
      return
    }
    bidDelegate?.requestBiddingPriceSuccess?(
      self,
      ext: ["configExt": adConfiguration?.ext ?? [:], "auctionStrategy": "mediation5"]
    )
  }

  func didFail(_ error: Error) {
    if isBiddingRequest {
      bidDelegate?.requestBiddingPriceFail?(
        self, error: error, ext: adConfiguration?.ext ?? [:])
    } else {
      reportLoadFailure(error)
    }
    removeAd()
  }

  @MainActor func reportLoadSuccess() {}
  func reportLoadFailure(_ error: Error) {}
}

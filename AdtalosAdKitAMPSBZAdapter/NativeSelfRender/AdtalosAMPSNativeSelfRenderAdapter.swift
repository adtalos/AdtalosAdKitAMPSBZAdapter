import AdtalosAdKit
import AMPSAdSDK
import UIKit

@objc(AdtalosAMPSNativeSelfRenderAdapter)
public final class AdtalosAMPSNativeSelfRenderAdapter: AdtalosAMPSBaseAdapter,
  AMPSCustomUnifiedNativeManagerProtocol, Listener, VideoListener
{
  @objc public weak var customDelegate: AMPSCustomNativeDelegate?
  @objc public var unifiedNativeAdsArray: [AMPSCustomUnifiedNativeAdProtocol] = []
  private var unifiedAd: AdtalosAMPSUnifiedNativeAd?

  public override func loadAd(withSpaceId spaceId: String, adConfiguration: AMPSAdConfiguration) {
    loadAfterSDKInitialization(configuration: adConfiguration) { [weak self] in
      guard let self else { return }
      let ad = NativeAd(unitID: spaceId)
      self.prepare(ad, configuration: adConfiguration)
      ad.listener = self
      ad.videoListener = self
      ad.load()
    }
  }

  @MainActor override func reportLoadSuccess() {
    customDelegate?.nativeAdManagerLoadSuccess?(self, ext: adConfiguration?.ext ?? [:])
  }

  override func reportLoadFailure(_ error: Error) {
    customDelegate?.nativeAdManagerLoadFail?(self, error: error, ext: adConfiguration?.ext ?? [:])
  }

  public override func removeAd() {
    unifiedAd?.removeAd()
    unifiedAd = nil
    unifiedNativeAdsArray = []
    super.removeAd()
  }

  public func onLoaded() {
    DispatchQueue.main.async { [weak self] in
      guard let self else { return }
      guard let nativeAd = self.ad as? NativeAd, let response = nativeAd.nativeResponse else {
        self.didFail(
          AdtalosAMPSAdapterSupport.error("Native material is invalid", code: -5101))
        return
      }
      let item = AdtalosAMPSUnifiedNativeAd(ad: nativeAd, response: response, adapter: self)
      item.title = response.title
      item.desc = response.desc
      item.iconUrl = response.iconURL
      item.actionText = response.buttonText
      item.imageUrl = response.imageURL
      item.imageUrls = response.imageURLList
      item.adLogoUrl = response.logoURL
      item.nativeMode = response.hasVideo ? .unifiedVideo : .unifiedImage
      item.eCPM = Int(nativeAd.price)
      item.viewController = self.adConfiguration?.viewController
      self.unifiedAd = item
      self.unifiedNativeAdsArray = [item]
      self.didLoad()
    }
  }
  public func onFailedToLoad(_ error: Error) { didFail(error) }
  public func onShown() {
    AdtalosAMPSAdapterSupport.reportEvent(.ampsbzShow, ad: ad)
    guard let unifiedAd else { return }
    unifiedAd.unifiedNativeAdDelegate?.unifiedNativeAdExposured?(unifiedAd)
  }
  public func onClicked() {
    guard let unifiedAd else { return }
    unifiedAd.unifiedNativeAdDelegate?.unifiedNativeAdDidClick?(unifiedAd)
  }
  public func onVideoPlay() {
    guard let unifiedAd else { return }
    unifiedAd.mediaDelegate?.ampsMediaViewDidPlay?(unifiedAd)
  }
  public func onVideoPause() {
    guard let unifiedAd else { return }
    unifiedAd.mediaDelegate?.ampsMediaViewDidPause?(unifiedAd)
  }
  public func onVideoEnd() {
    guard let unifiedAd else { return }
    unifiedAd.mediaDelegate?.ampsMediaViewDidFinishPlay?(unifiedAd)
  }
  public func onVideoError() {
    guard let unifiedAd else { return }
    unifiedAd.mediaDelegate?.ampsMediaViewDidFailed?(toPlay: unifiedAd)
  }
}

private final class AdtalosAMPSUnifiedNativeAd: AMPSUnifiedNativeAd,
  AMPSCustomUnifiedNativeAdProtocol
{
  @objc var adapterModel: Any = NSObject()
  @objc weak var unifiedNativeAdDelegate: AMPSCustomUnifiedNativeAdAdapterDelegate?
  @objc weak var mediaDelegate: AMPSCustomUnifiedMediaDelegate?
  @objc weak var viewController: UIViewController?

  private weak var ad: NativeAd?
  private weak var response: NativeResponse?
  private weak var adapter: AdtalosAMPSNativeSelfRenderAdapter?

  init(
    ad: NativeAd,
    response: NativeResponse,
    adapter: AdtalosAMPSNativeSelfRenderAdapter
  ) {
    self.ad = ad
    self.response = response
    self.adapter = adapter
    super.init()
  }

  required init?(coder: NSCoder) { nil }

  @objc func registerContainer(
    _ containerView: AMPSUnifiedNativeView,
    clickableViews: [UIView]
  ) {
    if let videoView = response?.videoView, let mediaView = containerView.mediaView {
      videoView.removeFromSuperview()
      videoView.frame = mediaView.bounds
      videoView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
      mediaView.addSubview(videoView)
    }
    response?.registerViews(containerView, clickViews: clickableViews, closeViews: [])
  }

  @objc func resetLayout(with rect: CGRect) {
    response?.videoView?.frame = rect
  }

  @objc func isValid() -> Bool { ad?.isLoaded ?? false }
  @objc func sendWinNotification(withInfo info: [AnyHashable: Any]) {
    if let price = AdtalosAMPSAdapterSupport.int64(info[AMPS_WIN_PRICE]), price > 0 {
      ad?.sendWinNotice(price)
    } else {
      ad?.sendWinNotice()
    }
  }
  @objc func sendLossNotification(withInfo info: [AnyHashable: Any]) {
    ad?.sendLossNotice(AdtalosAMPSAdapterSupport.lossReason(info[AMPS_LOSS_REASON]))
    adapter?.removeAd()
  }
  @objc func removeAd() {
    response?.unregisterViews()
    response = nil
    ad = nil
    adapter = nil
  }
}

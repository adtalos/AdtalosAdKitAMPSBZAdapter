import AdtalosAdKit
import AMPSAdSDK
import UIKit

@objc(AdtalosAMPSBannerAdapter)
public final class AdtalosAMPSBannerAdapter: AdtalosAMPSBaseAdapter, AMPSCustomBannerProtocol,
  Listener
{
  @objc public weak var customDelegate: AMPSCustomBannerAdapterDelegate?
  @objc public weak var viewController: UIViewController?
  @objc public var bannerView = UIView()

  public override func loadAd(withSpaceId spaceId: String, adConfiguration: AMPSAdConfiguration) {
    loadAfterSDKInitialization(configuration: adConfiguration) { [weak self] in
      guard let self else { return }
      let fallback = CGSize(width: UIScreen.main.bounds.width, height: UIScreen.main.bounds.width * 5 / 32)
      let size = adConfiguration.adSize == .zero ? fallback : adConfiguration.adSize
      let ad = BannerAd(frame: CGRect(origin: .zero, size: size), unitID: spaceId)
      self.prepare(ad, configuration: adConfiguration)
      ad.listener = self
      ad.load()
    }
  }

  @MainActor override func reportLoadSuccess() {
    customDelegate?.bannerAdLoadSuccess?(self, ext: adConfiguration?.ext ?? [:])
  }

  override func reportLoadFailure(_ error: Error) {
    customDelegate?.bannerAdLoadFail?(self, error: error, ext: adConfiguration?.ext ?? [:])
  }

  public override func removeAd() {
    bannerView.removeFromSuperview()
    bannerView = UIView()
    super.removeAd()
  }

  public func onLoaded() {
    DispatchQueue.main.async { [weak self] in
      guard let self else { return }
      self.bannerView = (self.ad as? BannerAd)?.view ?? UIView()
      self.didLoad()
    }
  }

  public func onFailedToLoad(_ error: Error) {
    didFail(error)
  }
  
  public func onShown() {
    AdtalosAMPSAdapterSupport.reportEvent(.ampsbzShow, ad: ad)
    customDelegate?.bannerAdDidShow?(self)
  }
  public func onClicked() { customDelegate?.bannerAdDidClick?(self) }
  public func onClosed() {
    customDelegate?.bannerAdDidClose?(self)
    removeAd()
  }
}

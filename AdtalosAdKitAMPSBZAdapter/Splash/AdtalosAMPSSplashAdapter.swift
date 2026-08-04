import AdtalosAdKit
import AMPSAdSDK
import UIKit

@objc(AdtalosAMPSSplashAdapter)
public final class AdtalosAMPSSplashAdapter: AdtalosAMPSBaseAdapter, AMPSCustomSplashProtocol,
  Listener
{
  @objc public weak var customDelegate: AMPSCustomSplashAdapterDelegate?
  private var bottomView: UIView?

  public override func loadAd(withSpaceId spaceId: String, adConfiguration: AMPSAdConfiguration) {
    loadAfterSDKInitialization(configuration: adConfiguration) { [weak self] in
      guard let self else { return }
      let ad = SplashAd(unitID: spaceId)
      self.prepare(ad, configuration: adConfiguration)
      ad.listener = self
      ad.load()
    }
  }

  @objc public func showSplashView(in window: UIWindow) {
    guard let ad = ad as? SplashAd, ad.isLoaded else {
      customDelegate?.splashAdShowFail?(
        self,
        error: AdtalosAMPSAdapterSupport.error("Splash not ready", code: -3001),
        ext: adConfiguration?.ext ?? [:]
      )
      return
    }
    DispatchQueue.main.async { [weak self, weak window] in
      guard let self, let window else { return }
      if let source = self.adConfiguration?.bottomView {
        let bottom = UIView(frame: CGRect(
          x: 0, y: window.bounds.height - source.bounds.height,
          width: window.bounds.width, height: source.bounds.height))
        source.frame = bottom.bounds
        bottom.addSubview(source)
        window.addSubview(bottom)
        self.bottomView = bottom
        _ = ad.show(view: window, frame: CGRect(
          x: 0, y: 0, width: window.bounds.width, height: bottom.frame.minY))
      } else {
        ad.show()
      }
    }
  }

  @objc public func isZoomOutAd() -> Bool { false }

  @MainActor override func reportLoadSuccess() {
    customDelegate?.splashAdLoadSuccess?(self, ext: adConfiguration?.ext ?? [:])
  }

  override func reportLoadFailure(_ error: Error) {
    customDelegate?.splashAdLoadFail?(self, error: error, ext: adConfiguration?.ext ?? [:])
  }

  public func onLoaded() { DispatchQueue.main.async { [weak self] in self?.didLoad() } }
  public func onFailedToLoad(_ error: Error) { didFail(error) }
  public func onShown() {
    AdtalosAMPSAdapterSupport.reportEvent(.ampsbzShow, ad: ad)
    customDelegate?.splashAdDidShow?(self)
    customDelegate?.splashAdExposured?(self)
  }
  public func onClicked() {
    customDelegate?.splashAdDidClick?(self, ext: adConfiguration?.ext ?? [:])
  }
  public func onClosed() {
    customDelegate?.splashAdDidClose?(self)
    bottomView?.removeFromSuperview()
    bottomView = nil
    removeAd()
  }
}

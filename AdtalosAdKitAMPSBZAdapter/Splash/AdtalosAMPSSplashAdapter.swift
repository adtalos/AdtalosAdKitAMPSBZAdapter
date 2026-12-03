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
    guard let ad = ad as? SplashAd else {
      reportShowFailure()
      return
    }
    DispatchQueue.main.async { [weak self, weak window] in
      guard let self, let window else { return }
      // AMPS 接口要求传入 Window，但内部统一使用根控制器承载广告视图。
      guard let viewController = window.rootViewController else {
        // 没有根控制器时使用广告对象的默认展示逻辑兜底。
        if !ad.show() {
          self.reportShowFailure()
        }
        return
      }
      if let source = self.adConfiguration?.bottomView {
        let bottom = UIView(frame: CGRect(
          x: 0, y: viewController.view.bounds.height - source.bounds.height,
          width: window.bounds.width, height: source.bounds.height))
        // 通过 VC 展示广告，保证落地页后续 present 在开屏广告之上。
        guard ad.show(viewController: viewController, frame: CGRect(
          x: 0, y: 0, width: viewController.view.bounds.width,
          height: viewController.view.bounds.height - bottom.frame.height)) else {
          self.reportShowFailure()
          return
        }
        source.frame = bottom.bounds
        bottom.addSubview(source)
        // 底部自定义 View 与广告放到同一个控制器层级，避免 Window 子视图遮挡落地页。
        viewController.view.addSubview(bottom)
        self.bottomView = bottom
      } else if !ad.show() {
        self.reportShowFailure()
      }
    }
  }

  private func reportShowFailure() {
    customDelegate?.splashAdShowFail?(
      self,
      error: AdtalosAMPSAdapterSupport.error("Splash not ready", code: -3001),
      ext: adConfiguration?.ext ?? [:]
    )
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

import Flutter
import UIKit
import NaverThirdPartyLogin

@main
@objc class AppDelegate: FlutterAppDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // 네이버 로그인 초기화
    let instance = NaverThirdPartyLoginConnection.getSharedInstance()
    instance?.isInAppOauthEnable = true
    instance?.isNaverAppOauthEnable = true
    instance?.isOnlyPortraitSupportedInIphone = true

    // Info.plist에 정의된 값들을 자동으로 읽음
    instance?.serviceUrlScheme = Bundle.main.object(forInfoDictionaryKey: "naverServiceAppUrlScheme") as? String
    instance?.consumerKey = Bundle.main.object(forInfoDictionaryKey: "naverConsumerKey") as? String
    instance?.consumerSecret = Bundle.main.object(forInfoDictionaryKey: "naverConsumerSecret") as? String
    instance?.appName = Bundle.main.object(forInfoDictionaryKey: "naverServiceAppName") as? String

    GeneratedPluginRegistrant.register(with: self)
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  // Open URL 처리
  override func application(_ app: UIApplication, open url: URL, options: [UIApplication.OpenURLOptionsKey: Any] = [:]) -> Bool {
    if let instance = NaverThirdPartyLoginConnection.getSharedInstance(), instance.isNaverAppOauthEnable {
      if instance.receiveAccessToken(url) {
        return true
      }
    }
    return super.application(app, open: url, options: options)
  }
}

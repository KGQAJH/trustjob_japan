import Flutter
import UIKit
import flutter_naver_login 


@main
@objc class AppDelegate: FlutterAppDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // ✅ 플러그인 등록이 확실히 일어나도록 보장
    let controller : FlutterViewController = window?.rootViewController as! FlutterViewController
    let registrar = controller.registrar(forPlugin: "flutter_naver_login")
    // 위 한 줄은 채널 준비 강제 트리거 용도 (크래시는 안 남)
    GeneratedPluginRegistrant.register(with: self)
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }
}

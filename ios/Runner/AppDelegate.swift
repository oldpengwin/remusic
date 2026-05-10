import UIKit
import Flutter

// AppDelegate — Flutter entry point.
//
// MusicKitBridge is registered here as a FlutterPlugin.
// GeneratedPluginRegistrant must be called AFTER custom plugin registration
// to avoid channel name conflicts.

@UIApplicationMain
@objc class AppDelegate: FlutterAppDelegate {

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {

    // Register MusicKit bridge before generated plugins
    // so the channel is live before any Flutter code runs.
    guard let controller = window?.rootViewController as? FlutterViewController else {
      return super.application(application, didFinishLaunchingWithOptions: launchOptions)
    }

    let registrar = self.registrar(forPlugin: "MusicKitBridge")
    if #available(iOS 15.0, *) {
      MusicKitBridge.register(with: registrar!)
    }

    // Register all Flutter pub plugins (sqflite, in_app_purchase, etc.)
    GeneratedPluginRegistrant.register(with: self)

    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }
}
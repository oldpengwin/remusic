import Flutter
import UIKit
import app_links

final class SceneDelegate: FlutterSceneDelegate {
  override func scene(
    _ scene: UIScene,
    willConnectTo session: UISceneSession,
    options connectionOptions: UIScene.ConnectionOptions
  ) {
    super.scene(scene, willConnectTo: session, options: connectionOptions)

    // app_links registers itself as an application delegate. Under the UIScene
    // lifecycle UIKit delivers a cold-start URL only to the scene, so forward
    // the launch URL(s) here; the plugin keeps the initial link for Dart's
    // getInitialLink() and the OAuth callback finishes after a cold start.
    for context in connectionOptions.urlContexts {
      AppLinks.shared.handleLink(url: context.url)
    }
    for activity in connectionOptions.userActivities {
      if let url = activity.webpageURL {
        AppLinks.shared.handleLink(url: url)
      }
    }
  }
}

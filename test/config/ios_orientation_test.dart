import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the app does not declare the removed FlutterApplication principal class', () {
    final plist = File('ios/Runner/Info.plist').readAsStringSync();
    expect(
      plist,
      isNot(contains('<key>NSPrincipalClass</key>')),
      reason: 'Flutter 3.41 has no FlutterApplication class; UIKit aborts at launch',
    );
    expect(
      plist,
      isNot(contains('<string>FlutterApplication</string>')),
      reason: 'a stale UIApplication subclass name aborts in UIApplicationMain',
    );
  });

  test('the iOS scene forwards cold-start links to app_links', () {
    final plist = File('ios/Runner/Info.plist').readAsStringSync();
    expect(plist, contains('<key>UISceneDelegateClassName</key>'));
    expect(plist, contains('<string>\$(PRODUCT_MODULE_NAME).SceneDelegate</string>'));
    expect(
      plist,
      contains('<key>FlutterDeepLinkingEnabled</key>\n\t<false/>'),
      reason: 'app_links owns the callback route; Flutter deep linking must stay off',
    );

    final sceneDelegate = File('ios/Runner/SceneDelegate.swift').readAsStringSync();
    expect(sceneDelegate, contains('class SceneDelegate: FlutterSceneDelegate'));
    expect(sceneDelegate, contains('AppLinks.shared.handleLink(url:'));
    expect(sceneDelegate, contains('connectionOptions.urlContexts'));
  });

  test('the microphone purpose string explains the audio layer use', () {
    final plist = File('ios/Runner/Info.plist').readAsStringSync();
    expect(plist, contains('<key>NSMicrophoneUsageDescription</key>'));
    expect(plist, contains('ReMusic does not record audio.'));
    expect(plist, contains('audio playback layer'));
  });

  test('the iPad bundle declares all four multitasking orientations', () {
    final plist = File('ios/Runner/Info.plist').readAsStringSync();
    final ipadOrientations = RegExp(
      r'<key>UISupportedInterfaceOrientations~ipad</key>\s*<array>(.*?)</array>',
      dotAll: true,
    ).firstMatch(plist)?.group(1);

    expect(
      ipadOrientations,
      isNotNull,
      reason: 'UISupportedInterfaceOrientations~ipad is missing',
    );
    for (final orientation in const [
      'Portrait',
      'PortraitUpsideDown',
      'LandscapeLeft',
      'LandscapeRight',
    ]) {
      expect(
        ipadOrientations,
        contains('<string>UIInterfaceOrientation$orientation</string>'),
        reason: 'iPad multitasking needs $orientation',
      );
    }
  });
}

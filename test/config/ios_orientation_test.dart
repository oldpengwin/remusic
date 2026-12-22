import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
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

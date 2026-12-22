import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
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

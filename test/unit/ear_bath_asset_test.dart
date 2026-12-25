import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the ear bath ships a real 60 second audio asset', () async {
    final data = await rootBundle.load('assets/audio/ear_bath_ambient.mp3');
    expect(data.lengthInBytes, greaterThan(1000000));
    // ID3 tag, so this is a media payload and not a missing-file placeholder.
    expect(data.buffer.asUint8List(data.offsetInBytes, 3), [0x49, 0x44, 0x33]);
  });
}

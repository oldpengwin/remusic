import 'package:flutter_riverpod/flutter_riverpod.dart';

// HapticsUtil uses only static methods — nothing to instantiate.
// This provider exists so SwipeViewModel can read it via ref
// and pass the enabled flag through without coupling to BuildContext.
final haptics_util_provider = Provider<void>((_) {});

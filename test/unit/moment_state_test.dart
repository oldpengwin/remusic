import 'package:flutter_test/flutter_test.dart';
import 'package:remusic/core/motion/moment_state.dart';
import 'package:remusic/core/motion/ui_moment.dart';

void main() {
  group('UI Moments catalog', () {
    test('has exactly 36 unique interactions in Rattle order', () {
      expect(UiMoment.values.length, 36);
      expect(uiMomentCatalog.length, 36);
      final labels = uiMomentCatalog.map((s) => s.label).toSet();
      expect(labels.length, 36);
      for (var i = 0; i < uiMomentCatalog.length; i++) {
        final spec = uiMomentCatalog[i];
        expect(spec.index, i + 1);
        expect(spec.moment.index, i);
        expect(spec.moment.catalogIndex, i + 1);
        expect(spec.description, isNotEmpty);
      }
    });

    test('keeps the exact reference names', () {
      expect(
        uiMomentCatalog.map((s) => s.label).toList(),
        [
          'Orbit Pair',
          'Switch',
          'Like',
          'Play / Pause',
          'Checkbox',
          'Dash Ring',
          'Send',
          'Segmented',
          'Bookmark',
          'Search',
          'Submit',
          'Menu',
          'Copy',
          'Slider',
          'Dark Mode',
          'Wire Cube',
          'Add to Cart',
          'Follow',
          'Pendulum',
          'Download',
          'Twist Lines',
          'Favorite',
          'Dot Ring',
          'Mute',
          'Stepper',
          'Page Dots',
          'Star Trace',
          'Notify',
          'Refresh',
          'Lock',
          'Dot Grid',
          'Add',
          'Constellation',
          'Pin',
          'Thumbs Up',
          'Square Trace',
        ],
      );
    });

    test('groups cover the whole catalog', () {
      final groups = <MomentGroup>{};
      for (final spec in uiMomentCatalog) {
        groups.add(spec.group);
      }
      expect(groups, hasLength(MomentGroup.values.length));
    });
  });

  group('MomentStateMachine', () {
    test('press, release and complete advance to settled', () {
      final machine = MomentStateMachine();
      expect(machine.phase, MomentPhase.idle);
      expect(machine.dispatch(MomentSignal.press).phase, MomentPhase.pressed);
      expect(machine.dispatch(MomentSignal.release).phase, MomentPhase.active);
      expect(machine.dispatch(MomentSignal.complete).phase, MomentPhase.settled);
    });

    test('reset returns to idle', () {
      final machine = MomentStateMachine()..dispatch(MomentSignal.press);
      expect(machine.dispatch(MomentSignal.reset).phase, MomentPhase.idle);
      expect(machine.isActive, isFalse);
    });

    test('interrupt only leaves active', () {
      final machine = MomentStateMachine()..dispatch(MomentSignal.press);
      expect(machine.dispatch(MomentSignal.interrupt).phase, MomentPhase.pressed);
      machine.dispatch(MomentSignal.release);
      expect(machine.dispatch(MomentSignal.interrupt).phase, MomentPhase.idle);
    });
  });
}

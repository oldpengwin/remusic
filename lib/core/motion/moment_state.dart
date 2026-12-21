/// Dart projection of the Rattle motion state machine. The Rattle crate is the
/// design record in rattle/remusic_core; the hosted Windows machine cannot run
/// the Rattle toolchain, so the crate verdict is UNVERIFIED there.
enum MomentPhase {
  idle,
  pressed,
  active,
  settled,
}

enum MomentSignal {
  press,
  release,
  complete,
  reset,
  interrupt,
}

class MomentTransition {
  final MomentPhase phase;
  final bool changed;

  const MomentTransition(this.phase, this.changed);

  static const MomentTransition unchanged = MomentTransition(MomentPhase.idle, false);
}

class MomentStateMachine {
  MomentPhase _phase = MomentPhase.idle;

  MomentPhase get phase => _phase;
  bool get isActive =>
      _phase == MomentPhase.pressed || _phase == MomentPhase.active;

  /// Pure transition function. A complete signal always lands in [settled];
  /// a reset always lands in [idle]. An interrupt from active returns to idle
  /// without losing the settled state.
  MomentTransition dispatch(MomentSignal signal) {
    final next = _next(_phase, signal);
    final changed = next != _phase;
    _phase = next;
    return MomentTransition(next, changed);
  }

  static MomentPhase _next(MomentPhase phase, MomentSignal signal) {
    switch (signal) {
      case MomentSignal.press:
        return phase == MomentPhase.settled ? MomentPhase.pressed : MomentPhase.pressed;
      case MomentSignal.release:
        return phase == MomentPhase.pressed ? MomentPhase.active : phase;
      case MomentSignal.complete:
        return MomentPhase.settled;
      case MomentSignal.reset:
        return MomentPhase.idle;
      case MomentSignal.interrupt:
        return phase == MomentPhase.active ? MomentPhase.idle : phase;
    }
  }
}

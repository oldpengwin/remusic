/// The 36 interaction primitives from the UI Moments reel. The ordering is the
/// Rattle `Moment` enum order and the 1-based index is exposed by [index].
enum UiMoment {
  orbitPair,
  switchToggle,
  like,
  playPause,
  checkbox,
  dashRing,
  send,
  segmented,
  bookmark,
  search,
  submit,
  menu,
  copy,
  slider,
  darkMode,
  wireCube,
  addToCart,
  follow,
  pendulum,
  download,
  twistLines,
  favorite,
  dotRing,
  mute,
  stepper,
  pageDots,
  starTrace,
  notify,
  refresh,
  lock,
  dotGrid,
  add,
  constellation,
  pin,
  thumbsUp,
  squareTrace,
}

enum MomentGroup {
  state,
  action,
  data,
  ambient,
}

class UiMomentSpec {
  final UiMoment moment;
  final int index;
  final String label;
  final String description;
  final MomentGroup group;

  const UiMomentSpec({
    required this.moment,
    required this.index,
    required this.label,
    required this.description,
    required this.group,
  });
}

const List<UiMomentSpec> uiMomentCatalog = [
  UiMomentSpec(moment: UiMoment.orbitPair, index: 1, label: 'Orbit Pair', description: 'Two dots orbit in opposite directions and shrink as they meet.', group: MomentGroup.ambient),
  UiMomentSpec(moment: UiMoment.switchToggle, index: 2, label: 'Switch', description: 'A track and knob settle with a short spring.', group: MomentGroup.state),
  UiMomentSpec(moment: UiMoment.like, index: 3, label: 'Like', description: 'A heart bursts and the count jumps.', group: MomentGroup.action),
  UiMomentSpec(moment: UiMoment.playPause, index: 4, label: 'Play / Pause', description: 'The play mark folds into pause bars.', group: MomentGroup.action),
  UiMomentSpec(moment: UiMoment.checkbox, index: 5, label: 'Checkbox', description: 'A check draws itself inside a rounded square.', group: MomentGroup.state),
  UiMomentSpec(moment: UiMoment.dashRing, index: 6, label: 'Dash Ring', description: 'A dashed progress ring turns while the sweep fills.', group: MomentGroup.data),
  UiMomentSpec(moment: UiMoment.send, index: 7, label: 'Send', description: 'A pill arrow travels into a delivery tick.', group: MomentGroup.action),
  UiMomentSpec(moment: UiMoment.segmented, index: 8, label: 'Segmented', description: 'A pill slides between two choices.', group: MomentGroup.state),
  UiMomentSpec(moment: UiMoment.bookmark, index: 9, label: 'Bookmark', description: 'A ribbon snaps down and fills from the bottom.', group: MomentGroup.state),
  UiMomentSpec(moment: UiMoment.search, index: 10, label: 'Search', description: 'A lens extends and orbits while the query is typed.', group: MomentGroup.action),
  UiMomentSpec(moment: UiMoment.submit, index: 11, label: 'Submit', description: 'A button folds into its confirmation tick.', group: MomentGroup.action),
  UiMomentSpec(moment: UiMoment.menu, index: 12, label: 'Menu', description: 'Three rails collapse into a close mark.', group: MomentGroup.action),
  UiMomentSpec(moment: UiMoment.copy, index: 13, label: 'Copy', description: 'Two sheets overlap and a check lands.', group: MomentGroup.action),
  UiMomentSpec(moment: UiMoment.slider, index: 14, label: 'Slider', description: 'A knob glides along a live rail.', group: MomentGroup.state),
  UiMomentSpec(moment: UiMoment.darkMode, index: 15, label: 'Dark Mode', description: 'A sun is eaten into a crescent while stars appear.', group: MomentGroup.state),
  UiMomentSpec(moment: UiMoment.wireCube, index: 16, label: 'Wire Cube', description: 'A cube turns and its hidden edge finds itself.', group: MomentGroup.ambient),
  UiMomentSpec(moment: UiMoment.addToCart, index: 17, label: 'Add to Cart', description: 'An item drops into a basket and the badge lights.', group: MomentGroup.action),
  UiMomentSpec(moment: UiMoment.follow, index: 18, label: 'Follow', description: 'A profile pill settles into Following with a tick.', group: MomentGroup.state),
  UiMomentSpec(moment: UiMoment.pendulum, index: 19, label: 'Pendulum', description: 'A weight swings and its arc decays.', group: MomentGroup.ambient),
  UiMomentSpec(moment: UiMoment.download, index: 20, label: 'Download', description: 'An arrow drops into its tray and leaves a ring.', group: MomentGroup.action),
  UiMomentSpec(moment: UiMoment.twistLines, index: 21, label: 'Twist Lines', description: 'Layered lines twist around an invisible axis.', group: MomentGroup.ambient),
  UiMomentSpec(moment: UiMoment.favorite, index: 22, label: 'Favorite', description: 'A five-point star turns and catches light.', group: MomentGroup.action),
  UiMomentSpec(moment: UiMoment.dotRing, index: 23, label: 'Dot Ring', description: 'A ring of dots breathes around a centre.', group: MomentGroup.data),
  UiMomentSpec(moment: UiMoment.mute, index: 24, label: 'Mute', description: 'Sound waves collapse behind a slash.', group: MomentGroup.state),
  UiMomentSpec(moment: UiMoment.stepper, index: 25, label: 'Stepper', description: 'Plus and minus nudge a counted value.', group: MomentGroup.state),
  UiMomentSpec(moment: UiMoment.pageDots, index: 26, label: 'Page Dots', description: 'The active dot stretches and hands over.', group: MomentGroup.data),
  UiMomentSpec(moment: UiMoment.starTrace, index: 27, label: 'Star Trace', description: 'A star outline draws itself around the centre.', group: MomentGroup.action),
  UiMomentSpec(moment: UiMoment.notify, index: 28, label: 'Notify', description: 'A bell shakes and its badge pops.', group: MomentGroup.action),
  UiMomentSpec(moment: UiMoment.refresh, index: 29, label: 'Refresh', description: 'A circular arrow turns and closes.', group: MomentGroup.action),
  UiMomentSpec(moment: UiMoment.lock, index: 30, label: 'Lock', description: 'A shackle lifts and settles back into its body.', group: MomentGroup.state),
  UiMomentSpec(moment: UiMoment.dotGrid, index: 31, label: 'Dot Grid', description: 'A grid of dots ripples in a diagonal wave.', group: MomentGroup.ambient),
  UiMomentSpec(moment: UiMoment.add, index: 32, label: 'Add', description: 'A plus turns into a close mark on press.', group: MomentGroup.action),
  UiMomentSpec(moment: UiMoment.constellation, index: 33, label: 'Constellation', description: 'Nodes wake as the lines between them draw.', group: MomentGroup.data),
  UiMomentSpec(moment: UiMoment.pin, index: 34, label: 'Pin', description: 'A pin presses down and its shadow stretches.', group: MomentGroup.state),
  UiMomentSpec(moment: UiMoment.thumbsUp, index: 35, label: 'Thumbs Up', description: 'A hand bounces at the wrist in approval.', group: MomentGroup.action),
  UiMomentSpec(moment: UiMoment.squareTrace, index: 36, label: 'Square Trace', description: 'A rounded square draws its own border.', group: MomentGroup.action),
];

extension UiMomentX on UiMoment {
  UiMomentSpec get spec => uiMomentCatalog[index];

  int get catalogIndex => index + 1;
}

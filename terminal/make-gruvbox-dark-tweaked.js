// Builds "Gruvbox Dark Tweaked.terminal", a Terminal.app profile, from the hex colors below.
// Terminal.app stores colors as archived binary objects, so edit the hex values here
// and re-run instead of editing the .terminal file:
//   osascript -l JavaScript terminal/make-gruvbox-dark-tweaked.js "terminal/Gruvbox Dark Tweaked.terminal"
// then compare against another profile: terminal/compare-colors.sh
//
// Palette: https://github.com/morhetz/gruvbox (dark, medium contrast), with green, cyan and
// blue turned to truer hues. In the original, green leans mustard yellow, cyan is really a green,
// and blue is a teal, so the three blurred together. Brightness and warmth are unchanged
// (original values in the comments).

ObjC.import('AppKit');

const colors = {
  BackgroundColor:      '#282828',
  TextColor:            '#ebdbb2',
  TextBoldColor:        '#fbf1c7',
  CursorColor:          '#ebdbb2',
  SelectionColor:       '#504945',

  ANSIBlackColor:       '#282828',
  ANSIRedColor:         '#cc241d',
  ANSIGreenColor:       '#4e981a',   // was #98971a
  ANSIYellowColor:      '#d79921',
  ANSIBlueColor:        '#3d638f',   // was #458588
  ANSIMagentaColor:     '#b16286',
  ANSICyanColor:        '#689d99',   // was #689d6a
  ANSIWhiteColor:       '#a89984',

  ANSIBrightBlackColor:   '#928374',
  ANSIBrightRedColor:     '#fb4934',
  ANSIBrightGreenColor:   '#71bb26',   // was #b8bb26
  ANSIBrightYellowColor:  '#fabd2f',
  ANSIBrightBlueColor:    '#759bc7',   // was #83a598
  ANSIBrightMagentaColor: '#d3869b',
  ANSIBrightCyanColor:    '#7cc0b5',   // was #8ec07c
  ANSIBrightWhiteColor:   '#ebdbb2',
};

function archivedColor(hex) {
  const n = parseInt(hex.slice(1), 16);
  const c = $.NSColor.colorWithSRGBRedGreenBlueAlpha(((n >> 16) & 255) / 255, ((n >> 8) & 255) / 255, (n & 255) / 255, 1);
  return $.NSKeyedArchiver.archivedDataWithRootObjectRequiringSecureCodingError(c, false, null);
}

// optional, to try out changes as a separately named profile:
//   osascript -l JavaScript terminal/make-gruvbox-dark-tweaked.js OUT.terminal "Profile Name" ANSIGreenColor=#7fa33a ...
function run(argv) {
  const out = argv[0] || 'Gruvbox Dark Tweaked.terminal';
  const name = argv[1] || 'Gruvbox Dark Tweaked';
  for (const arg of argv.slice(2)) {
    const [key, hex] = arg.split('=');
    if (!(key in colors) || !/^#[0-9a-f]{6}$/i.test(hex)) throw new Error('bad color: ' + arg);
    colors[key] = hex;
  }
  const profile = $.NSMutableDictionary.alloc.init;
  profile.setObjectForKey(name, 'name');
  profile.setObjectForKey('Window Settings', 'type');
  profile.setObjectForKey($.NSNumber.numberWithDouble(2.07), 'ProfileCurrentVersion');
  // draw bold text in the bright colors, so the bold path and folders use the lighter blue
  profile.setObjectForKey($.NSNumber.numberWithBool(true), 'UseBrightBold');
  for (const key in colors) profile.setObjectForKey(archivedColor(colors[key]), key);
  if (!profile.writeToFileAtomically(out, true)) throw new Error('could not write ' + out);
  return 'wrote ' + out;
}

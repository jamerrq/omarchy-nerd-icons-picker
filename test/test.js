const assert = require('assert');
const childProcess = require('child_process');
const fs = require('fs');
const os = require('os');
const path = require('path');
const mod = require('../NerdIconSearch.js');
const state = require('../NerdIconsState.js');

const raw = fs.readFileSync(path.join(__dirname, '..', 'nerd-icons.json'), 'utf8');
const data = mod.parseNerdIcons(raw);
assert(data.length > 10000, 'dataset parses');
assert.strictEqual(mod.filterNerdIcons(data, 'md vector square')[0].e, String.fromCodePoint(0xf0001), 'filter works');

assert.deepStrictEqual(state.parseConfig(''), {
  clipboardMode: 'insert',
  recentsShortcuts: 'alt',
  extras: {}
});
assert.deepStrictEqual(state.parseConfig(JSON.stringify({
  clipboardMode: 'copy',
  recentsShortcuts: 'digits',
  futureOption: true
})), {
  clipboardMode: 'copy',
  recentsShortcuts: 'digits',
  extras: { futureOption: true }
});
assert.deepStrictEqual(state.parseConfig('{not json'), {
  clipboardMode: 'insert',
  recentsShortcuts: 'alt',
  extras: {}
});
assert.deepStrictEqual(state.parseConfig(JSON.stringify({
  clipboardMode: 'other',
  recentsShortcuts: 'other'
})), {
  clipboardMode: 'insert',
  recentsShortcuts: 'alt',
  extras: {}
});
assert.deepStrictEqual(
  JSON.parse(state.serializeConfig('copy', 'off', { futureOption: true })),
  { futureOption: true, clipboardMode: 'copy', recentsShortcuts: 'off' }
);

let recents = [];
for (let i = 0; i < 10; i++) {
  recents = state.addRecent(recents, 'icon-' + i, 'name-' + i, 8);
}
assert.strictEqual(recents.length, 8);
assert.strictEqual(recents[0].e, 'icon-9');
assert.strictEqual(recents[7].e, 'icon-2');
recents = state.addRecent(recents, 'icon-4', 'updated-name', 8);
assert.strictEqual(recents.length, 8);
assert.strictEqual(recents[0].e, 'icon-4');
assert.strictEqual(recents[0].k, 'updated-name');
assert.strictEqual(recents.filter((entry) => entry.e === 'icon-4').length, 1);

const roundTripped = state.parseRecents(state.serializeRecents(recents, 8), 8);
assert.deepStrictEqual(roundTripped, recents);
assert.deepStrictEqual(state.resolveRecents(recents, [
  { e: 'icon-4', k: 'dataset-name' },
  { e: 'icon-9', k: 'dataset-nine' }
], 8), [
  { e: 'icon-4', k: 'dataset-name' },
  { e: 'icon-9', k: 'dataset-nine' }
]);

const tmpDir = fs.mkdtempSync(path.join(os.tmpdir(), 'nerd-icons-test-'));
try {
  const binDir = path.join(tmpDir, 'bin');
  const logPath = path.join(tmpDir, 'calls.log');
  fs.mkdirSync(binDir);
  fs.writeFileSync(path.join(binDir, 'wl-copy'), [
    '#!/bin/bash',
    '{',
    '  printf "wl-copy"',
    '  for arg in "$@"; do printf " %s" "$arg"; done',
    '  printf "\\nstdin="',
    '  cat',
    '  printf "\\n"',
    '} >> "$NERD_ICONS_TEST_LOG"',
    'if [[ " $* " == *" --foreground "* ]]; then',
    '  exec /bin/sleep 5',
    'fi',
    ''
  ].join('\n'), { mode: 0o755 });
  fs.writeFileSync(path.join(binDir, 'wtype'), [
    '#!/bin/bash',
    'printf "wtype" >> "$NERD_ICONS_TEST_LOG"',
    'for arg in "$@"; do printf " %s" "$arg" >> "$NERD_ICONS_TEST_LOG"; done',
    'printf "\\n" >> "$NERD_ICONS_TEST_LOG"',
    ''
  ].join('\n'), { mode: 0o755 });

  const insertScript = path.join(__dirname, '..', 'insert.sh');
  const run = (args) => childProcess.execFileSync(insertScript, args, {
    env: Object.assign({}, process.env, {
      PATH: binDir + ':' + process.env.PATH,
      NERD_ICONS_TEST_LOG: logPath
    })
  });

  run(['COPY_ICON', 'copy']);
  const copyLog = fs.readFileSync(logPath, 'utf8');
  assert(copyLog.includes('wl-copy --type text/plain\n'), 'copy mode uses plain wl-copy');
  assert(copyLog.includes('stdin=COPY_ICON'), 'copy mode passes the glyph');
  assert(!copyLog.includes('--sensitive'), 'copy mode leaves a normal clipboard entry');
  assert(!copyLog.includes('wtype'), 'copy mode does not paste');

  fs.writeFileSync(logPath, '');
  run(['INSERT_ICON']);
  const insertLog = fs.readFileSync(logPath, 'utf8');
  assert(insertLog.includes('wl-copy --type text/plain --sensitive --foreground\n'), 'insert mode stages a sensitive clipboard value');
  assert(insertLog.includes('stdin=INSERT_ICON'), 'insert mode passes the glyph');
  assert(insertLog.includes('wtype -M shift -k Insert -m shift\n'), 'insert mode pastes with Shift+Insert');
} finally {
  fs.rmSync(tmpDir, { recursive: true, force: true });
}

console.log('OK:', data.length, 'icons; state, config, recents, and insert modes pass');

# pi-copy-code

A compact Pi extension that opens a picker for fenced code in assistant replies and copies the selected block's **source text**, not its terminal-rendered/wrapped form.

## UX

- Run `/copy-code` or press `Ctrl+Shift+Y`.
- Blocks come only from `text` content in assistant messages on `sessionManager.getBranch()` (the active branch). Thinking, tool calls/results, user messages, other branches, and unclosed streaming fences are excluded.
- The newest block is first. Labels include the fence language (or `plain text`), assistant-reply age, ordinal within that reply, and a short one-line preview.
- At most the newest **30 blocks** are shown, to keep the default picker usable.
- Enter explicitly confirms the highlighted choice. Escape cancels without calling the clipboard API.
- The feature is guarded to Pi's interactive TUI mode.

`Ctrl+Shift+Y` is unclaimed in Pi 0.85.0's complete installed `docs/keybindings.md` default-action table. This extension does not replace `Ctrl+X`, `/copy`, or any Pi core behavior.

## Fence and source semantics

The parser recognizes closed backtick or tilde fences of at least three markers, with zero to three leading spaces. A closing fence must use the same marker, contain at least as many markers as its opener, and have only optional spaces/tabs afterward. Consequently, shorter nested marker runs remain source content. Backtick fence info containing a backtick is rejected, following Markdown fence rules.

The copied value is exactly the text after the opening fence line and before the closing fence line, including indentation, Unicode, and intentional internal line endings, except that **exactly one** `LF`, `CRLF`, or `CR` immediately preceding the closing delimiter is removed. This delimiter-associated newline is not code content. For example, a blank line intentionally left at the end still contributes one newline after that removal. Empty closed blocks copy an empty string. An opener without a closing fence is ignored.

## Install (review first)

The package manifest explicitly loads only `src/index.ts`; helper and test modules are not extension-discovered. There are no third-party runtime dependencies. Pi supplies the declared peer dependency.

Preferred package-path install (writes Pi settings, so run only when ready to deploy):

```sh
pi install /absolute/path/to/pi-copy-code
```

For a checkout intended to stay in place, a global extension symlink is also suitable:

```sh
mkdir -p ~/.pi/agent/extensions
ln -s /absolute/path/to/pi-copy-code/src/index.ts ~/.pi/agent/extensions/copy-code.ts
```

Then start Pi or run `/reload`. Do not use both install methods at once.

## Clipboard/platform notes

The extension imports Pi's public `copyToClipboard` export from `@earendil-works/pi-coding-agent`; it has no clipboard implementation or external Pi CLI fallback of its own.

- **Linux Wayland:** install `wl-clipboard` so `wl-copy` is available and ensure `WAYLAND_DISPLAY` reaches Pi. Pi's public helper may fall back to X11 tools or OSC 52 when appropriate.
- **macOS / Ghostty:** Pi normally uses its native clipboard support (with `pbcopy` as a platform fallback). Ghostty must permit clipboard writes if the path falls back to OSC 52.
- **Remote shell / tmux:** enable only for hosts and sessions you trust. The remote process can emit clipboard escape sequences. The outer terminal must allow OSC 52, and tmux generally needs `set -s set-clipboard on` (apply live with `tmux set-option -s set-clipboard on`; no restart needed). Pi deliberately emits OSC 52 for remote sessions even if another copy path succeeds.

OSC 52 success means Pi sent an accepted-size escape sequence; it does **not** verify that tmux, the terminal, or the local OS actually received/stored the text. Terminal policy, nesting, payload limits, and clipboard managers can still prevent receipt.

## Test

Tests inject a fake copy function and never touch the real clipboard:

```sh
npm test
```

## Known limitations

- Only Markdown-style line fences are parsed; indented code blocks and inline code are intentionally out of scope.
- Fences cannot span separate assistant text content items. This prevents thinking/tool items between text fragments from being treated as code.
- The 30-item bound is fixed rather than configurable.
- The picker preview collapses whitespace for display, while the copied source remains unchanged.
- Clipboard delivery ultimately inherits Pi and terminal/platform limitations, including OSC 52's lack of receipt verification.

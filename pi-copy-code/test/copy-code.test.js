import assert from "node:assert/strict";
import test from "node:test";

import {
  collectRecentBlocks,
  COPY_CODE_SHORTCUT,
  openCopyCodePicker,
  parseFencedCode,
  registerCopyCode,
} from "../src/copy-code.js";

function assistant(id, content) {
  return {
    type: "message",
    id,
    message: { role: "assistant", content },
  };
}

function pickerContext(entries, selection) {
  const notices = [];
  const calls = [];
  return {
    notices,
    calls,
    ctx: {
      mode: "tui",
      sessionManager: { getBranch: () => entries },
      ui: {
        notify: (message, type) => notices.push({ message, type }),
        select: async (title, options) => {
          calls.push({ title, options });
          return typeof selection === "function" ? selection(options) : selection;
        },
      },
    },
  };
}

test("parses backtick and tilde fences and reports language", () => {
  assert.deepEqual(parseFencedCode("before\n```ts title=x\nconst π = '✓';\n```\n~~~\na\n~~~\n"), [
    { source: "const π = '✓';", language: "ts", info: "ts title=x" },
    { source: "a", language: "plain text", info: "" },
  ]);
});

test("requires a matching fence at least as long and does not split on nested shorter markers", () => {
  const text = "`````js\nfirst\n```\n~~~~\nsecond\n`````\n";
  assert.deepEqual(parseFencedCode(text), [
    { source: "first\n```\n~~~~\nsecond", language: "js", info: "js" },
  ]);
});

test("accepts longer closing fences and up to three spaces of indentation", () => {
  assert.deepEqual(parseFencedCode("   ~~~ ruby\n  puts 1\n ~~~~~   \n"), [
    { source: "  puts 1", language: "ruby", info: "ruby" },
  ]);
});

test("ignores unclosed streaming fences", () => {
  assert.deepEqual(parseFencedCode("ok\n```js\npartial\n"), []);
});

test("removes only the newline belonging to the closing delimiter", () => {
  assert.equal(parseFencedCode("```\nline\n\n```\n")[0].source, "line\n");
  assert.equal(parseFencedCode("```\r\nline\r\n\r\n```\r\n")[0].source, "line\r\n");
  assert.equal(parseFencedCode("```\n```\n")[0].source, "");
});

test("rejects invalid backtick info and four-space-indented pseudo-fences", () => {
  assert.deepEqual(parseFencedCode("```bad`info\nx\n```\n    ~~~\ny\n    ~~~\n"), []);
});

test("collects only assistant text on the active branch, newest block first", () => {
  const entries = [
    { type: "message", id: "u", message: { role: "user", content: "```\nuser\n```" } },
    assistant("old", [{ type: "text", text: "```js\nold one\n```\n```css\nold two\n```" }]),
    { type: "message", id: "tool", message: { role: "toolResult", content: [{ type: "text", text: "```\ntool\n```" }] } },
    assistant("new", [
      { type: "thinking", thinking: "```\nsecret\n```" },
      { type: "toolCall", id: "x", name: "read", arguments: {} },
      { type: "text", text: "```tsx\n新しい\n```\n```\nlast\n```" },
    ]),
  ];

  const blocks = collectRecentBlocks(entries);
  assert.deepEqual(blocks.map((block) => block.source), ["last", "新しい", "old two", "old one"]);
  assert.match(blocks[0].label, /plain text · latest assistant reply · block 2\/2 · last/);
  assert.match(blocks[2].label, /css · 1 assistant reply ago · block 2\/2/);
});

test("bounds the default selection to the 30 most recent blocks", () => {
  const text = Array.from({ length: 35 }, (_, index) => `\`\`\`\n${index}\n\`\`\``).join("\n");
  const blocks = collectRecentBlocks([assistant("many", [{ type: "text", text }])]);
  assert.equal(blocks.length, 30);
  assert.equal(blocks[0].source, "34");
  assert.equal(blocks.at(-1).source, "5");
});

test("registers /copy-code and the verified unclaimed shortcut", () => {
  const registered = { commands: [], shortcuts: [] };
  registerCopyCode(
    {
      registerCommand: (name, options) => registered.commands.push({ name, options }),
      registerShortcut: (key, options) => registered.shortcuts.push({ key, options }),
    },
    async () => {},
  );

  assert.equal(registered.commands[0].name, "copy-code");
  assert.equal(registered.shortcuts[0].key, COPY_CODE_SHORTCUT);
  assert.equal(COPY_CODE_SHORTCUT, "ctrl+shift+y");
});

test("picker copies exact source only after explicit selection", async () => {
  const source = "  const wrapped = 'source indentation';\n\n";
  const entries = [assistant("a", [{ type: "text", text: `\`\`\`js\n${source}\`\`\`\n` }])];
  const copied = [];
  const mock = pickerContext(entries, (options) => options[0]);

  await openCopyCodePicker(mock.ctx, async (text) => copied.push(text));

  assert.deepEqual(copied, [source.slice(0, -1)]);
  assert.match(mock.calls[0].title, /Enter confirms, Esc cancels/);
  assert.match(mock.notices[0].message, /^Copied /);
});

test("Escape cancellation performs no copy", async () => {
  const mock = pickerContext([assistant("a", [{ type: "text", text: "```\nnope\n```" }])], undefined);
  let writes = 0;
  await openCopyCodePicker(mock.ctx, async () => { writes += 1; });
  assert.equal(writes, 0);
});

test("copy failures are contained and shown as errors", async () => {
  const mock = pickerContext(
    [assistant("a", [{ type: "text", text: "```\nvalue\n```" }])],
    (options) => options[0],
  );
  await openCopyCodePicker(mock.ctx, async () => { throw new Error("clipboard unavailable"); });
  assert.deepEqual(mock.notices.at(-1), {
    message: "Could not copy code: clipboard unavailable",
    type: "error",
  });
});

test("non-TUI invocation is guarded before reading the session or clipboard", async () => {
  let read = false;
  let copied = false;
  const notices = [];
  await openCopyCodePicker({
    mode: "rpc",
    sessionManager: { getBranch: () => { read = true; return []; } },
    ui: { notify: (message, type) => notices.push({ message, type }) },
  }, async () => { copied = true; });
  assert.equal(read, false);
  assert.equal(copied, false);
  assert.equal(notices[0].type, "warning");
});

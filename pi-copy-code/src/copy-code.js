export const DEFAULT_BLOCK_LIMIT = 30;
export const COPY_CODE_SHORTCUT = "ctrl+shift+y";

function readLine(text, start) {
  let end = start;
  while (end < text.length && text[end] !== "\n" && text[end] !== "\r") end += 1;

  let next = end;
  if (text[next] === "\r" && text[next + 1] === "\n") next += 2;
  else if (next < text.length) next += 1;

  return { line: text.slice(start, end), next };
}

function openingFence(line) {
  const match = /^( {0,3})(`{3,}|~{3,})(.*)$/.exec(line);
  if (!match) return undefined;
  const marker = match[2];
  const info = match[3].trim();
  if (marker[0] === "`" && info.includes("`")) return undefined;
  return { marker: marker[0], length: marker.length, info };
}

function isClosingFence(line, opening) {
  const match = /^ {0,3}(`+|~+)[ \t]*$/.exec(line);
  return Boolean(
    match && match[1][0] === opening.marker && match[1].length >= opening.length,
  );
}

function removeDelimiterNewline(text) {
  if (text.endsWith("\r\n")) return text.slice(0, -2);
  if (text.endsWith("\n") || text.endsWith("\r")) return text.slice(0, -1);
  return text;
}

/**
 * Parse closed Markdown fenced blocks. The returned source is byte-for-byte the
 * text between fence lines, except for exactly one LF, CRLF, or CR immediately
 * before the closing delimiter. Unclosed fences are ignored.
 */
export function parseFencedCode(text) {
  const blocks = [];
  let position = 0;

  while (position < text.length) {
    const openStart = position;
    const openLine = readLine(text, position);
    const opening = openingFence(openLine.line);
    position = openLine.next;

    if (!opening || position === openStart + openLine.line.length) continue;

    const contentStart = position;
    let scan = position;
    let closed = false;
    while (scan <= text.length) {
      const closeStart = scan;
      const closeLine = readLine(text, scan);
      if (isClosingFence(closeLine.line, opening)) {
        blocks.push({
          source: removeDelimiterNewline(text.slice(contentStart, closeStart)),
          language: opening.info.split(/\s+/, 1)[0] || "plain text",
          info: opening.info,
        });
        position = closeLine.next;
        closed = true;
        break;
      }
      if (closeLine.next === scan) break;
      scan = closeLine.next;
    }

    if (!closed) position = text.length;
  }

  return blocks;
}

function preview(source, maxCharacters = 72) {
  const compact = source.replace(/\s+/gu, " ").trim() || "(empty block)";
  const characters = Array.from(compact);
  return characters.length <= maxCharacters
    ? compact
    : `${characters.slice(0, maxCharacters - 1).join("")}…`;
}

function replyAge(replyIndex) {
  if (replyIndex === 0) return "latest assistant reply";
  if (replyIndex === 1) return "1 assistant reply ago";
  return `${replyIndex} assistant replies ago`;
}

/** Collect assistant text fences from the active branch, newest first. */
export function collectRecentBlocks(entries, limit = DEFAULT_BLOCK_LIMIT) {
  if (!Number.isInteger(limit) || limit < 1) throw new RangeError("limit must be a positive integer");

  const replies = entries.filter(
    (entry) => entry?.type === "message" && entry.message?.role === "assistant",
  );
  const collected = [];

  for (let replyIndex = 0; replyIndex < replies.length && collected.length < limit; replyIndex += 1) {
    const entry = replies[replies.length - 1 - replyIndex];
    const replyBlocks = [];
    for (const content of entry.message.content ?? []) {
      if (content?.type === "text" && typeof content.text === "string") {
        replyBlocks.push(...parseFencedCode(content.text));
      }
    }

    for (let index = replyBlocks.length - 1; index >= 0 && collected.length < limit; index -= 1) {
      const block = replyBlocks[index];
      collected.push({
        ...block,
        entryId: entry.id,
        replyIndex,
        blockNumber: index + 1,
        blocksInReply: replyBlocks.length,
        label: `${block.language} · ${replyAge(replyIndex)} · block ${index + 1}/${replyBlocks.length} · ${preview(block.source)}`,
      });
    }
  }

  return collected;
}

export async function openCopyCodePicker(ctx, copy, limit = DEFAULT_BLOCK_LIMIT) {
  if (ctx.mode !== "tui") {
    ctx.ui.notify("Copy code is available only in Pi's interactive TUI.", "warning");
    return;
  }

  const blocks = collectRecentBlocks(ctx.sessionManager.getBranch(), limit);
  if (blocks.length === 0) {
    ctx.ui.notify("No closed fenced code blocks found in assistant text on the active branch.", "info");
    return;
  }

  const labels = blocks.map((block, index) => `${index + 1}. ${block.label}`);
  const selected = await ctx.ui.select(
    `Copy assistant code (newest ${limit} blocks; Enter confirms, Esc cancels)`,
    labels,
  );
  if (selected === undefined) return;

  const selectedIndex = labels.indexOf(selected);
  if (selectedIndex < 0) {
    ctx.ui.notify("The selected code block is no longer available.", "error");
    return;
  }

  try {
    await copy(blocks[selectedIndex].source);
    ctx.ui.notify(`Copied ${blocks[selectedIndex].source.length} characters from ${blocks[selectedIndex].language}.`, "info");
  } catch (error) {
    const message = error instanceof Error ? error.message : String(error);
    ctx.ui.notify(`Could not copy code: ${message}`, "error");
  }
}

export function registerCopyCode(pi, copy, limit = DEFAULT_BLOCK_LIMIT) {
  const handler = async (ctx) => openCopyCodePicker(ctx, copy, limit);

  pi.registerCommand("copy-code", {
    description: `Pick and copy one of the newest ${limit} assistant fenced code blocks`,
    handler: async (_args, ctx) => handler(ctx),
  });
  pi.registerShortcut(COPY_CODE_SHORTCUT, {
    description: "Pick an assistant fenced code block to copy",
    handler,
  });
}

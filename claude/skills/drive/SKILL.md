---
name: drive
description: "Drive the user's Mac like a person at the keyboard: click, type, scroll and screenshot any desktop app (Buzz, Finder, settings panes) or the user's own logged-in browser (Zen), from the shell. Use when a task needs a UI the CLI or API can't reach, when the user says \"control my laptop\", \"drive the app\", \"use my browser\", or when no computer-use tool is loaded."
---

You **drive** the Mac in a loop of look, act, look: a screenshot shows the screen, you act with `scripts/drive.sh`, and a fresh screenshot proves the action landed. Nothing is assumed done until a screenshot or a read-back shows it.

`D="$HOME/.claude/skills/drive/scripts/drive.sh"`. Run every call outside the command sandbox: `screencapture` returns "could not create image from rect" or a black frame inside it.

## Before the first click

1. **Prefer a cheaper door.** A CLI, API or MCP tool beats the UI: faster, scriptable, verifiable. Drive the UI only for what those refuse (the Buzz CLI can't create channels; a vendor has no API for a setting). Use the CLI to read back what the UI wrote.
2. **Check permissions** once: `$D focus Finder && $D shot /tmp/x.png`. A black image means the screen is locked or Screen Recording is missing; an osascript error mentioning assistive access means Accessibility is missing. Tell the user which one, and wait.
3. **Pick the browser.** For pages behind the user's logins, drive their real browser: `open -a Zen "<url>"`, then `$D focus zen` (its process name), screenshots and clicks. The chrome-devtools MCP opens an isolated Chrome with no logins; use it only for public pages and local files, where its `take_snapshot` and `evaluate_script` beat pixel work.

## The loop

1. `$D focus <App>`, then `$D shot <scratch>/s.png` and read it. Shots land 1 px = 1 point: a full shot's pixel position is the click position, and a region shot's needs the region's X,Y added.
2. Act: `$D click X Y`, `$D paste "text"`, `$D key return`, `$D scroll X Y -600`.
3. Shoot again and check the result. Batch several actions into one script only after one manual pass proved the coordinates, and verify the batch's end state (a count, a list, a CLI read-back).
4. Delete screenshots when the step is done. They hold whatever was on screen.

Text goes in with `paste`, not by typing: macOS autocorrect rewrites typed words ("triager" became "trigger") and keystrokes race the next click. Multi-line content (YAML, Markdown, canvases) uses `paste-file`.

## Secrets on screen

A screenshot you read enters the transcript for good. When a page shows a token, key or webhook secret:

- **Never shoot the region that shows it.** Shoot a crop that excludes it (`$D shot out.png 0.5 X,Y,W,H`), or a whole screen downscaled to 150 px wide, which locates a dialog but can't be read. At 380 px a monospace key in a modal is partly legible. To find a copy button, shoot only the field's far-right edge.
- **Move it by clipboard, unseen:** click the app's copy button, then `umask 077; pbpaste > <scratch>/x.secret`, and paste it onward with `pbcopy < file` + `$D key v command`. Clear the clipboard (`printf x | pbcopy`) and delete the file once it's stored.
- **Check a pasted field without reading it:** shoot just that field and run `$D ink field.png`; a span near zero means empty. `ink` counts dark pixels, so on a dark-mode field it reads the background: check the field's mode first.
- If a secret did reach a screenshot, tell the user plainly and recommend rotating it.

Approval and sign-in buttons for a grant (OAuth "Authorize", device codes, password re-auth) are the user's to press. Open the page, say what it grants, and wait.

## When it misbehaves

Read [`references/gotchas.md`](references/gotchas.md) when a click doesn't land, a field fills wrong, a dialog appears, or an upload or batch partly fails.

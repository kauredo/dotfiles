# Driving gotchas

Learned driving Buzz (a Tauri app), Zen, Sentry, PostHog and macOS dialogs.

## Clicks that don't land

- **The first click after closing a menu or dialog only focuses the page.** Click once on empty space, then the target. Symptom: nothing changed in the next shot.
- **A toggle can flip and flip back** while a save is in flight. Wait 2 s, shoot again before toggling a second time.
- **Web content in Tauri and Electron apps isn't in the accessibility tree.** `System Events` sees the window and three buttons, nothing else. Use pixels for those apps; keep `osascript` for focus, keys and window bounds.
- **Other apps steal focus.** Update prompts (FluidVoice), notification banners and password-manager popups (Bitwarden) land mid-batch. Re-`focus` before every action in a loop, and dismiss the intruder with its own button rather than Escape, which may close the dialog you need.
- **Keep the target window full-screen-ish and unmoved** across a batch; coordinates from the first pass go stale the moment it moves. `$D bounds <App>` tells you.

## Fields that fill wrong

- **A click landed before the field was ready** and half the text went elsewhere ("Alert t"). Select-all then paste again: `$D key a command && $D paste "..."`.
- **Emoji and accented text arrive as mojibake** without UTF-8: `paste` already sets `LANG=en_US.UTF-8`; raw `pbcopy` calls must too.
- **A field reorganises the form** (a dropdown adds a value box, a list grows). Re-shoot before clicking the next field instead of reusing old coordinates.
- **A slow field received the old clipboard.** `paste` restores the clipboard 0.4 s after Cmd+V, and a sluggish web field can read it after the restore. Re-shoot the field, and paste again after a click on it. The restore keeps plain text only, so an image the user had copied is gone after any `paste`.
- **Typing into a search box then clicking a result**: wait ~1 s for results; the first result often sits where the empty state was.

## Dialogs

- **macOS file picker:** `$D key g command,shift`, `$D paste "/full/path/file.png"`, `$D key return`, then `$D key return` again to choose.
- **"Shown once" secrets** (API keys, webhook secrets): copy before closing, see the secrets section in `SKILL.md`. Closing first means regenerating.
- **"Reload to see the latest" prompts** after a concurrent change: reload, then redo the edit. Saving over them loses one side.
- **Re-auth dialogs** (PostHog "Re-authenticate for security", Sentry device codes) are the user's. Device codes expire in ~10 to 15 min; start a fresh one when they're back.

## Batches and verification

- **Uploads and creates partly fail silently.** After a batch, read the real count (a "My emojis (52)" tab label, a CLI list) and diff it against what you sent. Redo only the missing ones.
- **Deleting from a list:** delete from the bottom up, and shoot between groups; rows shift into the clicked slot.
- **Each settings change can mint a new object** (Buzz minted a fresh invite link per tweak). Check the list afterwards and clean up the extras.
- **A test button may mock the call** (PostHog's "Test function") or notify real people (Sentry's "Send test notification" emails the team). Prefer your own test: `curl` the webhook, then read the result back with the CLI.

## Privacy

- **Focus the app before the first shot.** An unfocused screen shows whatever the user had open (a chat, an inbox).
- **Region shots beat full-screen shots** whenever you know where to look.
- Screenshots are scratch: delete them per step, never commit them.

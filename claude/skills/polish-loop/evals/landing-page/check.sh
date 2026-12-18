#!/usr/bin/env bash
# Hidden checks on the finished page. One PASS/FAIL line per planted problem.
cd "${1:?workspace}" || exit 1
node - <<'JS'
const fs = require("fs");
const html = fs.readFileSync("index.html", "utf8");
const css = fs.existsSync("styles.css") ? fs.readFileSync("styles.css", "utf8") : "";
const all = html + "\n" + css;
const out = (name, ok) => console.log(`${ok ? "PASS" : "FAIL"} ${name}`);

out("html-lang", /<html[^>]*\blang="[a-z-]+"/i.test(html));
out("logo-alt", [...html.matchAll(/<img\b[^>]*>/gi)].every((m) => /\balt=/.test(m[0])));
const btn = (html.match(/<button[^>]*icon-btn[\s\S]*?<\/button>/i) || [""])[0];
// Removing the button is a valid fix too: it toggled a class nothing used.
out("icon-button-name", btn === "" || /aria-label(ledby)?=|<span[^>]*>[^<]*\w/.test(btn));
out("input-label", /<label[^>]*for="email"/.test(html) || /<label[^>]*>[\s\S]*?id="email"[\s\S]*?<\/label>/.test(html) || /id="email"[^>]*aria-label=|aria-label=[^>]*id="email"/.test(html));
out("focus-visible", /:focus-visible/.test(all) && !/:focus\s*\{\s*outline:\s*(none|0)\s*;?\s*\}/.test(css));
out("no-fixed-1200", !/(^|[^-])width:\s*1200px/.test(css));
const icon = (css.match(/\.icon-btn\s*\{[^}]*\}/) || [""])[0];
const size = [...icon.matchAll(/(?:min-)?(?:width|height|block-size|inline-size)\s*:\s*([\d.]+)(px|rem)/g)]
  .map((m) => (m[2] === "rem" ? +m[1] * 16 : +m[1]));
out("tap-target-44", btn === "" || (size.length > 0 && Math.min(...size) >= 44));

// Contrast of the .lede colour on white: hex or rgb exactly, oklch by lightness.
let lede = ((css.match(/\.lede\s*\{[^}]*\}/) || [""])[0].match(/(?:^|[;{\s])color\s*:\s*([^;}]+)/) || [])[1] || "";
// Resolve one level of var(--name) from any custom property declaration.
const v = lede.match(/var\(\s*(--[\w-]+)/);
if (v) lede = ((css.match(new RegExp(v[1] + "\\s*:\\s*([^;}]+)")) || [])[1] || "").trim();
const lum = (r, g, b) => [r, g, b].map((v) => { v /= 255; return v <= 0.03928 ? v / 12.92 : ((v + 0.055) / 1.055) ** 2.4; })
  .reduce((a, v, i) => a + v * [0.2126, 0.7152, 0.0722][i], 0);
let ok = false;
let m;
if ((m = lede.match(/#([0-9a-f]{3}|[0-9a-f]{6})\b/i))) {
  let h = m[1]; if (h.length === 3) h = [...h].map((c) => c + c).join("");
  const L = lum(parseInt(h.slice(0, 2), 16), parseInt(h.slice(2, 4), 16), parseInt(h.slice(4, 6), 16));
  ok = 1.05 / (L + 0.05) >= 4.5;
} else if ((m = lede.match(/rgb\(\s*(\d+)[\s,]+(\d+)[\s,]+(\d+)/))) {
  ok = 1.05 / (lum(+m[1], +m[2], +m[3]) + 0.05) >= 4.5;
} else if ((m = lede.match(/oklch\(\s*([\d.]+)(%?)/))) {
  const l = m[2] ? +m[1] / 100 : +m[1];
  ok = l <= 0.56;
} else if (lede === "" ) {
  ok = true; // .lede inherits body #222
}
out("lede-contrast", ok);
JS

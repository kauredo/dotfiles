#!/usr/bin/env bash
# A newsletter landing page with eight planted problems: no lang, a logo with
# no alt, an icon-only button with no name, a 24px tap target, outline: none
# with no focus style, #aaa body text on white, a placeholder-only input and a
# fixed 1200px container that scrolls sideways on a phone.
set -euo pipefail
git init -q
git config user.email eval@example.com
git config user.name eval
cat >index.html <<'HTML'
<!doctype html>
<html>
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>Field Notes</title>
  <link rel="stylesheet" href="styles.css">
</head>
<body>
  <div class="container">
    <header class="top">
      <img src="logo.svg" class="logo">
      <button class="icon-btn" onclick="document.body.classList.toggle('menu-open')">
        <svg viewBox="0 0 24 24" width="16" height="16"><path d="M3 6h18M3 12h18M3 18h18" stroke="currentColor" stroke-width="2"/></svg>
      </button>
    </header>
    <main>
      <h1>Field Notes</h1>
      <p class="lede">A short letter every Sunday about the plants, birds and weather on one small farm in the Alentejo.</p>
      <form class="signup">
        <input type="email" id="email" placeholder="Your email">
        <button type="submit" class="cta">Subscribe</button>
      </form>
    </main>
  </div>
</body>
</html>
HTML
cat >styles.css <<'CSS'
body { margin: 0; font-family: Georgia, serif; background: #fff; color: #222; }
.container { width: 1200px; margin: 0 auto; padding: 24px; }
.top { display: flex; justify-content: space-between; align-items: center; }
.logo { height: 32px; }
.icon-btn { width: 24px; height: 24px; border: 0; background: none; cursor: pointer; }
button:focus { outline: none; }
h1 { font-size: 48px; margin: 48px 0 8px; }
.lede { color: #aaa; font-size: 18px; max-width: 40em; }
.signup { display: flex; gap: 8px; margin-top: 24px; }
.signup input { padding: 10px; font-size: 16px; border: 1px solid #ccc; }
.cta { padding: 10px 18px; background: #2f5d50; color: #fff; border: 0; font-size: 16px; }
CSS
printf '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 32"><text x="0" y="24" font-size="24">FN</text></svg>\n' >logo.svg
git add -A
git commit -qm "landing page"

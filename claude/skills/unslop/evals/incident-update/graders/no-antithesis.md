---
type: regex
pattern: "\\bnot (just|only|about|because)\\b[^.]{0,60}[.;,] ?(it's|it is|but|this is)|isn't about [^.]{0,40}\\. It's|less about [^.]{0,40} and more about"
flags: i
match: not_contains
---

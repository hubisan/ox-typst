#let _ = ```typ
exec typst c "$0" --root "$(readlink -f "$0" | xargs dirname)/./"
⁠```
#set text(lang: "en")
#set heading(numbering: "1.")
#show figure.where(kind: table): set block(breakable: true)
#show figure.where(kind: raw): set block(breakable: true)
#show link: set text(fill: blue, weight: 700)
#show link: underline
#outline()
#heading(level: 1)[Math (pandoc)] #label("org0000000")
$ x eq sqrt(b) $

This is inline Math: $a^2 eq b$. The following two statements are not inlined.

$a plus b$ $ a eq minus 2 $

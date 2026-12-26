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
#heading(level: 1)[Linebreak] #label("org0000000")
This is a line break. #linebreak()
We should also be able to have the two in a row #linebreak()
#linebreak()
#linebreak()
Above there should be empty lines.

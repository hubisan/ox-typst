#let _ = ```typ
exec typst c "$0" --root "$(readlink -f "$0" | xargs dirname)/./"
⁠```
#set text(lang: "en")
#set heading(numbering: "1.")
#show figure.where(kind: table): set block(breakable: true)
#show figure.where(kind: raw): set block(breakable: true)
#show link: set text(fill: blue, weight: 700)
#show link: underline
#outline(title: none, depth: 2)
#heading(level: 1)[A] #label("org0000006")
#heading(level: 2)[A1] #label("org0000003")
#heading(level: 3)[A11] #label("org0000000")
This should not include sections this deep.
#heading(level: 1)[B] #label("org0000009")
#heading(level: 1)[C] #label("org000000c")

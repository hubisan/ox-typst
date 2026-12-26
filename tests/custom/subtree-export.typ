#let _ = ```typ
exec typst c "$0" --root "$(readlink -f "$0" | xargs dirname)/./"
⁠```
#set document(title: [heading level 2])
#set text(lang: "en")
#set heading(numbering: "1.")
#show figure.where(kind: table): set block(breakable: true)
#show figure.where(kind: raw): set block(breakable: true)
#show link: set text(fill: blue, weight: 700)
#show link: underline
#align(center, block(below: 2em)[#text(size: 1.8em, weight: "bold", [heading level 2])])
Content A
#heading(level: 1)[heading relative level 1] #label("org0000000")
Content B

#let _ = ```typ
exec typst c "$0" --root "$(readlink -f "$0" | xargs dirname)/./"
⁠```
#set document(title: [My Cool Typst], author: "Me You")
#set text(lang: "en")
#set heading(numbering: "1.")
#show figure.where(kind: table): set block(breakable: true)
#show figure.where(kind: raw): set block(breakable: true)
#show link: set text(fill: blue, weight: 700)
#show link: underline
#align(center, block(below: 2em)[#text(size: 1.8em, weight: "bold", [My Cool Typst])#parbreak()
Me You])
#outline()
#heading(level: 1)[Section] #label("org0000000")
This should include meta information.

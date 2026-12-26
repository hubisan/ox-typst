#let _ = ```typ
exec typst c "$0" --root "$(readlink -f "$0" | xargs dirname)/./"
⁠```
#set document(title: [Mein #emph[Titel] \u{5b}1\u{5d}], author: "Anna & Bob")
#set text(lang: "en")
#set heading(numbering: "1.")
#show figure.where(kind: table): set block(breakable: true)
#show figure.where(kind: raw): set block(breakable: true)
#show link: set text(fill: blue, weight: 700)
#show link: underline
#align(center, block(below: 2em)[#text(size: 1.8em, weight: "bold", [Mein #emph[Titel] \u{5b}1\u{5d}])#parbreak()
#text(size: 1.3em, [Unter#sub[titel]])#parbreak()
Anna & Bob#parbreak()
26\u{2e} Dezember 2026])
#outline()
#heading(level: 1)[Kapitel] #label("org0000000")
Text

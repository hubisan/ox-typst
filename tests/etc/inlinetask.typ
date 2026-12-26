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
#block(width: 100%, stroke: 0.5pt, inset: 0.6em)[#text(weight: "bold", [TODO]) some tiny task#parbreak()
 #label("org0000000")]
This is a paragraph, it lies outside the inlinetask above.
#block(width: 100%, stroke: 0.5pt, inset: 0.6em)[#text(weight: "bold", [TODO]) some small task#parbreak()
And here is some extra text
 #label("org0000001")]

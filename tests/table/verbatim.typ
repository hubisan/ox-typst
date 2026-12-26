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
#heading(level: 1)[Table] #label("org0000001")
#raw("The following table contains verbatim content")

#figure([#table(columns: 2, align: (right, right, ), table.header([\u{23}A],[#raw("Verbatim")],),
table.hline(),
[1],[2],
[6],[7],
)], caption: [special table]) #label("org0000000")

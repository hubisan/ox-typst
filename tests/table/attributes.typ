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
#figure([#table(columns: (1fr, auto, 2cm), align: (left, right, center, ), stroke: none, table.header([Name],[Wert],[C],),
table.hline(),
[a],[1.5],[x],
table.hline(),
[b],[2],[y],
table.hline(),
)], caption: [Cap]) #label("org0000000")

#ref(label("org0000000"))

#figure([#table(columns: 2, align: (right, right, ), [ohne],[Kopf],
[1],[2],
)]) #label("org0000002")

#figure([#table(columns: 1, align: (right, ), table.hline(),
table.header([h],),
table.hline(),
[1],
)]) #label("org0000003")

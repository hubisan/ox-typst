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
#figure([#table(columns: 5, align: (right, right, right, right, right, ), table.header([A],[B],[C],[D],[E],),
table.hline(),
[1],[2],[3],[4],[5],
[6],[7],[8],[9],[10],
)], caption: [hey caption]) #label("org0000000")

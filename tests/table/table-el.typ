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
#figure([#table(columns: 2, align: left, table.cell(colspan: 1, rowspan: 1)[a\u{5f}b  
       2],
table.cell(colspan: 1, rowspan: 1)[b],
table.cell(colspan: 2, rowspan: 1)[zusammen],
table.cell(colspan: 1, rowspan: 1)[c],
table.cell(colspan: 1, rowspan: 1)[d],
)], caption: [E]) #label("org0000000")

#ref(label("org0000000"))

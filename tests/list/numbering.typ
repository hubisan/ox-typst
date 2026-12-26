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
#enum(enum.item[one],
enum.item[#box(stroke: 0.5pt + rgb(0,0,0), width: 8pt, height: 8pt, align(center, "+"))#h(0.2em) two],
enum.item[three],
)

Text

#enum(enum.item(5)[five],
enum.item[six],
)

Text

#terms(terms.item[term][description],
terms.item[][without term],
)

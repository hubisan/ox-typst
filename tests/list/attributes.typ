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
#list(tight: false, marker: [--], spacing: 2em, 
list.item[a],

list.item[b],

)
#enum(numbering: "a)", start: 3, enum.item[x],
enum.item[y],
)
#terms(separator: [: ], terms.item[k][v],
)

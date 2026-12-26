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
#heading(level: 1)[Plain] #label("org0000000")
#list(
list.item[One],

list.item[Two
#list(
list.item[TwoPointOne],

list.item[TwoPointTwo],

)],

list.item[Three],

)

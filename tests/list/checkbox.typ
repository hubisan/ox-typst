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
#import "@preview/cheq:0.3.0": checklist
#show: checklist
#heading(level: 1)[Checkbox] #label("org0000000")
#list(
list.item[#box(stroke: 0.5pt + rgb(0,0,0), width: 8pt, height: 8pt, align(center, " "))#h(0.2em) One],

list.item[This is different],

list.item[#box(stroke: 0.5pt + rgb(0,0,0), width: 8pt, height: 8pt, align(center, "+"))#h(0.2em) Two],

list.item[#box(stroke: 0.5pt + rgb(0,0,0), width: 8pt, height: 8pt, align(center, "-"))#h(0.2em) Other
#list(
list.item[#box(stroke: 0.5pt + rgb(0,0,0), width: 8pt, height: 8pt, align(center, " "))#h(0.2em) OtherOne],

list.item[#box(stroke: 0.5pt + rgb(0,0,0), width: 8pt, height: 8pt, align(center, "+"))#h(0.2em) OtherTwo],

)],

)

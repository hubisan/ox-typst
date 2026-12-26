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
#heading(level: 1)[Clock] #label("org0000003")
Here we have an example task with time information. Lets see how this is
represented in Typst.
#heading(level: 3)[#text(weight: "bold", [DONE]) Some task #h(1em) #text(size: 0.8em, [other])] #label("org0000000")
#list(
list.item[State \u{22}DONE\u{22}       from \u{22}TODO\u{22}       #datetime(year: 2020, month: 12, day: 7, hour: 2, minute: 26, second: 0).display()],

)

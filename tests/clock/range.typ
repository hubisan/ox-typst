#let _ = ```typ
exec typst c "$0" --root "$(readlink -f "$0" | xargs dirname)/./"
⁠```
#set document(title: [Range], date: datetime(year: 2026, month: 12, day: 26))
#set text(lang: "en")
#set heading(numbering: "1.")
#show figure.where(kind: table): set block(breakable: true)
#show figure.where(kind: raw): set block(breakable: true)
#show link: set text(fill: blue, weight: 700)
#show link: underline
#align(center, block(below: 2em)[#text(size: 1.8em, weight: "bold", [Range])#parbreak()
#datetime(year: 2026, month: 12, day: 26).display()])
#outline()
#heading(level: 1)[Ranges] #label("org0000000")
From #datetime(year: 2026, month: 12, day: 26).display() -- #datetime(year: 2026, month: 12, day: 28).display().

From #datetime(year: 2026, month: 12, day: 26, hour: 10, minute: 0, second: 0).display() -- #datetime(year: 2026, month: 12, day: 26, hour: 11, minute: 30, second: 0).display().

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
#heading(level: 1)[#text(weight: "bold", [TODO]) #box(stroke: 0.5pt, outset: (y: 0.2em), inset: (x: 0.2em), [A]) Aufgabe \u{5b}1\u{2f}2\u{5d} #h(1em) #text(size: 0.8em, [tag\u{5f}1 \u{b7} zwei])] #label("org0000001")
#text(weight: "bold", [DEADLINE:]) #datetime(year: 2026, month: 1, day: 2, hour: 10, minute: 0, second: 0).display() #text(weight: "bold", [SCHEDULED:]) #datetime(year: 2026, month: 1, day: 1).display()#parbreak()
#raw(block: true, "FOO: b\u{22}ar\\n")
#text(weight: "bold", [CLOCK:]) #datetime(year: 2026, month: 1, day: 1, hour: 10, minute: 0, second: 0).display() -- #datetime(year: 2026, month: 1, day: 1, hour: 11, minute: 0, second: 0).display() (1:00)#linebreak()
#text(weight: "bold", [CLOCK:]) #datetime(year: 2026, month: 1, day: 2, hour: 10, minute: 0, second: 0).display()#parbreak()
 #label("org0000000")
Text
#heading(level: 2)[#text(weight: "bold", [DONE]) B] #label("org0000004")
siehe #ref(label("org0000001"))

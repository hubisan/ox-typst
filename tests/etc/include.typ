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
#heading(level: 1)[Fixed Width] #label("org0000000")
#raw(block: false, "This text section uses a fixed-width font.")
#heading(level: 1)[Section] #label("org0000003")
The previous section should contain a fixed width element.

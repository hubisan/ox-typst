#let _ = ```typ
exec typst c "$0" --root "$(readlink -f "$0" | xargs dirname)/./" --input file-0=/black.png
⁠```
#set text(lang: "en")
#set heading(numbering: "1.")
#show figure.where(kind: table): set block(breakable: true)
#show figure.where(kind: raw): set block(breakable: true)
#show link: set text(fill: blue, weight: 700)
#show link: underline
#outline()
#heading(level: 1)[Remote Image] #label("org0000007")
One image should not be inlined, since Typst does not understand the file
ending. The other should be inlined.
#heading(level: 2)[Not Included] #label("org0000000")
#link("file:black.unknown")
#heading(level: 2)[Included] #label("org0000004")
#figure([#image(sys.inputs.file-0)]) #label("org0000003")

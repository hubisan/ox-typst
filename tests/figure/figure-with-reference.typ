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
#heading(level: 1)[Figure] #label("org0000002")
Now lets insert a black rectangle.

#figure([#image(sys.inputs.file-0)], caption: [Wow look at this black rectangle. This is another caption for the same black rectangle.]) #label("org0000000")

Here is a reference to #ref(label("org0000000"))

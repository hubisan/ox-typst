#let _ = ```typ
exec typst c "$0" --root "$(readlink -f "$0" | xargs dirname)/../" --input file-5=/black.png --input file-4=/black.png --input file-3=/black.png --input file-2=/black.png --input file-1=/black.png --input file-0=/black.png
⁠```
#set text(lang: "en")
#set heading(numbering: "1.")
#show figure.where(kind: table): set block(breakable: true)
#show figure.where(kind: raw): set block(breakable: true)
#show link: set text(fill: blue, weight: 700)
#show link: underline
#outline()
#figure(outlined: false, [#image(width: 2cm, alt: "Schwarzes \u{22}Bild\u{22}", fit: "contain", sys.inputs.file-0)], caption: [Bild]) #label("org0000000")

Text #box(image(sys.inputs.file-1)) inline.

Text #box(image(width: 1cm, sys.inputs.file-2)) inline.

#link("https://a.ch")[#figure([#image(sys.inputs.file-3)]) #label("org0000001")]

#figure([#table(columns: 2, align: (left, left, ), [#box(image(sys.inputs.file-4))],[x],
)]) #label("org0000002")

#link("https://a.ch")[#figure([#image(sys.inputs.file-5)], caption: [Linked]) #label("org0000003")]

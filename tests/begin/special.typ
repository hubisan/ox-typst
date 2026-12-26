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
#let caution(title: none, body) = block(fill: yellow, inset: 8pt)[*#title* #body]
#block[Zusammen

#list(
list.item[a],

)
]
#block(breakable: false, fill: red, inset: 8pt)[Rot
]
#metadata(none) #label("org0000000")
#caution(title: [Hallo],)[Achtung
]
#figure([#set align(left)
#block[Notiz
]], caption: [Cap]) #label("org0000002")
#link(label("org0000000"))[w] und #ref(label("org0000002"))

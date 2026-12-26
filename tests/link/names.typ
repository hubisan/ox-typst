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
#metadata(none) #label("org0000000")
#quote(block: true)[Z
]
#figure([#set align(left)
#block[x#linebreak()
#h(1.0em);y]], caption: [Vers]) #label("org0000002")
#metadata(none) #label("org0000004")
#raw(block: false, "fix")
#metadata(none) #label("org0000006")
#align(center)[m
]
#metadata(none) #label("org0000008")
#block[s
]
#link(label("org0000000"))[q] #ref(label("org0000002")) #link(label("org0000004"))[f] #link(label("org0000006"))[c] #link(label("org0000008"))[s]

#metadata(none) #label("org000000a")
A paragraph.

#metadata(none) #label("org000000c")
#list(
list.item[item],

)

#link(label("org000000a"))[p] #link(label("org000000c"))[l]

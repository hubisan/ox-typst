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
#heading(level: 1)[Verse] #label("org0000000")
Here we produce a non formatted and whites pace preserving block.

#block[jaksg  ksgj dkg dfg#linebreak()
dgds#linebreak()
g dfg d#linebreak()
#h(0.5em);g d#linebreak()
#h(0.5em);s fg#linebreak()
#h(0.5em);dsfgdsgdsfg kjdfgdfg#linebreak()
#h(0.5em);df g#linebreak()
#h(0.5em);dsdsfg#linebreak()
#h(0.5em);dsfg dsgds g]

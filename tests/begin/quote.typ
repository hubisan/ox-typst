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
#heading(level: 1)[Quote] #label("org0000006")
#heading(level: 2)[With Attribution] #label("org0000000")
#quote(block: true, attribution: "Albert Einstein")[Everything should be made as simple as possible,
but not any simpler
]
#heading(level: 2)[Without Attribution] #label("org0000003")
#quote(block: true)[Everything should be made as simple as possible,
but not any simpler –  Albert Einstein
]

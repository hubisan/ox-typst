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
#heading(level: 1)[Entities] #label("org0000000")
1\u{a2}.
100\u{20ac}.
1.5em space:\u{2002}\u{2002}\u{2002}here, all three spaces in \u{3d}\u{2002}\u{2002}\u{2002}\u{3d} constitute the entity name.

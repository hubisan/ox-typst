#let _ = ```typ
exec typst c --root .                                  $0
⁠```
#set text(lang: "en")
#set heading(numbering: "1.")
#show figure.where(kind: table): set block(breakable: true)
#show figure.where(kind: raw): set block(breakable: true)
#show link: set text(fill: blue, weight: 700)
#show link: underline
#outline()
#heading(level: 1)[Test Root] #label("org0000000")
When supplying #raw("--root") inside the compile argument, then we should not try to
find the optimal root path. Notice that the new command includes a few
whitespaces.

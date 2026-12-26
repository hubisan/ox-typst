#let _ = ```typ
exec typst c "$0" --root "$(readlink -f "$0" | xargs dirname)/./"
⁠```
#set text(lang: "en")
#set heading(numbering: "1.")
#show link: set text(fill: blue, weight: 700)
#show link: underline
#outline()
#figure([#set align(left)
A #text(weight: "bold", [bold]) line#linebreak()
#h(1.0em);(indented)#linebreak()
#linebreak()
; last]) #label("org0000000")

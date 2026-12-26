#let _ = ```typ
exec typst c "$0" --root "$(readlink -f "$0" | xargs dirname)/./"
⁠```
#set document(title: [Title with #emph[markup], \u{22}quotes\u{22} and a \u{5d}])
#set text(lang: "en")
#set heading(numbering: "1.")
#show link: set text(fill: blue, weight: 700)
#show link: underline
#outline()
#heading(level: 1)[Characters] #label("org0000000")
Unbalanced \u{5d} and \u{5b} brackets, a tilde \u{7e} and a backslash \u{5c} in the text.
\u{3d} This is not a heading.

A path like C:\u{5c}temp\u{5c}new must not get lost.
#heading(level: 1)[Text After Markup] #label("org0000003")
#text(weight: "bold", [Bold])\u{3b} x#super[2]\u{28}y), H#sub[2]\u{2e}x and #underline[underlined]\u{5b}1\u{5d}.
#heading(level: 1)[Caption] #label("org0000007")
#figure([#table(columns: 1, align: (left, ), [a],
)], caption: [Special a#sub[b] \u{23}x \u{5d}]) #label("org0000006")

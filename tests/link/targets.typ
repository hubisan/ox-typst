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
#heading(level: 1)[Section] #label("org0000008")
Refer to #ref(label("org0000000")), #link(label("org0000003"))[1.1] and #link(label("org0000005"))[Unnumbered].
#heading(level: 2)[Subsection] #label("org0000000")
#metadata(none) #label("org0000003") A target at the start of a paragraph.
#heading(level: 1, outlined: false, numbering: none)[Unnumbered] #label("org0000005")
A #metadata(none) #label("org000000b") target, see #link(label("org000000b"))[second].

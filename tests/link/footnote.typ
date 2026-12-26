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
#heading(level: 1)[Footnote] #label("org0000003")
#list(
list.item[Lets reference our definition #footnote(label("A"))],

list.item[COOL INLINE #footnote[ This is the inline definition of this footnote]],

list.item[COOL ELSE #footnote[ a definition] #label("ANYTHING")],

list.item[COOL TEST #footnote[ a definition with \u{23}1] #label("ANYTHING")],

)
#heading(level: 2)[Definitions] #label("org0000000")
#hide[#footnote[Let #raw("A") be defined here.] #label("A")]

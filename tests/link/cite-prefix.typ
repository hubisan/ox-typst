#let _ = ```typ
exec typst c "$0" --root "$(readlink -f "$0" | xargs dirname)/./" --input file-0=/cite.bib
⁠```
#set text(lang: "en")
#set heading(numbering: "1.")
#show figure.where(kind: table): set block(breakable: true)
#show figure.where(kind: raw): set block(breakable: true)
#show link: set text(fill: blue, weight: 700)
#show link: underline
#outline()
Text see #cite(label("OTHER"), supplement: [p. 5]) also #cite(label("DUMMY:1"), supplement: [#text(weight: "bold", [bold])]) and
common pre #cite(label("OTHER")) end.

#bibliography(style: "apa", (sys.inputs.file-0))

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
#heading(level: 1)[Escape Sequences] #label("org0000001")
#figure([#raw(block: true, lang: "python", "print(\u{22}a\\tb\\n\u{22})")]) #label("org0000000")

Inline #raw("\\n") and #raw(block: false, "C:\\new").
#heading(level: 1)[Without Language] #label("org0000005")
#figure([#raw(block: true, "no language")]) #label("org0000004")
#heading(level: 1)[Example] #label("org0000009")
#figure([#raw(block: true, "  indented
example")]) #label("org0000008")
#heading(level: 1)[Tab Size] #label("org000000d")
#figure([#raw(block: true, tab-size: 4, lang: "c", "int a;")]) #label("org000000c")
#heading(level: 1)[Code Reference] #label("org0000011")
#figure([#raw(block: true, lang: "emacs-lisp", "(foo)
(bar)")]) #label("org0000010")

See line 1.

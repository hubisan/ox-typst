;;; ox-typst.el --- Typst Back-End for Org Export Engine -*- lexical-binding: t; -*-

;; Copyright (C) 2023-2025 Jonas Meurer

;; Author: Jonas Meurer
;; Keywords: text, wp, org, typst
;; URL: https://github.com/hubisan/ox-typst
;; Package-Version: 0.1.0
;; Package-Requires: ((emacs "30.1") (org "9.7"))

;; This file is not part of GNU Emacs.

;; This program is free software; you can redistribute it and/or modify
;; it under the terms of the GNU General Public License as published by
;; the Free Software Foundation, either version 3 of the License, or
;; (at your option) any later version.

;; This program is distributed in the hope that it will be useful,
;; but WITHOUT ANY WARRANTY; without even the implied warranty of
;; MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
;; GNU General Public License for more details.

;; You should have received a copy of the GNU General Public License
;; along with this program.  If not, see <https://www.gnu.org/licenses/>.

;;; Commentary:
;;
;; Exports Org files to Typst.  Used with the `org-export-dispatch' command.

;;; Code:

(require 'ox)
(require 'org-element)
(require 'dom)

(declare-function table-recognize "table" (&optional arg))
(declare-function table-generate-source "table"
                  (language &optional dest-buffer caption))

;; Variables

(defcustom org-typst-process "typst c \"%s\""
  "Format string for the command to process a Typst file to a PDF file.

The string is formatted with the file path of the Typst file.  The resulting
string must be a valid shell command, including a program name or a valid file
path to a Typst binary.  It is recommended to put the file path in quotes,
like the default value does.

Check the documentation of your Typst version for supported arguments."
  :type 'string
  :group 'org-typst-export)

(defcustom org-typst-remove-typst-file nil
  "Non-nil means delete the Typst file after a successful export to PDF.

If Typst reports an error, the file is kept to be able to look into it.  An
export to a Typst file is not affected."
  :type 'boolean
  :group 'org-typst-export)

(defcustom org-typst-unordered-list-checkbox-rendering 'inline
  "How checkboxes in unordered lists are rendered.

  `inline' (default) All items are emitted as a single #list()
    block. Checkboxes are rendered using the Typst code defined in
    `org-typst-checkbox-symbols' and prepended to each item's content.

  `inline-plain' Like `inline', but checkboxes are emitted as simple text
    markers ([X], [-], [ ]). This is ideal for Typst packages like \"cheq\"
    which scan the document's plain text for these specific patterns.

  `inline-raw' Like `inline', but checkboxes are wrapped in Typst's #raw()
    function. This ensures they are rendered in monospace, equivalent to
    using backticks in Typst.

  `marker' Each item is wrapped in its own #list() call and the checkbox symbol
    from `org-typst-checkbox-symbols' is passed via Typst's marker
    attribute. Vertical spacing between items may appear excessive."
  :group 'org-export-typst
  :type '(choice (const :tag "Inline – custom symbols" inline)
                 (const :tag "Inline – plain text" inline-plain)
                 (const :tag "Inline – #raw() (monospace)" inline-raw)
                 (const :tag "Marker – separate #list() calls" marker)))

;; TODO: Maybe use a different way to display checkboxes. Unicode most
;; likely wont work since there are no three checkbox like symbols
;; which share the same size.
(defcustom org-typst-checkbox-symbols
  '((on . "#box(stroke: 0.5pt + rgb(0,0,0), width: 8pt, height: 8pt, align(center, \"+\"))")
    (off . "#box(stroke: 0.5pt + rgb(0,0,0), width: 8pt, height: 8pt, align(center, \" \"))")
    (trans . "#box(stroke: 0.5pt + rgb(0,0,0), width: 8pt, height: 8pt, align(center, \"-\"))"))
  "Mapping for different checkbox types to Typst code.

Changing the properties results in a appearance change of all
checkboxes that kind across the document."
  :type '(alist :key-type (symbol :tag "Kind of checkbox")
                :value-type (string :tag "Typst representation of that checkbox"))
  :group 'org-export-typst)

(defcustom org-typst-language-mapping '(("elisp" . "lisp"))
  "Maps language tag from Org-Mode to another.

Typst might not understand the language tag provided by
Org-Mode.  Instead map the tag to an alternative tag."
  :type (list 'string)
  :group 'org-export-typst)

(defcustom org-typst-format-drawer-function (lambda (_ contents) contents)
  "Function called to format a drawer in Typst code.

The function must accept two parameters:
  NAME      the drawer name, like \"LOGBOOK\"
  CONTENTS  the contents of the drawer.

The function should return the string to be exported.

The default function simply returns the value of CONTENTS."
  :type 'function
  :group 'org-export-typst)

(defcustom org-typst-format-headline-function
  #'org-typst-format-headline-default
  "Function called to format the text of a headline in Typst code.

The function must accept six parameters:
  TODO      the todo keyword (string or nil)
  TODO-TYPE the todo type (symbol: `todo', `done', nil)
  PRIORITY  the priority of the headline (integer or nil)
  TITLE     the title of the headline (string)
  TAGS      the tags (list of strings or nil)
  INFO      the export options (plist)

The strings are valid Typst code.  The function should return the content of the
heading."
  :type 'function
  :group 'org-export-typst)

(defcustom org-typst-format-title-function #'org-typst-format-title-default
  "Function called to format the title block in Typst code.

The function must accept five parameters:
  TITLE     the title of the document (string)
  SUBTITLE  the subtitle (string or nil)
  AUTHOR    the author (string or nil)
  DATE      the date (string or nil)
  INFO      the export options (plist)

The strings are valid Typst code.  The function should return the string to be
exported.  It is only called if the document has a title and the option `title'
is not nil.  If the value is nil, then no title block is exported, for example
because a Typst template already contains one."
  :type '(choice (function :tag "Format function")
                 (const :tag "No title block" nil))
  :group 'org-export-typst)

(defcustom org-typst-special-block-functions nil
  "Maps the type of a special block to the name of a Typst function.

For example, with (\"warning\" . \"caution\") the block #+begin_warning is
exported as #caution[...].  The function has to be defined or imported in the
document.  The attribute `:function' overrides the function for a single block.
Blocks without a function are exported as #block[...]."
  :type '(alist :key-type (string :tag "Block type")
                :value-type (string :tag "Typst function"))
  :group 'org-export-typst)

(defcustom org-typst-format-inlinetask-function
  #'org-typst-format-inlinetask-default
  "Function called to format an inlinetask in Typst code.

The function must accept seven parameters:
  TODO      the todo keyword (string or nil)
  TODO-TYPE the todo type (symbol: `todo', `done', nil)
  PRIORITY  the inlinetask priority (integer or nil)
  NAME      the inlinetask name (string)
  TAGS      the inlinetask tags (list of strings or nil)
  CONTENTS  the contents of the inlinetask (string or nil)
  INFO      the export options (plist)

The function should return the string to be exported."
  :type 'function
  :group 'org-export-typst)

(defcustom org-typst-export-buffer-major-mode nil
  "Set the major-mode for buffer created by Org export.

When an Org file is exported to a buffer, the specified major-mode is
automatically enabled.  This is required, if the name of the created buffer does
not have the correct suffix.  Emacs is not able to auto-load the correct
major-mode."
  :type 'symbol
  :group 'org-export-typst)

(defcustom org-typst-export-buffer-name "*Org Typst Export*"
  "Name of the output buffer for exporting."
  :type 'string
  :group 'org-export-typst)

(defcustom org-typst-heading-numbering "1."
  "Default numbering for headline used for the generated document.

This can be one of the following:
  - A string: A Typst numbering pattern (e.g., \"1.\", \"1.1\", or \"(I)\").
  - The symbol `none': Explicitly disables numbering in the Typst output.
  - nil: No numbering command is inserted by the exporter at all,
    allowing you to manage numbering via a custom Typst template.

This setting maps to the \"#set heading(numbering: ...)\" command in Typst,
<https://typst.app/docs/reference/model/numbering/>."
  :type '(choice
          (string :tag "Typst Numbering Pattern" :value "1.")
          (const :tag "Explicitly Disable Numbering (none)" none)
          (const :tag "No Default (Inherit from Template)" nil))
  :group 'org-export-typst)

(defcustom org-typst-inline-image-rules
  `(("file" . ,(rx "." (or "jpeg" "jpg" "png" "svg" "webp" "gif") eos))
    ("https" . ,(rx "." (or "jpeg" "jpg" "png" "svg" "webp" "gif") eos)))
  "Rules characterizing image files that can be inlined into Typst.

A rule consists in an association whose key is the type of link to consider, and
value is a regexp that will be matched against link's path.

Supported formats are PNG, JPEG, GIF, WebP, and SVG.
See <https://typst.app/docs/reference/visualize/image/> for details."
  :group 'org-export-typst
  :type '(alist :key-type (string :tag "Type")
                :value-type (regexp :tag "Path")))

(defcustom org-typst-from-latex-fragment #'org-typst-from-latex-with-naive
  "Defines the way the Typst transforms LaTeX fragments into Typst code.

If nil, then the all LaTeX fragment will be ignored.  Otherwise, the provided
function is called with a single argument, the raw LaTeX fragment as a string."
  :type 'function
  :group 'org-export-typst)

(defcustom org-typst-from-latex-environment #'org-typst-from-latex-with-naive
  "Defines the way the Typst transforms LaTeX fragments into Typst code.

See `org-typst-latex-fragment' for documentation. Has the same behavior, except
it is used to translate LaTeX environments instead of fragments."
  :type 'function
  :group 'org-export-typst)

(defcustom org-typst-src-apply-theme-color nil
  "Specify the behavior for applying custom theme colors to src-bocks.

When providing a custom theme through `org-typst-src-themes', the foreground and
background colors are ignored by Typst.  According to the documentation, the
user has to apply these colors by them self.  Setting this variable accordingly,
will result in `ox-typst' to apply the colors to the code block."
  :type '(choice
          (const :tag "None" nil)
          (const :tag "Foreground only" foreground)
          (const :tag "Background only" background)
          (const :tag "Both" t))
  :group 'org-export-typst)

(defcustom org-typst-default-header "#show link: set text(fill: blue, weight: 700)
#show link: underline"
  "Specify the default Typst content before any other content."
  :type 'string
  :group 'org-export-typst)

(defvar org-typst--file-paths nil
  "List of file paths used by the Org file.")

;; Export
(org-export-define-backend 'typst
  '((bold . org-typst-bold)
    (center-block . org-typst-center-block)
    (clock . org-typst-clock)
    (code . org-typst-code)
    (drawer . org-typst-drawer)
    (dynamic-block . org-typst-dynamic-block)
    (entity . org-typst-entity)
    (example-block . org-typst-example-block)
    (export-block . org-typst-export-block)
    (export-snippet . org-typst-export-snippet)
    (fixed-width . org-typst-fixed-width)
    (footnote-definition . org-typst-footnote-definition)
    (footnote-reference . org-typst-footnote-reference)
    (headline . org-typst-headline)
    (horizontal-rule . org-typst-horizontal-rule)
    (inline-src-block . org-typst-inline-src-block)
    (inlinetask . org-typst-inlinetask)
    (italic . org-typst-italic)
    (item . org-typst-item)
    (keyword . org-typst-keyword)
    (latex-environment . org-typst-latex-environment)
    (latex-fragment . org-typst-latex-fragment)
    (line-break . org-typst-line-break)
    (link . org-typst-link)
    (node-property . org-typst-node-property)
    (paragraph . org-typst-paragraph)
    (plain-list . org-typst-plain-list)
    (plain-text . org-typst-plain-text)
    (planning . org-typst-planning)
    (property-drawer . org-typst-property-drawer)
    (quote-block . org-typst-quote-block)
    (radio-target . org-typst-radio-target)
    (section . org-typst-section)
    (special-block . org-typst-special-block)
    (src-block . org-typst-src-block)
    (statistics-cookie . org-typst-statistics-cookie)
    (strike-through . org-typst-strike-through)
    (subscript . org-typst-subscript)
    (superscript . org-typst-superscript)
    (table . org-typst-table)
    (table-cell . org-typst-table-cell)
    (table-row . org-typst-table-row)
    (target . org-typst-target)
    (template . org-typst-template)
    (timestamp . org-typst-timestamp)
    (underline . org-typst-underline)
    (verbatim . org-typst-verbatim)
    (verse-block . org-typst-verse-block))
  :filters-alist '((:filter-parse-tree . org-typst-image-link-filter))
  :menu-entry
  '(?y "Export to Typst"
       ((?F "As Typst buffer" org-typst-export-as-typst)
        (?f "As Typst file" org-typst-export-to-typst)
        (?p "As PDF file" org-typst-export-to-pdf)
        (?o "As PDF file and open"
	    (lambda (a s v b)
	      (if a (org-typst-export-to-pdf t s v b)
		(org-open-file (org-typst-export-to-pdf nil s v b)))))))
  :options-alist
  '((:typst-format-drawer-function nil nil org-typst-format-drawer-function)
    (:typst-header "TYPST_HEADER" nil org-typst-default-header newline)
    (:subtitle "SUBTITLE" nil nil parse)
    (:typst-format-title-function nil nil org-typst-format-title-function)
    (:typst-format-headline-function nil nil org-typst-format-headline-function)
    (:typst-format-inlinetask-function nil
                                       nil
                                       org-typst-format-inlinetask-function)))

;; Filter
(defun org-typst-image-link-filter (data _backend info)
  "Turn links to images in link descriptions in DATA into links.
INFO is the export state."
  (org-export-insert-image-links data info org-typst-inline-image-rules))

;; Transpile
(defun org-typst-bold (_bold contents _info)
  (format "#text(weight: \"bold\", [%s])" contents))

(defun org-typst-center-block (center-block contents info)
  (org-typst--anchor (format "#align(center)[%s]" contents) center-block info))

(defun org-typst-clock (clock _contents info)
  (let ((timestamp (org-element-property :value clock))
        (duration (org-element-property :duration clock)))
    (concat "#text(weight: \"bold\", [CLOCK:]) "
            (when timestamp (org-typst-timestamp timestamp nil info))
            (when duration (format " (%s)" duration))
            ;; NOTE: do not merge the last one with the following paragraph.
            (if (org-element-type-p (org-export-get-next-element clock info)
                                    'clock)
                "#linebreak()"
              "#parbreak()"))))

(defun org-typst-code (code _contents info)
  (when-let* ((code-text (org-element-property :value code)))
    (org-typst--raw code-text code info)))

(defun org-typst-drawer (drawer contents info)
  (let* ((name (org-element-property :drawer-name drawer))
         (output (funcall (plist-get info :typst-format-drawer-function)
                          name contents)))
    (org-typst--label output drawer info)))

(defun org-typst-dynamic-block (_dynamic-block contents _info)
  contents)

(defun org-typst-entity (entity _contents _info)
  (string-join
   (seq-map (lambda (c) (format "\\u{%x}" c))
            (org-element-property :utf-8 entity))
   ""))

(defun org-typst-example-block (example-block _contents info)
  (org-typst--raw (org-typst--format-code example-block)
                  example-block info nil t))

(defun org-typst-export-block (export-block _contents _info)
  (when (member (org-element-property :type export-block) '("TYPST" "TYP"))
    (org-remove-indentation (org-element-property :value export-block))))

(defun org-typst-export-snippet (export-snippet _contents _info)
  (when (eq (org-export-snippet-backend export-snippet) 'typst)
    (org-element-property :value export-snippet)))

(defun org-typst-fixed-width (fixed-width _contents info)
  (org-typst--anchor
   (org-typst--raw (org-element-property :value fixed-width) fixed-width info)
   fixed-width info))

(defun org-typst-footnote-definition (footnote-definition contents _info)
  (format "#hide[#footnote[%s] #label(%s)]"
          (org-trim contents)
          (org-typst--as-string
           (org-element-property :label footnote-definition))))

(defun org-typst-footnote-reference (footnote-reference contents _info)
  (let ((label (org-element-property :label footnote-reference)))
    (pcase (org-element-property :type footnote-reference)
      ('standard (format "#footnote(label(%s))" (org-typst--as-string label)))
      ('inline (if label
                   (format "#footnote[%s] #label(%s)"
                           contents
                           (org-typst--as-string label))
                 (format "#footnote[%s]" contents)))
      (_ nil))))

(defun org-typst-headline (headline contents info)
  (let ((level (org-export-get-relative-level headline info))
        (text (apply (plist-get info :typst-format-headline-function)
                     (append (org-typst--headline-parts headline info)
                             (list info)))))
    (concat
     (format "#heading(level: %s%s)[%s]"
             level
             (if (or (org-export-excluded-from-toc-p headline info)
                     (not (org-export-numbered-headline-p headline info)))
                 ", outlined: false, numbering: none"
               "")
             text)
     (org-typst--label nil headline info)
     "\n"
     contents)))

(defun org-typst-horizontal-rule (_horizontal-rule _contents _info)
  "#line(length: 100%)")

(defun org-typst-inline-src-block (inline-src-block _contents info)
  (when-let* ((code (org-element-property :value inline-src-block))
              (lang (org-element-property :language inline-src-block)))
    (org-typst--raw code inline-src-block info lang)))

(defun org-typst-inlinetask (inlinetask contents info)
  (apply (plist-get info :typst-format-inlinetask-function)
         (append (org-typst--headline-parts inlinetask info)
                 (list (org-typst--label contents inlinetask info) info))))

(defun org-typst-italic (_italic contents _info)
  (format "#emph[%s]" contents))

(defun org-typst-item (item contents info)
  "Transcode an ITEM element from Org to Typst.
CONTENTS holds the transcoded item content.  INFO is a plist with
contextual information.

Checkboxes are prepended to the content as specified by
`org-typst-unordered-list-checkbox-rendering'.  The exception are unordered
lists with the value `marker': only the bare content is returned, since the
enclosing #list() with the marker is built by `org-typst-plain-list'."
  (let* ((type (org-element-property :type (org-export-get-parent item)))
         (body (org-trim (or contents "")))
         (content (concat (org-typst--checkbox item) body)))
    (pcase type
      ('unordered
       (if (eq org-typst-unordered-list-checkbox-rendering 'marker)
           body
         (format "list.item[%s]," content)))
      ;; NOTE: Typst counts on its own, only an explicit counter like [@5] has
      ;; to be set.
      ('ordered (let ((counter (org-element-property :counter item)))
                  (format "enum.item%s[%s],"
                          (if counter (format "(%s)" counter) "")
                          content)))
      ('descriptive (format "terms.item[%s][%s],"
                            (org-export-data (org-element-property :tag item)
                                             info)
                            content)))))

(defun org-typst-keyword (keyword _contents info)
  (let ((key (org-element-property :key keyword))
        (value (org-element-property :value keyword)))
    (cond
     ((string-equal key "TYPST") value)
     ((string-equal key "TYP") value)
     ((string-equal key "TOC")
      (cond
       ((string-match-p "\\<headlines\\>" value)
        (let* ((localp (string-match-p "\\<local\\>" value))
               (parent (org-element-lineage keyword 'headline))
               (level (if (not (and localp parent))
                          0
                        (org-export-get-relative-level parent info)))
               (depth
                (and (string-match "\\<[0-9]+\\>" value)
                     (+ (string-to-number (match-string 0 value)) level))))
          (if (and localp parent)
              (format "#context {
  let before = query(
    selector(heading).before(here(), inclusive: true),
  )
  let elm = before.pop()
  let after_elements = query(
    heading.where(outlined: true).after(here(), inclusive: true),
  )
  let next_maybe = after_elements.find(it => it.level <= elm.level)
  let next = if next_maybe == none {
    after_elements.pop()
  } else {
    next_maybe
  }
  outline(
    title: none,
    depth: %s,
    target: heading.where(outlined: true).after(
      elm.location(),
      inclusive: false,
    ).and(
      heading.where(outlined: true).before(
        next.location(),
        inclusive: next_maybe == none,
      ),
    ),
  )
}" (if depth depth "none"))
            (if depth
                (format "#outline(title: none, depth: %s)" depth)
              "#outline(title: none)"))))
       ((string-match-p "\\<figures\\>" value)
        "#outline(title: none, target: figure.where(kind: image))")
       ((string-match-p "\\<tables\\>" value)
        "#outline(title: none, target: figure.where(kind: table))")
       ((string-match-p "\\<listings\\>" value)
        "#outline(title: none, target: figure.where(kind: raw))"))))))

(defun org-typst-line-break (_line-break _contents _info)
  "#linebreak()\n")

(defun org-typst-link (link contents info)
  (let (;; NOTE: Typst is a bit picky about labels inside headlines. If we point
        ;; to an element inside a headline, we need to point to the headline
        ;; instead. Most of the time this is what you want, but it might not be
        ;; correct.
        (resolve-headline-friendly
         (lambda (target)
           (let ((parent (org-element-parent-element target)))
             (if (and (not (org-element-type-p target 'headline))
                      (org-element-type-p parent 'headline))
                 (org-export-get-reference parent info)
               (org-export-get-reference target info))))))
    (cond
     ((org-export-inline-image-p link org-typst-inline-image-rules)
      (let ((image (format "image(%s%s)"
                           (org-typst--arguments
                            (org-element-parent-element link)
                            '(:width :height :alt :fit :scaling))
                           (org-typst--as-typst-path
                            (org-element-property
                             :path (org-export-link-localise link))))))
        (if (org-typst--standalone-image-p link)
            (org-typst--figure (concat "#" image) link info)
          (format "#box(%s)" image))))
     ((equal (org-element-property :type link) "radio")
      (when-let* ((target (org-export-resolve-radio-link link info))
                  (ref (funcall resolve-headline-friendly target)))
        (format "#link(label(%s))[%s]"
                (org-typst--as-string ref)
                (org-trim contents))))
     ((member (org-element-property :type link) '("custom-id" "id" "fuzzy"))
      (let* ((target (org-export-resolve-link link info))
             (link-path (org-typst--as-string
                         (funcall resolve-headline-friendly target))))
        (if contents
            (format "#link(label(%s))[%s]" link-path (org-trim contents))
          (org-typst--reference target link-path info))))
     ((equal (org-element-property :type link) "coderef")
      (let ((path (org-element-property :path link)))
        (format (org-export-get-coderef-format path contents)
                (org-export-resolve-coderef path info))))
     ;; Other like HTTP (external)
     (t
      (let ((link-typst (org-typst--as-string (org-element-property :raw-link link))))
        (if contents
            (format "#link(%s)[%s]" link-typst (org-trim contents))
          (format "#link(%s)" link-typst)))))))

(defun org-typst-node-property (node-property _contents _info)
  (let ((value (org-element-property :value node-property)))
    (concat (org-element-property :key node-property) ":"
            (when value (concat " " value)))))

(defun org-typst-paragraph (paragraph contents info)
  ;; An image has already the label of the paragraph.
  (if (org-typst--image-paragraph-p paragraph info)
      contents
    (org-typst--anchor contents paragraph info)))

(defun org-typst-plain-list (plain-list contents info)
  "Transcode a PLAIN-LIST element from Org to Typst.
CONTENTS holds the transcoded list items.  INFO is a plist with
contextual information.

Unordered lists are handled according to
`org-typst-unordered-list-checkbox-rendering': `inline', `inline-plain' and
`inline-raw' emit a single #list() block; `marker' wraps each item in its own
#list() call."
  (let ((arguments
         (org-typst--arguments
          plain-list
          (pcase (org-element-property :type plain-list)
            ('unordered '(:tight :marker :indent :body-indent :spacing))
            ('ordered '(:tight :numbering :start :full :reversed :indent
                               :body-indent :spacing :number-align))
            (_ '(:tight :separator :indent :hanging-indent :spacing))))))
    (org-typst--anchor
     (pcase (org-element-property :type plain-list)
       ('unordered
        (if (not (eq org-typst-unordered-list-checkbox-rendering 'marker))
            (format "#list(%s\n%s\n)"
                    arguments
                    (mapconcat (lambda (item)
                                 (org-export-data item info))
                               (org-element-contents plain-list)
                               "\n"))
          (mapconcat
           (lambda (item)
             (when (eq (car item) 'item)
               (let ((marker (cdr (assoc (org-element-property :checkbox item)
                                         org-typst-checkbox-symbols)))
                     (item-content (org-trim (org-export-data item info))))
                 (if marker
                     (format "#list(marker: [%s], %slist.item[%s])"
                             marker arguments item-content)
                   (format "#list(%slist.item[%s])" arguments item-content)))))
           (cdr plain-list))))
       ('ordered (format "#enum(%s%s)" arguments contents))
       ('descriptive (format "#terms(%s%s)" arguments contents))
       (_ nil))
     plain-list info)))

(defun org-typst-plain-text (contents info)
  (let ((with-smart-quotes (plist-get info :with-smart-quotes))
        (output contents))
    (when with-smart-quotes
      (setq output (org-export-activate-smart-quotes output :typst info contents)))
    (when (plist-get info :with-special-strings)
      (setq output
            (replace-regexp-in-string
             "\\\\-\\|-+"
             (lambda (match)
               (pcase match
                 ("\\-" "\u00ad")
                 ("--" "–")
                 ("---" "—")
                 (_ match)))
             output t t)))
    ;; NOTE: text following a function call must not continue the expression, as
    ;; in #sub[2](x), #sub[2].x or #sub[2];
    (replace-regexp-in-string
     "\\`\\(?:[(;]\\|\\.[[:alpha:]]\\)"
     (lambda (match)
       (format "\\u{%x}%s" (aref match 0) (substring match 1)))
     ;; NOTE: a number at the start of a line is not the item of a list.
     (replace-regexp-in-string
      "^[ \t]*[0-9]+\\(\\.\\)\\(?:[ \t]\\|$\\)" "\\u{2e}"
      (org-typst--escape
       ;; NOTE: the backslash must be first, the others are replaced with one.
       `("\\" "#" "$" "*" "/" "@" "<" ">" "_" "`" "+" "-" "[" "]" "~" "="
         ,@(when (not with-smart-quotes)
             '("\"" "'"))
         ;; Typst converts three dots to an ellipsis.
         ,@(unless (plist-get info :with-special-strings)
             '(".")))
       output)
      nil t 1)
     nil t)))

(defun org-typst-planning (planning _contents info)
  (concat
   (mapconcat
    (lambda (entry)
      (format "#text(weight: \"bold\", [%s]) %s" (car entry)
              (org-typst-timestamp (cdr entry) nil info)))
    (seq-filter
     #'cdr
     `((,org-closed-string . ,(org-element-property :closed planning))
       (,org-deadline-string . ,(org-element-property :deadline planning))
       (,org-scheduled-string . ,(org-element-property :scheduled planning))))
    " ")
   ;; NOTE: do not merge it with the following paragraph.
   "#parbreak()"))

(defun org-typst-property-drawer (_property-drawer contents _info)
  (when (org-string-nw-p contents)
    (format "#raw(block: true, %s)" (org-typst--as-string contents))))

(defun org-typst-quote-block (quote-block contents info)
  (let ((attribution (org-export-read-attribute
                      :attr_typst
                      quote-block
                      :author)))
    (when contents
      (org-typst--captioned
       (format "#quote(block: true%s)[%s]"
               (if attribution
                   (format ", attribution: %s"
                           (org-typst--as-string attribution))
                 "")
               contents)
       quote-block
       info))))

(defun org-typst-radio-target (radio-target text info)
  (org-typst--label text radio-target info))

(defun org-typst-section (_section contents _info)
  contents)

(defun org-typst-special-block (special-block contents info)
  "Transcode a SPECIAL-BLOCK element from Org to Typst.
CONTENTS holds the content of the block.  INFO is the export state.  See
`org-typst-special-block-functions' for the used Typst function."
  (let* ((type (org-element-property :type special-block))
         (function (or (org-export-read-attribute
                        :attr_typst special-block :function)
                       (cdr (assoc-string
                             type org-typst-special-block-functions t))))
         (arguments (if function
                        (org-export-read-attribute
                         :attr_typst special-block :arguments)
                      (org-typst--arguments
                       special-block
                       '(:width :height :breakable :fill :stroke :radius :inset
                                :outset :spacing :above :below :clip :sticky))))
         (block (format "#%s%s[%s]"
                        (or function "block")
                        (if (org-string-nw-p arguments)
                            (format "(%s)" (string-remove-suffix ", " arguments))
                          "")
                        (or contents ""))))
    (org-typst--captioned block special-block info)))

(defun org-typst-src-block (src-block _contents info)
  (let ((code (org-typst--format-code src-block))
        (lang (org-element-property :language src-block)))
    (when (org-string-nw-p code)
      (org-typst--raw code src-block info lang t))))

(defun org-typst-statistics-cookie (statistics-cookie _contents info)
  (org-typst-plain-text (org-element-property :value statistics-cookie) info))

(defun org-typst-strike-through (_strike-through contents _info)
  (format "#strike[%s]" contents))

(defun org-typst-subscript (_subscript contents _info)
  (format "#sub[%s]" contents))

(defun org-typst-superscript (_superscript contents _info)
  (format "#super[%s]" contents))

(defun org-typst-table (table contents info)
  (when-let* ((columns (cdr (org-export-table-dimensions table info))))
    (if (eq (org-element-property :type table) 'org)
        ;;org
        (org-typst--figure
         (format "#table(%s%s)"
                 (org-typst--arguments
                  table
                  '(:columns :align :rows :stroke :fill :inset :gutter
                             :column-gutter :row-gutter)
                  (list :columns (number-to-string columns)
                        :align (org-typst--table-alignment table info)))
                 contents)
         table
         info)
      (org-typst--table.el table info))))

(defun org-typst-table-cell (_table-cell contents _info)
  (format "[%s]," (or contents "")))

(defun org-typst-table-row (table-row contents info)
  (if (eq (org-element-property :type table-row) 'rule)
      "table.hline(),"
    (concat
     (when (org-export-table-row-starts-header-p table-row info)
       "table.header(")
     contents
     (when (org-export-table-row-ends-header-p table-row info)
       "),"))))

(defun org-typst-target (target _contents info)
  ;; NOTE: a label needs an element to attach to.
  (org-typst--label "#metadata(none)" target info))

(defun org-typst-template (contents info)
  "Return complete document string after Typst conversion.
CONTENTS is the transcoded contents string.  INFO is a plist holding
export options.  Handles the global document structure including
`#set document' rules for title, author, and date, language settings,
heading numbering, and the table of contents."
  (let ((title (org-string-nw-p (org-export-data (plist-get info :title) info)))
        (author (when (plist-get info :with-author)
                  (org-string-nw-p
                   (org-element-interpret-data (plist-get info :author)))))
        (language (plist-get info :language))
        (email (when (plist-get info :with-email)
                 (plist-get info :email)))
        (toc (plist-get info :with-toc))
        ;; NOTE: Typst only accepts a datetime, free text is no valid date.
        (date (when-let* ((date (car-safe (plist-get info :date)))
                          ((org-element-type-p date 'timestamp))
                          (datetime (org-typst--timestamp date nil)))
                (string-remove-suffix
                 ".display()" (string-remove-prefix "#" datetime))))
        (typst-header (plist-get info :typst-header)))
    (concat
     (format "#let _ = ```typ
exec %s
⁠```\n" (org-typst--generate-command (plist-get info :input-file) t))
     (when-let* ((arguments
                  (delq nil
                        (list
                         (when title (format "title: [%s]" title))
                         (when date (concat "date: " date))
                         (when author
                           (format "author: %s"
                                   (org-typst--as-string
                                    (if (org-string-nw-p email)
                                        (format "%s <%s>" author email)
                                      author))))))))
       (format "#set document(%s)\n" (string-join arguments ", ")))
     (when language (format "#set text(lang: \"%s\")\n" language))
     (when org-typst-heading-numbering
       (format "#set heading(numbering: %s)\n"
               (org-typst--as-string org-typst-heading-numbering)))
     ;; NOTE: otherwise the content overflows the page.
     "#show figure.where(kind: table): set block(breakable: true)\n"
     "#show figure.where(kind: raw): set block(breakable: true)\n"
     (when typst-header (format "%s\n" typst-header))
     (org-typst--title-block info)
     (when toc
       (if (wholenump toc)
           (format "#outline(depth: %d)\n" toc)
         "#outline()\n"))
     contents)))

(defun org-typst-timestamp (timestamp _contents info)
  (let ((start (org-typst--timestamp timestamp nil))
        (end (when (memq (org-element-property :type timestamp)
                         '(active-range inactive-range))
               (org-typst--timestamp timestamp t))))
    (cond ((and start end) (format "%s -- %s" start end))
          (start)
          ;; Diary timestamps have no date.
          (t (org-typst-plain-text
              (org-element-property :raw-value timestamp) info)))))

(defun org-typst-underline (_underline contents _info)
  (format "#underline[%s]" contents))

(defun org-typst-verbatim (verbatim _contents _info)
  (format "#raw(%s)"
          (org-typst--as-string (org-element-property :value verbatim))))

(defun org-typst-verse-block (verse-block contents info)
  (org-typst--captioned
   (concat
    "#block["
    (mapconcat
     (lambda (line)
       (let ((text (string-trim-left line)))
         (if (or (string-empty-p text) (string= text line))
             text
           ;; NOTE: the semicolon separates the call from the text.
           (format "#h(%sem);%s"
                   (/ (- (length line) (length text)) 2.0) text))))
     (split-string (string-replace "#linebreak()\n" "\n"
                                   (string-trim-right (or contents "")))
                   "\n")
     "#linebreak()\n")
    "]")
   verse-block
   info))

(defun org-typst-latex-environment (latex-environment _contents info)
  (when org-typst-from-latex-environment
    (org-typst--anchor
     (funcall
      org-typst-from-latex-environment
      (org-element-property :value latex-environment))
     latex-environment info)))

(defun org-typst-latex-fragment (latex-fragment _contents info)
  (when org-typst-from-latex-fragment
    (let ((value (org-element-property :value latex-fragment)))
      ;; NOTE: Org also takes the path in C:\temp for a fragment.  Do not lose
      ;; what can not be converted.
      (or (org-string-nw-p (funcall org-typst-from-latex-fragment value))
          (org-typst-plain-text value info)))))

;; Helper
(defun org-typst--headline-parts (headline info)
  "Return the parts of HEADLINE to export.

The list consists of the todo keyword, the todo type, the priority, the title
and the tags.  HEADLINE may also be an inlinetask.  INFO is the export state."
  (let ((todo (and (plist-get info :with-todo-keywords)
                   (org-element-property :todo-keyword headline))))
    (list (when todo (org-typst-plain-text todo info))
          (when todo (org-element-property :todo-type headline))
          (and (plist-get info :with-priority)
               (org-element-property :priority headline))
          (org-export-data (org-element-property :title headline) info)
          (and (plist-get info :with-tags)
               (mapcar (lambda (tag) (org-typst-plain-text tag info))
                       (org-export-get-tags headline info))))))

(defun org-typst-format-headline-default (todo _todo-type priority title tags
                                               _info)
  "Default format function for a headline.
See `org-typst-format-headline-function' for TODO, PRIORITY, TITLE and TAGS."
  (string-join
   (delq nil
         (list
          (when todo (format "#text(weight: \"bold\", [%s])" todo))
          (when priority
            (format "#box(stroke: 0.5pt, outset: (y: 0.2em), inset: (x: 0.2em), [%s])"
                    ;; NOTE: `org-priority-to-string' needs Org 9.8.
                    (if (< priority ?A)
                        (number-to-string priority)
                      (char-to-string priority))))
          title
          (when tags
            (format "#h(1em) #text(size: 0.8em, [%s])"
                    (string-join tags " \\u{b7} ")))))
   " "))

(defun org-typst-format-title-default (title subtitle author date _info)
  "Default format function for the title block.
See `org-typst-format-title-function' for TITLE, SUBTITLE, AUTHOR and DATE."
  (format "#align(center, block(below: 2em)[%s])\n"
          (string-join
           (delq nil
                 (list
                  (format "#text(size: 1.8em, weight: \"bold\", [%s])" title)
                  (when subtitle (format "#text(size: 1.3em, [%s])" subtitle))
                  author
                  date))
           "#parbreak()\n")))

(defun org-typst--title-block (info)
  "Return the title block of the document or nil.
INFO is the export state."
  (let ((function (plist-get info :typst-format-title-function))
        (export (lambda (data) (org-string-nw-p (org-export-data data info)))))
    (when-let* (((and function (plist-get info :with-title)))
                (title (funcall export (plist-get info :title))))
      (funcall function
               title
               (funcall export (plist-get info :subtitle))
               (when (plist-get info :with-author)
                 (funcall export (plist-get info :author)))
               (when (plist-get info :with-date)
                 (funcall export (org-export-get-date info)))
               info))))

(defun org-typst-format-inlinetask-default (todo todo-type priority title tags
                                                 contents info)
  "Default format function for an inlinetask.
See `org-typst-format-inlinetask-function' for TODO, TODO-TYPE, PRIORITY, TITLE,
TAGS, CONTENTS and INFO."
  (format "#block(width: 100%%, stroke: 0.5pt, inset: 0.6em)[%s%s]"
          (org-typst-format-headline-default
           todo todo-type priority title tags info)
          (if (org-string-nw-p contents)
              (concat "#parbreak()\n" contents)
            "")))

(defun org-typst--arguments (element keys &optional defaults)
  "Return the attributes of ELEMENT as arguments for a Typst function.

Only the attributes listed in KEYS are used.  DEFAULTS is a plist with values
for attributes which are not set.  The values are Typst code, except for the
attributes which expect a string.  The values t and nil are booleans.  Every
argument is followed by a comma."
  (let ((attributes (org-export-read-attribute :attr_typst element)))
    (mapconcat
     (lambda (key)
       (if-let* ((plist (seq-find (lambda (plist) (plist-member plist key))
                                  (list attributes defaults)))
                 (value (or (plist-get plist key) "false")))
           (format "%s: %s, "
                   (substring (symbol-name key) 1)
                   (cond ((equal value "t") "true")
                         ((and (memq key '(:alt :fit :scaling :numbering))
                               (not (member value '("none" "auto" "false"))))
                          (org-typst--as-string value))
                         (t value)))
         ""))
     keys "")))

(defun org-typst--standalone-image-p (link)
  "Return non-nil if the image LINK is not part of the text.

This is the case if the paragraph has a caption or a name, or if it contains
nothing else.  The image may be the description of another link."
  (let ((parent (org-element-parent link)))
    (if (org-element-type-p parent 'link)
        (org-typst--standalone-image-p parent)
      (and (org-element-type-p parent 'paragraph)
           (or (org-element-property :caption parent)
               (org-element-property :name parent)
               (seq-every-p (lambda (object)
                              (or (eq object link)
                                  (and (stringp object)
                                       (string-blank-p object))))
                            (org-element-contents parent)))))))

(defun org-typst--table.el (table info)
  "Transcode TABLE, a table of table.el.  INFO is the export state."
  (let* ((rows (org-typst--table.el-rows (org-element-property :value table)))
         (span (lambda (cell name)
                 (string-to-number (or (dom-attr cell name) "1")))))
    (org-typst--figure
     (format "#table(%s%s)"
             (org-typst--arguments
              table
              '(:columns :align :rows :stroke :fill :inset :gutter
                         :column-gutter :row-gutter)
              (list :columns (number-to-string
                              (seq-reduce
                               (lambda (sum cell)
                                 (+ sum (funcall span cell 'colspan)))
                               (car rows) 0))
                    :align "left"))
             (mapconcat
              (lambda (cell)
                (format "table.cell(colspan: %s, rowspan: %s)[%s],\n"
                        (funcall span cell 'colspan)
                        (funcall span cell 'rowspan)
                        (org-typst-plain-text
                         (string-trim (string-join (dom-strings cell) " ")
                                      "[ \t\n\u00a0]+"
                                      "[ \t\n\u00a0]+")
                         info)))
              (apply #'append rows)))
     table info)))

(defun org-typst--table.el-rows (string)
  "Return the rows of the table.el table STRING as lists of HTML cells."
  (let ((source (generate-new-buffer " *org-typst-table*")))
    (unwind-protect
        (with-temp-buffer
          (insert string)
          (goto-char (point-min))
          (re-search-forward "^[ \t]*|[^|]" nil t)
          (table-recognize)
          (table-generate-source 'html source)
          (with-current-buffer source
            (mapcar (lambda (row)
                      (seq-filter (lambda (node)
                                    (and (consp node)
                                         (memq (dom-tag node) '(td th))))
                                  (dom-children row)))
                    (dom-by-tag (libxml-parse-html-region (point-min) (point-max))
                                'tr))))
      (kill-buffer source))))

(defun org-typst--table-alignment (table info)
  "Return the alignment of the columns of TABLE as a Typst array.
INFO is the export state."
  (let ((row (org-element-map table 'table-row
               (lambda (row)
                 (and (eq (org-element-property :type row) 'standard) row))
               info t)))
    (format "(%s)"
            (apply #'concat
                   (org-element-map row 'table-cell
                     (lambda (cell)
                       (format "%s, "
                               (org-export-table-cell-alignment cell info)))
                     info)))))

(defun org-typst--collect-text-faces (text new-major-mode)
  "Collect the faces and its position of a TEXT in its NEW-MAJOR-MODE.

The return value is a list which contains the text as lines.  Each line consists
of one more elements which compose the text.  These elements have the form
`(START FACE END)'."
  (with-temp-buffer
    (funcall new-major-mode)
    (insert text)
    (goto-char (point-min))
    (when (not (equal major-mode new-major-mode))
      (error "Could not turn on major mode `%s', enabled major mode `%s'" new-major-mode major-mode))
    (font-lock-ensure)
    (let ((lines nil)
          (current-line nil)
          (line-number 1))
      (while (not (eobp))
        (let ((start (point))
              (face (plist-get (text-properties-at (point)) 'face))
              (end (goto-char (min (line-end-position)
                                   (or (next-property-change (point))
                                       (point-max))))))
          (push (list start face end) current-line)
          (when (equal end (line-end-position))
            (push (seq-reverse current-line) lines)
            (setq line-number (1+ line-number)
                  current-line nil)
            (when (not (eobp))
              (forward-char)))))
      lines)))

(defun org-typst--face-get-attr (face attribute)
  "Return the ATTRIBUTE of the corresponding FACE.

If an attribute is unspecified on and the face inherits from another face, then
the value of the inherit face is used.  This continues until a face does not
inherits from another face."
  (let* ((preferred-value (face-attribute face attribute))
         (fallback-value (when (equal preferred-value 'unspecified)
                           (let ((inherit (face-attribute face :inherit)))
                             (when (and inherit (not (equal inherit 'unspecified)))
                             (org-typst--face-get-attr inherit attribute))))))
    (if (equal preferred-value 'unspecified)
        (if (equal fallback-value 'unspecified)
            nil
          fallback-value)
      preferred-value)))

(defun org-typst--text-and-face-into-typst (text face)
  "Convert a TEXT with style of FACE into Typst code."
  (let* ((foreground (org-typst--face-get-attr face :foreground))
         (underline (org-typst--face-get-attr face :underline))
         (overline (org-typst--face-get-attr face :overline))
         (slant (org-typst--face-get-attr face :slant))
         (weight (org-typst--face-get-attr face :weight))
         (strike-through (org-typst--face-get-attr face :strike-through))
         (underline-fn (lambda (content) (if underline (concat "#underline[" content "]" ) content)))
         (overline-fn (lambda (content) (if overline (concat "#overline["  content "]") content)))
         (strike-through-fn (lambda (content) (if strike-through (concat "#strike[" content "]") content))))
    (seq-reduce
     (lambda (content fn) (funcall fn content))
     (list underline-fn overline-fn strike-through-fn)
     (concat
      "#text("
      (when foreground (concat "fill: " (org-typst--as-color foreground) ","))
      (when weight (concat "weight: " (org-typst--as-string weight) ","))
      (when slant (concat "style: "
                          (org-typst--as-string
                           ;; slant can be 'italic, 'oblique, or 'roman
                           (if (string-equal slant 'roman) "normal"
                             slant))
                          ","))
      (org-typst--as-string text)
      ")"))))

(defun org-typst--engrave-code (text new-major-mode)
  "Convert a TEXT with its NEW-MAJOR-MODE into a Typst code."
  (let* ((lines (seq-map (lambda (elements)
                           (seq-reduce (lambda (acc element)
                                         (concat acc
                                                 (let* ((start (car element))
                                                        (face (cadr element))
                                                        (end (caddr element))
                                                        (text (substring text (1- start) (1- end))))
                                                   (concat "\n"
                                                           (if face
                                                               (concat "[" (org-typst--text-and-face-into-typst text face) "]")
                                                             (org-typst--as-string text t))))))
                                       elements
                                       ""))
                         (org-typst--collect-text-faces text new-major-mode))))
    (format "show raw.line: it => { %s }"
            (apply
             #'concat
             (cl-loop for line in (seq-reverse lines)
                      for line-number from 1
                      collect (format "\nif it.number == %s { %s }" line-number line))))))


(defun org-typst--raw (content element info &optional raw-language block)
  "Wrap CONTENT in a raw Typst block.

If BLOCK is not nil, then content will additionally wrapped in a figure with the
arguments of ELEMENT and INFO.

RAW-LANGUAGE is the language of the code block and will be used as the
`language' argument in Typst."
  (when content
    (let* ((attributes (org-export-read-attribute :attr_typst element))
           (language (when raw-language (org-typst--language raw-language)))
           ;; TODO: maybe read the tab-size set by the mapped mode in Org?
           (tab-size (org-export-read-attribute :attr_typst element :tab-size))
           (engrave (org-export-read-attribute :attr_typst element :engrave))
           (theme (org-typst--attribute-value :theme attributes))
           (syntax (org-typst--attribute-value :syntaxes attributes))
           (theme-settings (when (and theme (not (equal theme 'none)))
                             (org-typst--xml-theme-global-settings (org-typst--xml-read-plist theme))))
           (raw (format "#raw(block: %s, %s)"
                        (if block "true" "false")
                        (concat
                         (when tab-size (concat "tab-size: " tab-size ", "))
                         (when language (concat "lang: "
                                                (org-typst--as-string language)
                                                ", "))
                         (when theme (concat "theme: " (org-typst--as-typst-path theme) ","))
                         (when syntax (concat "syntaxes: " (org-typst--as-typst-path syntax) ","))
                         (org-typst--as-string content block)))))
      (if (and theme-settings org-typst-src-apply-theme-color)
          (let* ((fg (org-typst--xml-dict-get theme-settings "foreground"))
                 (bg (org-typst--xml-dict-get theme-settings "background"))
                 (bg-fmt (when bg (format "#block(fill: %s, inset: 4pt)" (org-typst--as-color (org-typst--xml-as-string bg)))))
                 (fg-fmt (when fg (format "#text(fill: %s)" (org-typst--as-color (org-typst--xml-as-string fg))))))
            (when fg (setq raw (concat fg-fmt "[" raw "]")))
            (when bg (setq raw (concat bg-fmt "[" raw "]")))))
      (let* ((major-mode-of-language (org-src-get-lang-mode language))
             (actual-code (if block
                              (org-typst--figure raw element info)
                            raw)))
        (if engrave
            (if (not major-mode-of-language)
                (error "Language `%s` does not map to any major mode, configure `org-src-lang-modes' accordingly" language)
              (format "#{ %s \n[%s] }" (org-typst--engrave-code content major-mode-of-language) actual-code))
          actual-code)))))

(defun org-typst--as-color (color)
  "Convert Emacs COLOR into Typst color."

  (seq-let (red green blue) (tty-color-standard-values color)
    (format "rgb(%d, %d, %d)"
            (/ red 256)
            (/ green 256)
            (/ blue 256))))

(defun org-typst--plist-find (plist pred)
  "Find a single element in PLIST which matches PRED.

PRED is a function which takes the plist key and value as arguments.  If PRED
returns t, then the key value pair is returned as a list."
  (let ((returns nil))
    (while (and (not returns) plist)
      (when (funcall pred (car plist) (cadr plist))
        (setq returns (list (car plist) (cadr plist))))
      (setq plist (cddr plist)))
    returns))

(defun org-typst--xml-type? (xml type)
  "Check that XML is of TYPE."
  (equal (car xml) type))

(defun org-typst--xml-dict-get (xml key)
  "Return the KEY of an XML dictionary.

The XML must be of type `dict', otherwise an error is signaled.  When the key is
found, then the value is returned.  Otherwise, `nil' is returned."
  (if (not (org-typst--xml-type? xml 'dict))
      (error "Element not an XML dict")
    (cadr (org-typst--plist-find (cddr xml) (lambda (k _)
                                              (and (equal (car k) 'key)
                                                   (equal (caddr k) key)))))))

(defun org-typst--xml-as-string (xml)
  "Get value for string type of XML."
  (if (not (org-typst--xml-type? xml 'string))
      (error "Element not an XML string")
    (caddr xml)))

(defun org-typst--xml-array-filter-type (xml type)
  "Filter an XML array for TYPE.

The resulting list only contains elements which are of type TYPE."
  (if (not (org-typst--xml-type? xml 'array))
      (error "Element not an XML array")
    (seq-filter
     (lambda (elm) (and (listp elm) (equal (car elm) type))) (cddr xml))))

(defun org-typst--xml-theme-global-settings (dict)
  "Get the global settings part of a Sublime theme stored in DICT."
  (if (not (org-typst--xml-type? dict 'dict))
      (error "Element not an XML dict")
    (let* ((dicts (seq-filter (lambda (elm)
                                (and (org-typst--xml-type? elm 'dict)
                                     (not (org-typst--xml-dict-get elm "scope"))))
                              (org-typst--xml-array-filter-type (org-typst--xml-dict-get dict "settings") 'dict))))
      (if (equal (length dicts) 1)
          (org-typst--xml-dict-get (car dicts) "settings")
        (error "Theme was more than one global config")))))

(defun org-typst--xml-read-plist (file)
  "Parse XML FILE which must be a valid plist structure.

Sublime use the plist structure to store their themes."
  (let* ((xml (with-temp-buffer
                (insert-file-contents file)
                (libxml-parse-html-region))))
    (caddr (caddr (caddr
                   (pcase (car xml)
                     ('html xml)
                     ('top (car (seq-filter (lambda (elm)
                                              (and (listp elm)
                                                   (equal (car elm) 'html)))
                                            xml)))))))))

(defun org-typst--attribute-value (key attributes)
  "Return value of KEY in ATTRIBUTES.

If the value is empty, then the string \"none\" is returned.  Otherwise, the
value."
  (when (plist-member attributes key)
    (let ((value (plist-get attributes key)))
      (if (string-empty-p value)
          'none
        value))))

(defun org-typst--as-typst-path (file-path)
  "Convert existing FILE-PATH into Typst placeholder.

File paths are provided through the `--inputs' argument when compiling.  The
returned Typst expression acts as a placeholder and will be resolved by Typst
during compilation.  See `org-typst--common-paths' for the further details."
  (when file-path
    (if (equal file-path 'none)
        "none"
      (let ((idx (length org-typst--file-paths)))
        (push (list (format "file-%s" idx) file-path) org-typst--file-paths)
        (format "sys.inputs.file-%s" idx)))))

(defun org-typst--reference (target label info)
  "Refer to TARGET with LABEL, a Typst string, when the link has no description.

Typst only references elements with a numbering.  Link to unnumbered headlines
with their title and to targets inside the text with the number of the headline
which contains them.  INFO is the export state."
  (let* ((headline (org-element-lineage target 'headline t))
         (numbered (and headline
                        (not (eq org-typst-heading-numbering 'none))
                        (org-export-numbered-headline-p headline info))))
    (cond
     ((and headline
           (or (eq target headline)
               (eq (org-element-parent-element target) headline)))
      (if numbered
          (format "#ref(label(%s))" label)
        (format "#link(label(%s))[%s]" label
                (org-export-data (org-element-property :title headline) info))))
     ((org-element-type-p target 'target)
      (format "#link(label(%s))[%s]" label
              (if numbered
                  (mapconcat #'number-to-string
                             (org-export-get-headline-number headline info)
                             ".")
                (org-typst-plain-text (org-element-property :value target)
                                      info))))
     ;; Only a figure can be referenced.
     ((or (org-element-type-p target '(table src-block example-block))
          (org-export-get-caption target)
          (org-typst--image-paragraph-p target info))
      (format "#ref(label(%s))" label))
     (t
      (format "#link(label(%s))[%s]" label
              (org-typst-plain-text
               (or (org-element-property :name target) "") info))))))

(defun org-typst--image-paragraph-p (element info)
  "Return non-nil if ELEMENT is a paragraph with an image.
INFO is the export state."
  (and (org-element-type-p element 'paragraph)
       (org-element-map element 'link
         (lambda (link)
           (org-export-inline-image-p link org-typst-inline-image-rules))
         info t)))

(defun org-typst--anchor (content element info)
  "Prepend a label to CONTENT if ELEMENT has a name.
INFO is the export state."
  (if (and content (org-element-property :name element))
      (concat (org-typst--label "#metadata(none)" element info) "\n" content)
    content))

(defun org-typst--captioned (content element info)
  "Wrap CONTENT in a figure if ELEMENT has a caption.
Without a caption only a label for the name is added.  INFO is the export state."
  (if (org-export-get-caption element)
      (org-typst--figure (concat "#set align(left)\n" content) element info)
    (org-typst--anchor content element info)))

(defun org-typst--label (content item info)
  "Wrap ITEM and its CONTENT in a Typst label.

If ITEM is inside a headline or Org has no reference to it, then CONTENT is
returned without being wrapped.  All elements inside the headline are referenced
through the headline.

INFO is required to determine the reference of ITEM."
  (let ((label (or (org-export-get-reference item info)
                   (org-export-get-reference (org-element-parent item) info))))
    (if (and label
             (or (string= (org-element-type item) "headline")
                 (not (string= (org-element-type
                                (org-element-parent-element item))
                               "headline"))))
        (format "%s #label(%s)" (or content "") (org-typst--as-string label))
      content)))

(defun org-typst--figure (content element info)
  "Wrap ELEMENT and its CONTENT in a Typst figure.

Retrieves the caption from the ELEMENT itself or its parent.

INFO is required to determine the reference of ITEM."
  (let* ((raw (or (org-export-get-caption element)
                  (org-export-get-caption (org-element-parent-element
                                           element))))
         (caption (when raw (org-export-data raw info)))
	 (label-element (if (string= (org-element-type element) "link")
			    (org-element-parent-element element)
			  element)))
    (org-typst--label
     (format "#figure(%s[%s]%s)"
             (org-typst--arguments label-element
                                   '(:outlined :placement :scope :gap))
             content
             (if caption (format ", caption: [%s]" caption) ""))
     label-element
     info)))

(defun org-typst--escape (chars string)
  "Escape CHARS in STRING with corresponding Unicode.

The resulting string will contain a \\u{XXXX} for every char specified in CHARS."
  (seq-reduce (lambda (str char)
                (let ((code (string-to-char char)))
                  (replace-regexp-in-string (rx-to-string code)
                                            (format "\\\\u{%x}" code)
                                            str t)))
              chars
              string))

(defun org-typst--as-string (string &optional no-trim)
  "Construct Typst string with content STRING.

The STRING will escape every occurrence of `\"' and the backslash.  Normally the
STRING is trimmed, but can be disabled with NO-TRIM.  If STRING is the symbol
`none', then the Typst value for `none' is returned."
  (when string
    (if (equal string 'none)        "none"
      (let* ((actual-string (cond ((stringp string) string)
                                  ((symbolp string) (symbol-name string))
                                  (t (error "Unsupported type %s of %s" (type-of string) string))))
             (escaped (org-typst--escape
                       '("\"") (string-replace "\\" "\\\\" actual-string))))
        (concat "\""
                (if no-trim
                    escaped
                  (org-trim escaped))
                "\"")))))



(defun org-typst--checkbox (item)
  "Return the Typst code for the checkbox of ITEM including a separator.

Returns nil if ITEM has no checkbox.  The rendering depends on
`org-typst-unordered-list-checkbox-rendering'."
  (when-let* ((type (org-element-property :checkbox item))
              (plain (pcase type ('on "[x]") ('trans "[-]") ('off "[ ]"))))
    (pcase org-typst-unordered-list-checkbox-rendering
      ('inline-plain (concat plain " "))
      ('inline-raw (format "#raw(\"%s\") " plain))
      (_ (when-let* ((symbol (cdr (assq type org-typst-checkbox-symbols))))
           (concat symbol "#h(0.2em) "))))))

(defun org-typst--format-code (element)
  "Return the code of the src or example block ELEMENT.

Labels of code references are removed, unless they have to be retained."
  (let ((code (org-export-unravel-code element)))
    (string-trim-right
     (org-export-format-code
      (car code)
      (lambda (line _number ref)
        (if ref (format "%s (%s)" line ref) line))
      nil
      (and (org-element-property :retain-labels element) (cdr code)))
     "\n+")))

(defun org-typst--language (language)
  "Map Org LANGUAGE to Typst language for source blocks.

The user can define the mapping `org-typst-language-mapping', to rename the
languages.  If the language is not defined in the mapping, then it is
returned.  Otherwise, the mapped language is returned."
  (or
   (cdr (seq-find (lambda (pl) (string-equal (car pl) language))
                  org-typst-language-mapping))
   language))

(defun org-typst--timestamp (timestamp end)
  "Construct Typst timestamp from TIMESTAMP.

Setting END to non-nil extracts the end range of the timestamp.  Otherwise, the
start range of the timestamp is extracted."
  (when-let* ((year (org-element-property
                     (if end :year-end :year-start)
                     timestamp))
              (month (org-element-property
                      (if end :month-end :month-start)
                      timestamp))
              (day (org-element-property
                    (if end :day-end :day-start)
                    timestamp)))
    (if (org-timestamp-has-time-p timestamp)
        (when-let* ((hour (org-element-property (if end :hour-end :hour-start)
                                                timestamp))
                    (minute (org-element-property (if end :minute-end :minute-start)
                                                  timestamp)))
          (format "#datetime(year: %s, month: %s, day: %s, hour: %s, minute: %s, second: 0).display()"
                  year
                  month
                  day
                  hour
                  minute))
      (format "#datetime(year: %s, month: %s, day: %s).display()"
              year
              month
              day))))

(defun org-typst--as-cite-form (style)
  "Convert STYLE from Emacs citation style to Typst form.

Possible types are either strings which are supported by Typst or the `none'
symbol.  See the Typst documentation for the supported values."
  (pcase style
    ("text" "prose")
    ("author" "author")
    ("noauthor" "year")
    ("nocite" 'none)
    (s (warn "Citation style '%s' doesn't have an equivalent in Typst; using 'normal'." s) "normal")))

(defun org-typst--common-paths (dir)
  "Calculate the common prefix of all used files starting from DIR.

The common prefix and a list of all files with relative paths (to the prefix) is
returned.  Files which are used by Org might be located outside of the project
root.  We have to find the longest or common prefix of all use files.  This
prefix will become the new project root allowing all files to be found by Typst."
  (let* ((absolute-paths (seq-map (lambda (tuple)
                                    (seq-let (key path) tuple
                                      (list key (expand-file-name path))))
                                  org-typst--file-paths))
         (longest-prefix (seq-reduce
                          (lambda (prefix tuple)
                            (seq-let (_ path) tuple
                              ;; The common prefix may end inside of a name.
                              (file-name-directory
                               (fill-common-string-prefix prefix path))))
                          absolute-paths
                          (file-name-as-directory (expand-file-name dir)))))

    (list
     longest-prefix
     (seq-map (lambda (tuple)
                (seq-let (key path) tuple
                  (list key (file-relative-name path longest-prefix))))
              absolute-paths))))

(defun org-typst-from-latex-with-pandoc (latex-fragment)
  "Convert a LATEX-FRAGMENT into a Typst expression using Pandoc."
  (with-temp-buffer
    (insert latex-fragment)
    (call-shell-region
     (point-min)
     (point-max)
     "pandoc -f latex -t typst -"
     t
     (current-buffer))
    (string-trim-right
     (buffer-substring-no-properties (point-min) (point-max)))))

(defun org-typst-from-latex-with-naive (latex-fragment)
  "Convert a LATEX-FRAGMENT into Typst code.

This approach is very naive and assumes that the provided LaTeX fragment has the
same inner syntax as Typst.  For more complex fragments, use a different
converter.

The advantage of this convert is the availability in Emacs without additional
dependencies.  Other converts rely on external dependencies."
  (let ((math (string-trim latex-fragment))
        (any "\\(\\(?:.\\|\n\\)*?\\)"))
    (cond
     ((or (string-match (concat "\\`\\$\\$" any "\\$\\$\\'") math)
          (string-match (concat "\\`\\\\\\[" any "\\\\]\\'") math)
          (string-match (concat "\\`\\\\begin{[^}]*}" any "\\\\end{[^}]*}\\'")
                        math))
      ;; NOTE: The spaces make it a block.
      (format "$ %s $" (string-trim (match-string 1 math))))
     ((string-match (concat "\\`\\\\(" any "\\\\)\\'") math)
      (format "$%s$" (string-trim (match-string 1 math))))
     ((string-match-p (concat "\\`\\$" any "\\$\\'") math) math))))

;; Commands
;;;###autoload
(defun org-typst-export-as-typst
    (&optional async subtreep visible-only body-only ext-plist)
  "Export current buffer as a Typst buffer.

If narrowing is active in the current buffer, only export its
narrowed part.

If a region is active, export that region.

A non-nil optional argument ASYNC means the process should happen
asynchronously.  The resulting buffer should be accessible
through the `org-export-stack' interface.

When optional argument SUBTREEP is non-nil, export the sub-tree
at point, extracting information from the headline properties
first.

When optional argument VISIBLE-ONLY is non-nil, don't export
contents of hidden elements.

BODY-ONLY currently has no effect.  The entire buffer is always exported.

EXT-PLIST, when provided, is a property list with external
parameters overriding Org default settings, but still inferior to
file-local settings.

Export is done in a buffer named \"*Org Typst Export*\", which will be displayed
when `org-export-show-temporary-export-buffer' is non-nil.  The resulting buffer
will use the major mode specified by `org-typst-export-buffer-major-mode'."
  (interactive)
  (setq org-typst--file-paths nil)
  (org-export-to-buffer 'typst org-typst-export-buffer-name
                        async subtreep visible-only body-only ext-plist
                        (when org-typst-export-buffer-major-mode
                          (if (fboundp 'major-mode-remap)
                              (major-mode-remap
                               org-typst-export-buffer-major-mode)
                            org-typst-export-buffer-major-mode))))

;;;###autoload
(defun org-typst-export-to-typst
    (&optional async subtreep visible-only body-only ext-plist)
  "Export Org-buffer to Typst.

If narrowing is active in the current buffer, only export its narrowed part.

If a region is active, export that region.

A non-nil optional argument ASYNC means the process should happen
asynchronously.  The resulting file should be accessible through the
`org-export-stack' interface.

When optional argument SUBTREEP is non-nil, export the sub-tree at point,
extracting information from the headline properties first.

When optional argument VISIBLE-ONLY is non-nil, don't export contents of hidden
elements.

BODY-ONLY currently has no effect.  The entire buffer is always exported.

EXT-PLIST, when provided, is a property list with external parameters overriding
Org default settings, but still inferior to file-local settings."
  (interactive)
  (setq org-typst--file-paths nil)
  (let ((outfile (org-export-output-file-name ".typ" subtreep)))
    (org-export-to-file 'typst outfile
                        async subtreep visible-only body-only ext-plist)))

;;;###autoload
(defun org-typst-export-to-pdf
    (&optional async subtreep visible-only body-only ext-plist)
  "Export Org-buffer as PDF using Typst.

If narrowing is active in the current buffer, only export its narrowed part.

If a region is active, export that region.

A non-nil optional argument ASYNC means the process should happen
asynchronously.  The resulting file should be accessible through the
`org-export-stack' interface.

When optional argument SUBTREEP is non-nil, export the sub-tree at point,
extracting information from the headline properties first.

When optional argument VISIBLE-ONLY is non-nil, don't export contents of hidden
elements.

BODY-ONLY currently has no effect.  The entire buffer is always exported.

EXT-PLIST, when provided, is a property list with external parameters overriding
Org default settings, but still inferior to file-local settings.

Return PDF file's name."
  (interactive)
  (setq org-typst--file-paths nil)
  (let ((outfile (org-export-output-file-name ".typ" subtreep)))
    (org-export-to-file 'typst outfile
                        async subtreep visible-only body-only ext-plist
                        #'org-typst-compile)))

(defun org-typst--generate-command (typst-file &optional no-input)
  "Create compile command for TYPST-FILE."
  (let* ((typst-file-absolute (expand-file-name typst-file))
         (typst-file-dir (file-name-parent-directory typst-file-absolute))
         (prefix-files (org-typst--common-paths typst-file-dir))
         (typst-root-new (car prefix-files))
         (relative-position-to-root (file-relative-name
                                     typst-root-new typst-file-dir)))
    (concat (format org-typst-process (if no-input "$0" typst-file-absolute))
            (unless (string-match-p "--root" org-typst-process)
              (format " --root \"%s\""
                      (if no-input
                          (format "$(readlink -f \"$0\" | xargs dirname)/%s"
                                  relative-position-to-root)
                        typst-root-new)))
            (apply #'concat
                   (seq-map
                    (lambda (tuple)
                      (seq-let (key path) tuple
                        (concat " --input "
                                (format "%s=/%s"
                                        (shell-quote-argument key)
                                        (shell-quote-argument path)))))
                    (cadr prefix-files))))))

(defun org-typst-compile (typst-file)
  "Compile TYPST-FILE into PDF.

TYPST-FILE is the name of the file being compiled.  The Typst command for the
compilation is controlled by `org-typst-process'.  Output of the compilation
process is redirected to \"*Org PDF Typst Output*\" buffer.

Return PDF file name or raise an error if it couldn't be produced."
  (let* ((log-buf-name "*Org PDF Typst Output*")
         (log-buf (get-buffer-create log-buf-name))
         (process (org-typst--generate-command typst-file))
         outfile)
    (with-current-buffer log-buf
      (erase-buffer))
    (setq outfile (org-compile-file (expand-file-name typst-file)
                                    (list process)
                                    "pdf"
                                    (format "See %S for details" log-buf-name)
                                    log-buf
                                    nil))
    (org-typst--remove-typst-file typst-file)
    outfile))

(defun org-typst--remove-typst-file (typst-file)
  "Delete TYPST-FILE if `org-typst-remove-typst-file' is non-nil."
  (when (and org-typst-remove-typst-file (file-exists-p typst-file))
    (delete-file typst-file)))

;; Auto export
(defvar-local org-typst--auto-export-process nil
  "The running Typst process of the automatic export.")

(defun org-typst--auto-export-p ()
  "Return non-nil if the document enables the automatic export."
  (let ((value (cadr (assoc "TYPST_AUTO_EXPORT"
                            (org-collect-keywords '("TYPST_AUTO_EXPORT"))))))
    (and value (not (member (downcase (string-trim value)) '("" "nil" "no"))))))

(defun org-typst--auto-export-sentinel (process _event)
  "Report the result of the Typst PROCESS."
  ;; A process replaced by a newer export is killed and has the status `signal'.
  (when (eq (process-status process) 'exit)
    (if (zerop (process-exit-status process))
        (progn
          (org-typst--remove-typst-file (process-get process 'typst-file))
          (kill-buffer (process-buffer process))
          (message "Typst: PDF updated"))
      (message "Typst: export failed, see buffer %s"
               (buffer-name (process-buffer process))))))

(defun org-typst--auto-export ()
  "Export the document to PDF if it contains #+TYPST_AUTO_EXPORT: t.
Typst runs in the background."
  (when (org-typst--auto-export-p)
    (with-demoted-errors "Typst: export failed: %S"
      (when (process-live-p org-typst--auto-export-process)
        (delete-process org-typst--auto-export-process))
      (let* ((typst-file (expand-file-name
                          ;; Always export the whole document.
                          (save-restriction
                            (widen)
                            (let ((mark-active nil))
                              (org-typst-export-to-typst)))))
             (buffer (get-buffer-create
                      (format "*Typst Auto Export: %s*" (buffer-name)))))
        (with-current-buffer buffer
          (erase-buffer))
        (setq org-typst--auto-export-process
              (start-process-shell-command
               "typst" buffer (org-typst--generate-command typst-file)))
        (process-put org-typst--auto-export-process 'typst-file typst-file)
        (set-process-query-on-exit-flag org-typst--auto-export-process nil)
        (set-process-sentinel org-typst--auto-export-process
                              #'org-typst--auto-export-sentinel)))))

;;;###autoload
(define-minor-mode org-typst-auto-export-mode
  "Export the document to PDF with Typst whenever it is saved.

Only documents which contain the following line are exported:

  #+TYPST_AUTO_EXPORT: t

The mode can therefore be enabled for all documents with `org-mode-hook'."
  :lighter nil
  (if org-typst-auto-export-mode
      (add-hook 'after-save-hook #'org-typst--auto-export nil t)
    (remove-hook 'after-save-hook #'org-typst--auto-export t)))

;; Citation Exporter
(defun org-typst-export-bibliography (_keys files style properties _backend _com)
  (let ((title (plist-get properties :title)))
    (format "#bibliography(%s%s(%s))"
            (and style (format "style: \"%s\", " style))
            (if title (format "title: %s, " (org-typst--as-string title)) "")
            (mapconcat (lambda (f) (org-typst--as-typst-path f))
                       files
                       ", "))))

(defun org-typst-export-citation (citation style _ info)
  (let ((text (lambda (element property)
                (when-let* ((data (org-element-property property element)))
                  (org-string-nw-p (org-trim (org-export-data data info)))))))
    (concat
     (when-let* ((prefix (funcall text citation :prefix)))
       (concat prefix " "))
     (mapconcat
      (lambda (reference)
        (let ((prefix (funcall text reference :prefix))
              (suffix (funcall text reference :suffix)))
          (concat
           ;; NOTE: Typst has no prefix, it stands in front of the citation.
           (when prefix
             (concat (unless (eq reference
                                 (car (org-cite-get-references citation)))
                       " ")
                     prefix " "))
           (format "#cite(label(%s)%s%s)"
                   (org-typst--as-string (org-element-property :key reference))
                   (if suffix (format ", supplement: [%s]" suffix) "")
                   (if (car style)
                       (format ", form: %s"
                               (org-typst--as-string
                                (org-typst--as-cite-form (car style))))
                     "")))))
      (org-cite-get-references citation))
     (when-let* ((suffix (funcall text citation :suffix)))
       (concat " " suffix)))))

;; Register `typst' processor
(org-cite-register-processor 'typst
                             :export-bibliography #'org-typst-export-bibliography
                             :export-citation #'org-typst-export-citation)

(provide 'ox-typst)
;;; ox-typst.el ends here

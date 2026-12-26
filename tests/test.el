;;; test.el --- Tests of ox-typst  -*- lexical-binding: t -*-

;;; Commentary:

;;   emacs --batch -l tests/test.el -f ert-run-tests-batch-and-exit
;;
;; The .erts files contain small Org snippets and the Typst code they are
;; exported to, see the Info node `(ert) erts files'.  If Typst is installed,
;; every snippet is also compiled as a whole document.  The files used by the
;; snippets are in the directory files.

;;; Code:

(require 'cl-lib)
(require 'ert)
(require 'org-inlinetask)

(defconst org-typst-test--directory
  (file-name-directory (or load-file-name buffer-file-name)))

(load (expand-file-name "../ox-typst.el" org-typst-test--directory))

;;;; Snippets

(defun org-typst-test--reference (references)
  "Return a new reference that is not in REFERENCES and always the same."
  (let ((new (length references)))
    (while (rassq new references) (setq new (1+ new)))
    new))

(defun org-typst-test--export (part subtree)
  "Export the current buffer and return PART of the Typst code.
See `org-typst-test--transform' for PART and SUBTREE."
  (setq org-typst--file-paths nil)
  ;; Org 9.7 and 9.8 differ in the number of empty lines after some elements.
  (replace-regexp-in-string
   "\n\n\n+" "\n\n"
   (string-trim (org-export-as 'typst subtree nil (not part)))))

(defun org-typst-test--changes (old new)
  "Return the lines which are only in OLD or NEW, marked with - and +."
  (let ((old (split-string old "\n"))
        (new (split-string new "\n")))
    (string-join
     (append (seq-map (apply-partially #'concat "- ") (seq-difference old new))
             (seq-map (apply-partially #'concat "+ ") (seq-difference new old)))
     "\n")))

(defun org-typst-test--transform (&optional part subtree)
  "Replace the Org snippet in the current buffer with its Typst code.
PART is nil for the content only, `all' for the whole document and `changes'
for the lines that differ from the export of an empty document.  With SUBTREE
non-nil export only the first headline."
  (let* ((dir (make-temp-file "ox-typst" t))
         (files (expand-file-name "files" dir))
         (snippet (buffer-string))
         (org-export-allow-bind-keywords t)
         (org-id-locations-file (expand-file-name "ids" dir))
         ;; Independent of the user running the tests.
         (user-full-name "")
         typst)
    (copy-directory (expand-file-name "files" org-typst-test--directory) files)
    (unwind-protect
        (with-current-buffer
            (find-file-noselect (expand-file-name "a.org" files))
          (unwind-protect
              (cl-letf (((symbol-function 'org-export-new-reference)
                         #'org-typst-test--reference))
                (let ((empty (when (eq part 'changes)
                               (org-typst-test--export part nil))))
                  (insert snippet)
                  (goto-char (point-min))
                  (setq typst (org-typst-test--export part subtree))
                  (when empty
                    (setq typst (org-typst-test--changes empty typst))))
                (when (executable-find "typst")
                  (org-typst-test--compile
                   (org-typst-export-to-typst nil subtree))))
            (set-buffer-modified-p nil)
            (kill-buffer)))
      (delete-directory dir t))
    (erase-buffer)
    (insert typst "\n")))

(defun org-typst-test--compile (file)
  "Compile FILE, an error of Typst lets the test fail."
  (condition-case nil
      (let ((inhibit-message t))
        (org-typst-compile file))
    (error (ert-fail (with-current-buffer "*Org PDF Typst Output*"
                       (buffer-string))))))

(dolist (file (directory-files org-typst-test--directory t "\\.erts\\'"))
  (eval `(ert-deftest ,(intern (concat "org-typst-" (file-name-base file))) ()
           (ert-test-erts-file ,file #'org-typst-test--transform))
        t))

;;;; Commands

(ert-deftest org-typst-export-as-typst ()
  (with-temp-buffer
    (insert "Hello")
    (org-mode)
    (save-window-excursion
      (org-typst-export-as-typst nil nil nil t))
    (with-current-buffer org-typst-export-buffer-name
      (should (equal (string-trim (buffer-string)) "Hello"))
      (kill-buffer))))

(defun org-typst-test--save (content process &optional setup)
  "Save a document with CONTENT and return the files created next to it.
PROCESS is the value of `org-typst-process'.  SETUP is called before saving.
Return a list with the exported Typst code and whether the PDF exists."
  (let* ((dir (make-temp-file "ox-typst" t))
         (org-file (expand-file-name "a.org" dir))
         (org-typst-process process))
    (unwind-protect
        (with-current-buffer (find-file-noselect org-file)
          (org-typst-auto-export-mode)
          (insert content)
          (when setup (funcall setup))
          (save-buffer)
          (while (process-live-p org-typst--auto-export-process)
            (accept-process-output org-typst--auto-export-process 0.1))
          ;; Run the sentinel.
          (accept-process-output nil 0.1)
          (prog1 (list (let ((file (expand-file-name "a.typ" dir)))
                         (when (file-exists-p file)
                           (with-temp-buffer
                             (insert-file-contents file)
                             (buffer-string))))
                       (file-exists-p (expand-file-name "a.pdf" dir)))
            (kill-buffer)))
      (delete-directory dir t))))

;; Stands in for Typst, the root is only added if it is missing.
(defconst org-typst-test--process
  "f=\"%s\"; : --root; cp \"$f\" \"${f%%.typ}.pdf\"; :")

(ert-deftest org-typst-auto-export-enabled ()
  (pcase-let ((`(,typst ,pdf) (org-typst-test--save
                               "#+TYPST_AUTO_EXPORT: t\n\nHello\n"
                               org-typst-test--process)))
    (should (string-match-p "^Hello" typst))
    (should-not (string-match-p "AUTO_EXPORT" typst))
    (should pdf)))

(ert-deftest org-typst-auto-export-disabled ()
  (dolist (content '("Hello\n" "#+TYPST_AUTO_EXPORT: nil\n\nHello\n"))
    (should (equal (org-typst-test--save content org-typst-test--process)
                   '(nil nil)))))

(ert-deftest org-typst-auto-export-whole-document ()
  (pcase-let ((`(,typst ,_) (org-typst-test--save
                             "#+TYPST_AUTO_EXPORT: t\n\n* First\n\n* Second\n"
                             org-typst-test--process
                             (lambda ()
                               (goto-char (point-max))
                               (forward-line -1)
                               (org-narrow-to-subtree)))))
    (should (string-match-p "First" typst))
    (should (string-match-p "Second" typst))))

(ert-deftest org-typst-auto-export-failure ()
  (org-typst-test--save "#+TYPST_AUTO_EXPORT: t\n" ": --root \"%s\"; exit 1;")
  (should (get-buffer "*Typst Auto Export: a.org*"))
  (kill-buffer "*Typst Auto Export: a.org*"))

(ert-deftest org-typst-auto-export-remove-typst-file ()
  (let ((org-typst-remove-typst-file t))
    (should (equal (org-typst-test--save "#+TYPST_AUTO_EXPORT: t\n"
                                         org-typst-test--process)
                   '(nil t)))
    ;; Kept after an error.
    (should (car (org-typst-test--save "#+TYPST_AUTO_EXPORT: t\n"
                                       ": --root \"%s\"; exit 1;")))
    (kill-buffer "*Typst Auto Export: a.org*")))

(ert-deftest org-typst-export-to-pdf-remove-typst-file ()
  (dolist (remove '(nil t))
    (let* ((dir (make-temp-file "ox-typst" t))
           (org-typst-remove-typst-file remove)
           ;; `org-compile-file' expands % in the command.
           (org-typst-process "touch a.pdf; : --root \"%s\""))
      (unwind-protect
          (with-current-buffer
              (find-file-noselect (expand-file-name "a.org" dir))
            (insert "Hello\n")
            (save-buffer)
            (should (file-exists-p (org-typst-export-to-pdf)))
            (should (eq (file-exists-p "a.typ") (not remove)))
            (kill-buffer))
        (delete-directory dir t)))))

;;; test.el ends here

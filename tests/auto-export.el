;; -*- lexical-binding: t -*-
(require 'ert)
(require 'vc-git)

(load (file-name-concat (vc-git-root default-directory) "ox-typst.el"))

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
          (with-current-buffer (find-file-noselect (expand-file-name "a.org" dir))
            (insert "Hello\n")
            (save-buffer)
            (should (file-exists-p (org-typst-export-to-pdf)))
            (should (eq (file-exists-p "a.typ") (not remove)))
            (kill-buffer))
        (delete-directory dir t)))))

;; -*- lexical-binding: t; -*-

;;; my-treesit.el --- Enable available Tree-sitter grammars

(require 'treesit)

(add-to-list 'treesit-extra-load-path (expand-file-name "tree-sitter/" my-data-directory))

(when (treesit-available-p)
  (dolist (entry '((c . (c-mode . c-ts-mode))
                   (cpp . (c++-mode . c++-ts-mode))
                   (python . (python-mode . python-ts-mode))
                   (bash . (sh-mode . bash-ts-mode))))
    (when (treesit-language-available-p (car entry))
      (add-to-list 'major-mode-remap-alist (cdr entry)))))

(provide 'my-treesit)

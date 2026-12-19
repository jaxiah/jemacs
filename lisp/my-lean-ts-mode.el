;; -*- lexical-binding: t; -*-

;;; my-lean-ts-mode.el --- Lightweight Tree-sitter reader mode for Lean 4

(require 'treesit)

(defvar my-lean-ts-mode--syntax-table
  (let ((table (make-syntax-table)))
    (modify-syntax-entry ?- ". 12" table)
    (modify-syntax-entry ?\n ">" table)
    (modify-syntax-entry ?/ ". 14" table)
    (modify-syntax-entry ?\" "\"" table)
    (modify-syntax-entry ?\' "w" table)
    (modify-syntax-entry ?_ "w" table)
    table)
  "Syntax table for `my-lean-ts-mode'.")

(defvar my-lean-ts-mode--keywords
  '("import" "open" "namespace" "section" "end" "variable"
    "def" "theorem" "structure" "inductive" "axiom" "instance"
    "where" "let" "by" "match" "with" "if" "then" "else")
  "Lean 4 keywords for `my-lean-ts-mode'.")

(defvar my-lean-ts-mode--font-lock-settings
  (treesit-font-lock-rules
   :language 'lean
   :feature 'comment
   '((line_comment) @font-lock-comment-face
     (block_comment) @font-lock-comment-face)

   :language 'lean
   :feature 'string
   '((str_lit) @font-lock-string-face)

   :language 'lean
   :feature 'number
   '((num_lit) @font-lock-number-face)

   :language 'lean
   :feature 'constant
   '((true_const) @font-lock-constant-face
     (hole) @font-lock-builtin-face)

   :language 'lean
   :feature 'keyword
   `([,@my-lean-ts-mode--keywords] @font-lock-keyword-face
     [(eval) (check)] @font-lock-preprocessor-face)

   :language 'lean
   :feature 'definition
   '((def name: (identifier) @font-lock-function-name-face)
     (theorem name: (identifier) @font-lock-function-name-face)
     (axiom name: (identifier) @font-lock-function-name-face)
     (structure name: (identifier) @font-lock-type-face)
     (inductive name: (identifier) @font-lock-type-face)
     (ctor_alt name: (identifier) @font-lock-constant-face)
     (namespace name: (identifier) @font-lock-type-face)
     (section name: (identifier) @font-lock-type-face)
     (end name: (identifier) @font-lock-type-face))

   :language 'lean
   :feature 'type
   '((explicit_binder type: (identifier) @font-lock-type-face)
     (field type: (identifier) @font-lock-type-face)
     (def type: (identifier) @font-lock-type-face)))
  "Tree-sitter font-lock settings for `my-lean-ts-mode'.")

(defun my-lean-ts-mode--defun-name (node)
  "Return the declaration name of NODE for Imenu."
  (when-let* ((name-node (treesit-node-child-by-field-name node "name")))
    (treesit-node-text name-node t)))

;;;###autoload
(define-derived-mode my-lean-ts-mode prog-mode "Lean4"
  "Lightweight Tree-sitter major mode for reading Lean 4 files."
  :syntax-table my-lean-ts-mode--syntax-table
  (when (treesit-ready-p 'lean)
    (treesit-parser-create 'lean)
    (setq-local comment-start "-- "
                comment-end ""
                comment-start-skip "--+\\s-*"
                treesit-font-lock-settings my-lean-ts-mode--font-lock-settings
                treesit-font-lock-feature-list
                '((comment definition)
                  (keyword string)
                  (constant number type))
                treesit-simple-imenu-settings
                '(("Def" "\\`def\\'" nil nil)
                  ("Theorem" "\\`theorem\\'" nil nil)
                  ("Structure" "\\`structure\\'" nil nil)
                  ("Inductive" "\\`inductive\\'" nil nil)
                  ("Axiom" "\\`axiom\\'" nil nil)
                  ("Namespace" "\\`namespace\\'" nil nil))
                treesit-defun-name-function #'my-lean-ts-mode--defun-name)
    (treesit-major-mode-setup)))

(provide 'my-lean-ts-mode)
;;; my-lean-ts-mode.el ends here

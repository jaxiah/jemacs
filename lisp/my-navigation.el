;; -*- lexical-binding: t; -*-

;;; my-navigation.el --- buffers and windows

(when (my/package-available-p 'which-key)
  (use-package which-key
    :ensure nil
    :hook (after-init . which-key-mode)
    :custom (which-key-idle-delay 0.5)))

(when (my/package-available-p 'beacon)
  (use-package beacon
    :ensure nil
    :hook (after-init . beacon-mode)))

(when (my/package-available-p 'expand-region)
  (use-package expand-region
    :ensure nil
    :bind (("C-= =" . er/expand-region)
           ("C-= w" . er/mark-word)
           ("C-= s" . er/mark-symbol)
           ("C-= p" . er/mark-symbol-with-prefix)
           ("C-= n" . er/mark-next-accessor)
           ("C-= m" . er/mark-method-call)
           ("C-= i q" . er/mark-inside-quotes)
           ("C-= a q" . er/mark-outside-quotes)
           ("C-= i (" . er/mark-inside-pairs)
           ("C-= a (" . er/mark-outside-pairs)
           ("C-= c" . er/mark-comment)
           ("C-= u" . er/mark-url)
           ("C-= e" . er/mark-email)
           ("C-= d" . er/mark-defun))))

(when (my/package-available-p 'ace-window)
  (use-package ace-window
    :ensure nil
    :bind ([remap other-window] . ace-window)
    :custom-face
    (aw-leading-char-face ((t (:inherit font-lock-keyword-face
                                        :height 3.0 :weight bold))))))

(when (my/package-available-p 'avy)
  (use-package avy
    :ensure nil
    :bind (("M-g c" . avy-goto-char)
           ("M-g w" . avy-goto-word-1)
           ("M-g l" . avy-goto-line))))

(when (my/package-available-p 'iedit)
  (use-package iedit
    :ensure nil
    :bind ("C-;" . iedit-mode)))

(require 'my-project)

(when (my/package-available-p 'projectile)
  (use-package projectile
    :ensure nil
    :init
    ;; Set these before `projectile-mode' loads the package, so it never reads
    ;; the old root-level files left by an earlier configuration.
    (setq projectile-known-projects-file
          (expand-file-name "projectile-bookmarks.eld" my-data-directory)
          projectile-frecency-file
          (expand-file-name "projectile-frecency.eld" my-data-directory))
    (projectile-mode 1)
    :bind-keymap ("C-c p" . projectile-command-map)
    :custom
    (projectile-completion-system 'default)
    (projectile-indexing-method 'alien)
    (projectile-generic-command "rg --files --null")
    :config
    ;; Keep Python projects discoverable even when they have no VCS metadata.
    (dolist (marker '("pyproject.toml" "pyrightconfig.json"))
      (add-to-list 'projectile-project-root-files marker))))

(when (my/package-available-p 'magit)
  (use-package magit
    :ensure nil
    :commands magit-status
    :bind ("C-x g" . magit-status)))

(when (my/package-available-p 'nerd-icons)
  (use-package nerd-icons
    :ensure nil
    :defer t
    :custom
    ;; Use the installed Nerd Font instead of the missing default
    ;; "Symbols Nerd Font Mono" so icons render instead of hex boxes.
    (nerd-icons-font-family "Maple Mono NL NF CN")))

(when (my/package-available-p 'treemacs)
  (use-package treemacs
    :ensure nil
    :defer t
    :bind ("C-x C-n" . treemacs)
    :custom
    (treemacs-persist-file
     (expand-file-name "treemacs-persist" my-data-directory))
    (treemacs-width 36)
    (treemacs-indentation 2)
    (treemacs-collapse-dirs 3)
    (treemacs-show-hidden-files t)
    :config
    (treemacs-follow-mode 1)
    ;; Avoid Windows w32notify stalls; press `g' in Treemacs or rely on Magit
    ;; hooks to refresh the tree.
    (treemacs-filewatch-mode -1)
    (treemacs-fringe-indicator-mode 'always)
    (define-key treemacs-mode-map [mouse-1] #'treemacs-single-click-expand-action)
    (when (executable-find "git")
      (treemacs-git-mode 'simple))))

(when (my/package-available-p 'treemacs-nerd-icons)
  (use-package treemacs-nerd-icons
    :ensure nil
    :after (treemacs nerd-icons)
    :config
    (treemacs-load-theme "nerd-icons")))

(when (my/package-available-p 'treemacs-projectile)
  (use-package treemacs-projectile
    :ensure nil
    :after (treemacs projectile)))

(when (my/package-available-p 'treemacs-magit)
  (use-package treemacs-magit
    :ensure nil
    :after (treemacs magit)))

(provide 'my-navigation)

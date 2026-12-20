;; -*- lexical-binding: t; -*-

;;; prompt-init.el --- minimal fast-startup Emacs profile for CLI $EDITOR

;; Loaded via: emacs -Q -l C:/Users/cookc/AppData/Roaming/.emacs.d/prompt-init.el
;; Intentionally avoids package.el, custom.el, daemons, backups, and state files.

(when (eq system-type 'windows-nt)
  (setq w32-get-true-file-attributes nil))

;; Predictable UTF-8 handling on Windows (avoid cp437 / iso-latin-1-dos prompts).
(set-language-environment "UTF-8")
(prefer-coding-system 'utf-8)
(set-default-coding-systems 'utf-8)
(set-file-name-coding-system 'utf-8)
(set-terminal-coding-system 'utf-8)
(set-keyboard-coding-system 'utf-8)
(setq default-buffer-file-coding-system 'utf-8-unix)

;; Clean, compact GUI frame without chrome.
(setq frame-inhibit-implied-resize t
      inhibit-startup-screen t
      inhibit-startup-message t
      initial-scratch-message nil
      ring-bell-function #'ignore
      use-dialog-box nil
      frame-title-format '("%b — Emacs (quick)"))

(dolist (mode '(menu-bar-mode tool-bar-mode scroll-bar-mode))
  (when (fboundp mode)
    (funcall mode -1)))

(dolist (frame-alist-var '(default-frame-alist initial-frame-alist))
  (dolist (param '((width . 180)
                   (height . 60)
                   (menu-bar-lines . 0)
                   (tool-bar-lines . 0)
                   (vertical-scroll-bars)))
    (set frame-alist-var
         (cons param (assq-delete-all (car param)
                                      (symbol-value frame-alist-var))))))

(defconst my-prompt-font-candidates
  '("Maple Mono NL NF CN" "Cascadia Mono" "Consolas" "Segoe UI Mono")
  "Font families tried in order on graphical frames.")

(defun my-prompt/setup-frame (&optional frame)
  "Apply preferred font, center FRAME, and focus it for immediate typing."
  (setq frame (or frame (selected-frame)))
  (when (display-graphic-p frame)
    (with-selected-frame frame
      (let ((family (catch 'found
                      (dolist (cand my-prompt-font-candidates)
                        (when (find-font (font-spec :family cand))
                          (throw 'found cand))))))
        (when family
          (set-face-attribute 'default frame :family family :height 110)))
      (let ((workarea (cdr (assq 'workarea (frame-monitor-attributes frame)))))
        (when (= (length workarea) 4)
          (set-frame-position
           frame
           (+ (nth 0 workarea) (max 0 (/ (- (nth 2 workarea) (frame-pixel-width frame)) 2)))
           (+ (nth 1 workarea) (max 0 (/ (- (nth 3 workarea) (frame-pixel-height frame)) 2))))))
      (select-frame-set-input-focus frame))))

(add-hook 'window-setup-hook #'my-prompt/setup-frame)
(load-theme 'wombat t)

;; Temporary-file hygiene: leave no backups, auto-saves, or lockfiles behind.
(setq make-backup-files nil
      auto-save-default nil
      auto-save-list-file-prefix nil
      create-lockfiles nil)

;; Core editing ergonomics aligned with jemacs.
(setq column-number-mode t
      history-length 100
      scroll-conservatively 100
      scroll-margin 3
      save-interprogram-paste-before-kill t
      select-enable-clipboard t
      select-enable-primary nil)
(setq-default indent-tabs-mode nil)

(delete-selection-mode 1)
(electric-pair-mode 1)
(show-paren-mode 1)
(global-visual-line-mode 1)

;; Keep M-z as default `zap-to-char' and bind M-Z to `zap-up-to-char'.
(autoload 'zap-up-to-char "misc"
  "Kill up to, but not including ARGth occurrence of CHAR." t)
(global-set-key (kbd "M-Z") #'zap-up-to-char)

;; Quick save-and-exit / abort-and-exit for CLI prompt & commit editing.
(defun my-prompt/save-and-quit ()
  "Save the current buffer if visiting a file, then exit Emacs."
  (interactive)
  (when (and (buffer-file-name) (buffer-modified-p))
    (save-buffer))
  (kill-emacs 0))

(defun my-prompt/abort-and-quit ()
  "Discard unsaved changes and exit Emacs with non-zero status."
  (interactive)
  (set-buffer-modified-p nil)
  (kill-emacs 1))

(global-set-key (kbd "C-c C-c") #'my-prompt/save-and-quit)
(global-set-key (kbd "C-c C-k") #'my-prompt/abort-and-quit)

(provide 'prompt-init)
;;; prompt-init.el ends here

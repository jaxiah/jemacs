;; -*- lexical-binding: t; -*-

;;; my-project.el --- Bound project operations to working directories

(require 'project)

(defun my/project-home-directory-p (directory)
  "Return non-nil if DIRECTORY is the local home or Windows profile root."
  (unless (file-remote-p directory)
    (let ((name (directory-file-name (expand-file-name directory)))
          (windows (eq system-type 'windows-nt)))
      (seq-some
       (lambda (home)
         (when (and home (not (string-empty-p home)))
           (eq t (compare-strings name nil nil
                                  (directory-file-name (expand-file-name home))
                                  nil nil windows))))
       (list "~" (and windows (getenv "USERPROFILE")))))))

(defun my/project-directory-p (directory)
  "Return non-nil if DIRECTORY is suitable as a project root."
  (let ((local-name (file-local-name (expand-file-name directory))))
    (and (file-name-parent-directory local-name)
         ;; Emacs considers the UNC host to be the parent of a share.
         (not (and (eq system-type 'windows-nt)
                   (string-match-p "\\`//[^/]+/[^/]+/?\\'" local-name)))
         (not (my/project-home-directory-p directory)))))

(defun my/project-check-directory (directory)
  "Return DIRECTORY or reject it as a project workspace."
  (unless (my/project-directory-p directory)
    (user-error "Choose a project subdirectory instead of the filesystem, share, or home root %s"
                directory))
  directory)

(defun my/project-current (find &optional prompt directory)
  (when-let* ((project (funcall find prompt directory)))
    (let ((root (project-root project)))
      (cond ((my/project-directory-p root) project)
            (prompt (my/project-check-directory root))))))

(defun my/project-check-files (project &optional directories)
  (my/project-check-directory (project-root project))
  (mapc #'my/project-check-directory directories))

(advice-add 'project-current :around #'my/project-current)
(advice-add 'project-files :before #'my/project-check-files)
(advice-add 'project-switch-project :before #'my/project-check-directory)

(when (boundp 'project-list-exclude)
  (add-to-list 'project-list-exclude
               (lambda (project) (not (my/project-directory-p (project-root project))))))

(defun my/projectile-filter-root (root)
  (and root (my/project-directory-p root) root))

(with-eval-after-load 'projectile
  (advice-add 'projectile-project-root :filter-return #'my/projectile-filter-root)
  (advice-add 'projectile-ensure-project :filter-return #'my/project-check-directory)
  (advice-add 'projectile-project-files :before #'my/project-check-directory))

(defvar eglot-lsp-context)

(defun my/eglot-ensure-in-project (start)
  ;; Eglot falls back to default-directory when no project is detected.
  (let ((eglot-lsp-context t))
    (when (and buffer-file-name (project-current))
      (funcall start))))

(defun my/eglot-check-workspace (_modes project &rest _)
  (my/project-check-directory (project-root project)))

(defun my/eglot-disable-file-watchers (caps)
  "Disable `didChangeWatchedFiles' registration to avoid slow w32notify watches."
  (when-let* ((ws (copy-sequence (plist-get caps :workspace))))
    (setq caps (plist-put (copy-sequence caps)
                          :workspace
                          (plist-put ws :didChangeWatchedFiles
                                     '(:dynamicRegistration :json-false)))))
  caps)

(with-eval-after-load 'eglot
  (when (boundp 'eglot-watch-files-outside-project-root)
    (setq eglot-watch-files-outside-project-root nil))
  (when (boundp 'eglot-events-buffer-config)
    (setq eglot-events-buffer-config '(:size 0 :format short)))
  (advice-add 'eglot-client-capabilities :filter-return #'my/eglot-disable-file-watchers)
  (advice-add 'eglot-ensure :around #'my/eglot-ensure-in-project)
  ;; The connection entry point also covers explicit requests and reconnects.
  (advice-add 'eglot--connect :before #'my/eglot-check-workspace))

(provide 'my-project)

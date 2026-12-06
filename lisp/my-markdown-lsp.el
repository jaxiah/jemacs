;; -*- lexical-binding: t; -*-

;;; my-markdown-lsp.el --- Markdown Oxide for Eglot

(require 'eglot)

(defclass my/markdown-oxide-server (eglot-lsp-server) ())

(setf (alist-get '((markdown-mode :language-id "markdown")
                   (gfm-mode :language-id "markdown"))
                 eglot-server-programs nil nil #'equal)
      '(my/markdown-oxide-server "markdown-oxide"))

(cl-defmethod jsonrpc-connection-send :around
  ((server my/markdown-oxide-server) &rest _args &key method id &allow-other-keys)
  ;; Oxide 0.25.12 rejects `params: null' on shutdown.
  (if (eq method :shutdown)
      (cl-call-next-method server :id id :method method)
    (cl-call-next-method)))

(defun my/eglot-shutdown-markdown-oxide (shutdown server &rest args)
  (if (not (object-of-class-p server 'my/markdown-oxide-server))
      (apply shutdown server args)
    (condition-case err
        (apply shutdown server args)
      (jsonrpc-error
       ;; This version of Oxide exits successfully without replying.
       (let ((process (jsonrpc--process server)))
         (unless (and (equal (alist-get 'jsonrpc-error-code (cdr err)) -1)
                      (eq (process-status process) 'exit)
                      (zerop (process-exit-status process)))
           (signal (car err) (cdr err))))))))

(advice-add 'eglot-shutdown :around #'my/eglot-shutdown-markdown-oxide)

;; Keep old .marksman.toml files usable as project-root markers.
(with-eval-after-load 'project
  (when (boundp 'project-vc-extra-root-markers)
    (dolist (marker '(".obsidian" ".moxide.toml" ".marksman.toml"))
      (add-to-list 'project-vc-extra-root-markers marker))))

(with-eval-after-load 'projectile
  (dolist (marker '(".obsidian" ".moxide.toml" ".marksman.toml"))
    (add-to-list 'projectile-project-root-files-bottom-up marker)))

(provide 'my-markdown-lsp)

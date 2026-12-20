;; -*- lexical-binding: t; -*-

;;; my-wsl.el --- Portable TRAMP integration for Windows Subsystem for Linux

(when (eq system-type 'windows-nt)
  (defun my/wsl-list-distros ()
    "Return a list of installed WSL distribution names on this machine."
    (when-let* ((wsl (executable-find "wsl.exe")))
      (let ((process-environment (cons "WSL_UTF8=1" process-environment)))
        (with-temp-buffer
          (when (zerop (call-process wsl nil t nil "-l" "-q"))
            (let (distros)
              (dolist (line (split-string (buffer-string) "\r?\n" t))
                (let ((name (string-trim (replace-regexp-in-string "\0" "" line))))
                  (unless (string-empty-p name)
                    (push name distros))))
              (nreverse distros)))))))

  (defun my/tramp-wsl-completion (_ignored)
    "TRAMP host completion function for installed WSL distributions."
    (mapcar (lambda (distro) (list nil distro))
            (my/wsl-list-distros)))

  (defun my/open-wsl (&optional distro)
    "Open the home directory of a WSL distribution via TRAMP.
When only one distribution is installed, open it directly; otherwise
prompt with completion."
    (interactive)
    (let* ((distros (my/wsl-list-distros))
           (chosen (or distro
                       (cond
                        ((null distros)
                         (user-error "No WSL distributions found via wsl.exe"))
                        ((= (length distros) 1)
                         (car distros))
                        (t
                         (completing-read "WSL distro: " distros nil t))))))
      (find-file (format "/wsl:%s:~/" chosen))))

  (with-eval-after-load 'tramp
    (add-to-list 'tramp-methods
                 '("wsl"
                   (tramp-login-program "wsl.exe")
                   (tramp-login-args
                    (("-d" "%h") ("-u" "%u")
                     ("-e" "script" "-qefc" "/bin/sh" "/dev/null")))
                   (tramp-direct-async ("/bin/sh" "-c"))
                   (tramp-remote-shell "/bin/sh")
                   (tramp-remote-shell-login ("-l"))
                   (tramp-remote-shell-args ("-c"))
                   (tramp-completion-use-cache nil)))
    (tramp-set-completion-function
     "wsl" '((my/tramp-wsl-completion "")))
    ;; Avoid `tramp-own-remote-path' because WSL appends Windows `/mnt/c/Program Files/...'
    ;; entries containing spaces that break TRAMP's unquoted PATH assignments.
    (add-to-list 'tramp-remote-path "~/.local/bin")
    (add-to-list 'tramp-remote-path "~/.cargo/bin")
    (setq tramp-verbose 1
          remote-file-name-inhibit-locks t
          remote-file-name-inhibit-auto-save-visited t)))

(provide 'my-wsl)
;;; my-wsl.el ends here

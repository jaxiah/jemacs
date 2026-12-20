# jemacs

A Windows-friendly, vanilla-style Emacs configuration. It keeps packages,
state, backups, and native-compilation caches inside the configuration
directory instead of using the default Emacs directory.

## Requirements

- Emacs 29.1 or newer; the Chocolatey build is supported.
- Git and ripgrep are recommended.
- C/C++ support expects `clangd` and optionally `clang-format`.
- Python support works with Eglot-compatible language servers and optionally
  `black` and `debugpy`.
- Markdown uses [Markdown Oxide](https://github.com/Feel-ix-343/markdown-oxide)
  for navigation and [Prettier](https://prettier.io/) for formatting.

Package downloads use the local proxy `localhost:4878` by default. Set
`my-package-proxy` to `nil` in `custom.el` to use a direct connection.

## Starting Emacs

Double-click `run-emacs-server.cmd` to start the Emacs daemon for this
configuration. It uses the default server name and keeps its authentication
file at `data/server/server`. The console briefly confirms that the server
is ready or already running.

In Explorer, choose **Open with** → **Emacs Client** to connect to the daemon.
Closing the last client frame leaves the daemon running.

On a new Windows profile, install GNU Emacs, then run this from the
configuration directory:

```powershell
powershell.exe -NoProfile -File .\register-emacs-client.ps1
```

The script registers **Emacs Client** in Start and Explorer with the Emacs
icon, and adds `emcl.cmd` to the current user's `PATH`. After starting the
daemon, search for **Emacs Client** in Start or use `emcl` from a new
terminal. These entries share the same launcher, which calls
`emacsclientw.exe` directly. Use `emcl ".\notes.md"` to open a file from the
terminal.

If Emacs is in a custom location, append `-EmacsBin 'D:\Apps\Emacs\bin'`.
The server and client use the selected installation. Run registration again
to rebuild the launcher after an update or after moving the configuration or
the Emacs installation.

In Explorer, right-click a file and select **Open with** → **Choose another
app** → **Emacs Client**. Set a default for that file type in the dialog if
you want one. The registration script adds the application to the chooser
without setting file-type defaults.

Right-click a folder icon or an empty area inside a folder and choose
**Open in Emacs Client** to open that folder in Dired. On Windows 11, look
under **Show more options**.

### Quick CLI editor (`prompt-init.el`)

For CLI `$EDITOR` / `$VISUAL` prompts (such as `agy`, Codex, or `git commit`)
without starting a daemon or loading packages, use:

```text
emacs -Q -l C:/Users/cookc/AppData/Roaming/.emacs.d/prompt-init.el
```

It opens a clean, UTF-8, `180x60` GUI frame (`wombat` theme,
`Maple Mono NL NF CN` font, soft line wrapping, clipboard integration, `M-Z` for
`zap-up-to-char`, and no backup/auto-save/lock files). Press `C-c C-c` to save
and exit (`0`), or `C-c C-k` to discard changes and abort (`1`). Standard
`C-x C-s` / `C-x C-c` also work.

## Editing experience

- Standard Emacs keybindings are used; `M-z` keeps the default `zap-to-char` and `M-Z` runs `zap-up-to-char`.
- Vertico, Orderless, Consult, Marginalia, Embark, Corfu, and Cape provide
  completion and navigation.
- Projectile, Magit, Ace Window, Avy, Expand Region, Which-Key, and Beacon are
  available without replacing normal Emacs workflows.
- Projectile uses `alien` indexing with `rg --files --null` for fast project
  file listing.
- In Orderless minibuffer completion, prefix a component with `;` (for example
  `;zw`) to enable Chinese pinyin matching on demand.
- `C-;` toggles `iedit-mode` to edit all occurrences of the symbol or region
  in the buffer (press `C-0 C-;` to restrict to the current function).
- For cross-file edits, export `consult-ripgrep` results via `C-.` then `E`,
  enter `wgrep` with `C-c C-p`, edit, and apply with `C-c C-c` (`C-c C-k`
  aborts).
- `C-x C-n` toggles `treemacs` (with Nerd Font icons, Git status, and
  single-click expand/open; `treemacs-filewatch-mode` is disabled to avoid
  `w32notify` stalls on Windows—press `g` to refresh).
- On Windows, `M-x my/open-wsl` (or `C-x C-f /wsl:` with Tab completion)
  opens installed WSL distributions over TRAMP without needing SSH.
- `C-s` starts isearch with the active region when one exists.
- `C-u C-x C-f` opens a file literally.
- `C-x C-r` opens recent files, and `C-x C-b` uses Ibuffer.
- C/C++ and Python use Eglot. Tree-sitter modes are selected automatically when
  their grammars are installed.
- Eglot starts automatically for files in recognized projects. For a loose
  file, `M-x eglot` uses its containing directory as a temporary workspace.
  Project commands and Eglot reject drive roots, network-share roots, and
  the home and Windows user-profile directories as workspace roots. Projects
  in their subdirectories still work. Eglot disables dynamic
  `didChangeWatchedFiles` watching to avoid slow `w32notify` teardown on
  Windows (buffer auto-revert is unaffected); run `M-x eglot-reconnect` after
  large external file changes.
- Dape and formatting support are available as optional programming tools.
- Exiting, saving, and modified-buffer prompts follow normal Emacs behavior.

### Common keybindings

| Keys | Action |
| --- | --- |
| `M-z` / `M-Z` | `zap-to-char` / `zap-up-to-char` (use `M--` to reverse) |
| `C-;` / `C-0 C-;` | `iedit-mode` in buffer / current function |
| `C-=` (`=`, `w`, `s`, `i q`, `a q`, `i (`, `a (`, `c`, `d`) | `expand-region` semantic selections |
| `M-g c` / `M-g w` / `M-g l` | `avy-goto-char` / `avy-goto-word-1` / `avy-goto-line` |
| `C-x o` | `ace-window` |
| `C-c p` | Projectile command map |
| `C-x g` / `C-x C-n` | `magit-status` / `treemacs` |
| `C-.` | `embark-act` (`E` exports search results for `wgrep`) |
| `C-c C-p` / `C-c C-c` / `C-c C-k` (in grep buffer) | Enter `wgrep` / apply edits / abort |
| `M-s r` / `M-s l` / `M-s g` / `M-s d` | `consult-ripgrep` / `consult-line` / `consult-grep` / `consult-find` |
| `M-g o` / `M-g i` / `M-g m` / `M-g k` | `consult-outline` / `consult-imenu` / `consult-mark` / `consult-global-mark` |
| `C-x b` / `C-x p b` / `M-y` | `consult-buffer` / `consult-project-buffer` / `consult-yank-pop` |
| `;` prefix (minibuffer) | On-demand Orderless pinyin matching (e.g. `;zw`) |
| `C-s` / `C-u C-x C-f` | Isearch with active region / open file literally |
| `C-x C-r` / `C-x C-b` | `recentf-open-files` / `ibuffer` |
| `M-;` / `M-o` (C/C++) | `comment-line` / `ff-find-other-file` |
| `C-c f` / `C-x C-a d` / `M-g -` | `format-all-buffer` / `dape` / open `init.el` |

### Using `iedit`

Put point on a symbol (or select a region) and press **`C-;`** to highlight
every matching occurrence in the buffer. Edit any highlighted occurrence and
all other occurrences update live; press **`C-;`** (or **`C-g`**) to exit.
(While `iedit-mode` is active, `M-;` temporarily toggles individual
occurrences instead of running `comment-line`.)

- **Entering `iedit` and scoping**:
  - `C-;` on a symbol — highlight all complete symbol matches in the buffer.
  - `C-;` during `isearch` (`C-s`) — edit all matches of the current search string.
  - `C-0 C-;` or `M-H` — restrict matches to the current function.
  - `C-1 C-;` — start from just the single occurrence at point, then expand
    with `M-n` / `M-p` (next/previous occurrence) or `M-}` / `M-{` (by line).
  - `M-I` — restrict matches to the current line.
  - Once `iedit-mode` is active, select a region and press `C-;` again to
    exclude matches outside that region (`C-u C-;` excludes inside it).
  - Note: pressing `C-;` with a region selected while `iedit-mode` is off
    matches that selected text across the buffer.
- **Navigation and filtering**:
  - `TAB` / `S-TAB` — jump to the next/previous occurrence.
  - `M-<` / `M->` — jump to the first/last occurrence.
  - `M-;` — exclude or re-include the occurrence at point.
  - `C-'` — hide/show unmatched context lines; `C-"` — hide/show matched lines.
- **Batch actions**:
  - `M-R` — replace all occurrences with new text.
  - `M-D` — delete all occurrences; `M-SPC` — replace with spaces.
  - `M-U` / `M-L` — uppercase / lowercase all occurrences.
  - `M-N` — insert incrementing numbers at all occurrences.
  - `C-?` — show the `iedit` occurrence key help.

## Tree-sitter

Run `powershell.exe -NoProfile -File .\install-treesit-grammars.ps1` from this
directory to build the C, C++, and Python grammars on Windows. The script uses
Git, the Tree-sitter CLI, and a C compiler, and puts the DLLs in
`data/tree-sitter/`. Emacs selects the matching Tree-sitter mode the next time
the file is opened after loading the configuration.

In a Tree-sitter buffer, `C-M-a` and `C-M-e` move to function boundaries,
`C-M-h` marks the function, and `C-M-t` can swap sibling expressions such
as two arguments. `M-x treesit-explore-mode` shows the syntax tree.

## Markdown

Put `markdown-oxide.exe` on PATH, for example in `C:\tools`. Prettier can be
installed with `npm install --global prettier`.

Eglot starts Markdown Oxide for files in Git repositories, Obsidian vaults
with `.obsidian/`, and directories containing `.moxide.toml`. Existing
`.marksman.toml` files also work as project root markers. Loose Markdown files
can be edited using `markdown-mode`.

- `M-.`: follow a Markdown or wiki link to its file or heading.
- `M-,`: return from a jump.
- `M-?`: find references to the heading or link at point.
- `M-g o` / `M-g i`: select a heading through Consult Outline / Imenu.
- `M-x consult-eglot-symbols`: search symbols across the workspace.
- `M-x eglot-rename` renames a heading and updates wiki links to it. Check
  regular Markdown anchors after renaming the heading.
- `M-x eglot-code-actions`: show the server's available code actions.
- `C-c f`: format the current buffer with Prettier through `format-all`.

Formatting is manual and independent of LSP. Prettier reads project
configuration and `.prettierignore`; its default `proseWrap: "preserve"` keeps
existing paragraph wrapping. No format-on-save hook is enabled.

For same-buffer display, `markdown-mode` already provides markup hiding
(`C-c C-x C-m`) and local inline images (`C-c C-x C-i`). These are display
toggles, not an external preview or a full WYSIWYG editor.

Useful commands:

- `M-x my/open-config` opens the main init file.
- `M-x my/package-report` reports package and external-tool availability.
- `M-x my/install-optional-packages` installs optional development packages.

## Startup diagnostics

Run a repeatable batch benchmark:

```powershell
.\benchmark-startup.ps1 -Runs 5
```

Emacs also reports its own initialization time in the echo area. Use
`M-x emacs-init-time` to display it again.

To collect a built-in CPU profiler report for one launch:

```powershell
.\profile-startup.ps1
```

The profiler report opens after startup and is saved under `data/`. Reopen a
saved profile with `M-x profiler-find-profile`.

## Troubleshooting

Start Emacs with init debugging enabled:

```bat
emacs.exe --debug-init --init-directory="C:\path\to\jemacs"
```

All generated state is kept in ignored directories such as `data/`, `cache/`,
and `packages/`.

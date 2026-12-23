# Vim Config Cheatsheet

**Leader key = `Space`** (so `<leader>f` means press `Space` then `f`).

Plugins: ALE, auto-pairs, fzf and perflens. Everything else is defined in `.vimrc`.

> 💡 Press **`<leader>?`** inside Vim at any time to open this cheatsheet in a new tab.

---

## Quick reference

| Key | Action |
|---|---|
| `<leader>f` | Find a file (fzf) and open it here |
| `<leader>g` | Find a file and open it in a **new tab** |
| `<leader>v` | Find a file and open it in a **vertical split** |
| `<leader>s` | Find a file and open it in a **horizontal split** |
| `<leader>b` | Switch between open buffers |
| `<leader>/` | Search the contents of every file in the project (ripgrep) |
| `<C-t>` | Toggle the file tree (netrw) |
| `<C-h/j/k/l>` | Move to the pane left / below / above / right |
| `<leader>z` | Zoom the current pane to full screen / restore |
| `<F9>` / `<F10>` | Previous / next tab |
| `<leader>t` | New tab |
| `<C-/>` | Toggle comment on the line / selection |
| `<leader>"` `'` `(` `[` `{` | Surround the word / selection with quotes or brackets |
| `<leader>l…` | Language tools (ALE), see below |
| `<leader>G` | Open gitui in the file's repository |
| `]c` / `[c` | Next / previous changed line (git) |
| `<leader>p` | Paste from the yank history (last 20 yanks) |
| `<leader>m` | Markdown preview (markdown files only) |
| `<leader>?` | This cheatsheet |

---

## Setup

Run **`./install_dependencies.sh`** from the repo. It installs the language tools
below, ripgrep and glow, links `~/.vimrc`, runs `:PlugInstall` and puts
`project_harness.sh` on your PATH.

**clangd needs a `compile_commands.json`** at or above the file, or types from other
headers show as undeclared. Projects made with `project_harness.sh` already get one
(`build.sh` links it). Otherwise:

| Build system | How to produce `compile_commands.json` |
|---|---|
| CMake | `cmake -B build -DCMAKE_EXPORT_COMPILE_COMMANDS=ON` then `ln -s build/compile_commands.json .` |
| Make / other | `sudo apt install bear`, then `bear -- make` |
| None | a `compile_flags.txt` at the project root, one flag per line (e.g. `-std=c++20`) |

After generating it, reopen Vim or run `:ALEStopAllLSPs` and `:e`. Check with `:ALEInfo`.

### Languages
| Language | Language server | `<leader>lf` formatter | Notes |
|---|---|---|---|
| C / C++ | clangd | trims whitespace only | needs `compile_commands.json` (above) |
| Python | pylsp | black | line-length warnings at 88, matching black |
| Rust | rust-analyzer | rustfmt | needs a `Cargo.toml`; runs clippy on save |

If rustup is installed, the script leaves the distro Rust packages out; add the
tools with `rustup component add rust-analyzer rustfmt clippy`.

---

## Files & navigation

### fzf (fuzzy finder)
| Key / Command | Action |
|---|---|
| `<leader>f` / `g` / `v` / `s` | Find file → open here / new tab / vsplit / split |
| `<leader>b` | `:Buffers` |
| `<leader>/` | `:Rg` — live ripgrep search across the project |
| `:History` | Recently opened files |
| `:BLines` | Search lines in the current buffer |
| `:Commits` / `:BCommits` | Browse git commits / commits for current file |
| `<C-t>` / `<C-x>` / `<C-v>` | Open selection in tab / split / vsplit **(inside fzf)** |
| `<Tab>` | Multi-select **(inside fzf)** |

### File tree (netrw, built in)
| Key | Action |
|---|---|
| `<C-t>` | Toggle the tree on the left |
| `<CR>` | Open file / expand directory |
| `-` | Go up to the parent directory |
| `%` / `d` | New file / new directory |
| `D` / `R` | Delete / rename |
| `gh` | Toggle hidden files |
| `I` | Show the netrw help banner |

Files open in the window you were in before the tree. To refresh the tree, press `<C-t>` twice.

### Windows, splits & tabs
| Key | Action |
|---|---|
| `<C-h>` / `<C-j>` / `<C-k>` / `<C-l>` | Move to the pane left / below / above / right |
| `<leader>z` | Zoom the current pane to full screen; press again to restore |
| `<F9>` / `<F10>` | Previous / next tab (also works in insert mode) |
| `<leader>t` | New tab |
| `:vsplit` / `:split` | Split the current file vertically / horizontally |
| `<C-w>q` | Close the current pane |
| `<C-w>=` | Equalise pane sizes |
| `<C-w>N` | In a **terminal** pane (e.g. the glow preview): Terminal-Normal mode, to scroll |

Mouse is enabled, so you can also click into a pane, drag borders and scroll.

---

## Code intelligence — ALE (`<leader>l` = "language")

| Key | Action |
|---|---|
| `<leader>ll` | Toggle ALE on / off |
| `<leader>lh` | Hover info (type, docs) |
| `<leader>ld` | Go to definition |
| `<leader>lt` | Go to type definition |
| `<leader>lr` | List references |
| `<leader>lR` | Rename the symbol under the cursor |
| `<leader>ln` / `<leader>lp` | Next / previous problem (error or warning) |
| `<leader>le` | Explain the problem under the cursor (full message) |
| `<leader>lf` | Format the file (black / rustfmt; whitespace trim for C/C++) |
| `<C-o>` | Jump back after going to a definition (built in) |
| `<Tab>` / `<S-Tab>` | Completion menu: move down / up through the suggestions |
| `<CR>` | Completion menu: confirm the chosen suggestion (newline if none chosen) |
| `<C-x><C-o>` | LSP completion (also pops up automatically as you type) |
| `:ALEInfo` | Show ALE status / which linters ran |

Gutter signs: `E>` = error, `W>` = warning. Works in **C/C++**, **Python** and **Rust**.

---

## Git

Changed lines since the last `git add` are marked in the sign column: `+` added,
`~` changed, `_` deleted. The marks refresh when you enter a buffer or save.

| Key | Action |
|---|---|
| `<leader>G` | Open gitui in the current file's repository (`git status` in a split if gitui isn't installed) |
| `]c` / `[c` | Next / previous change (in diff mode, vim's own diff jumps) |

---

## Editing

### Comments
| Key | Action |
|---|---|
| `<C-/>` | Toggle comments on the line, the selection, or `[count]` lines (uses the file type's comment style) |

### auto-pairs
Brackets and quotes close automatically; deleting an opening one deletes its match. **(automatic)**

### Surround — quotes & brackets
| Key | Action |
|---|---|
| `<leader>"` / `<leader>'` | Wrap the word under the cursor (or the selection) in `""` / `''` |
| `<leader>(` / `<leader>[` / `<leader>{` | Wrap the word (or the selection) in `()` / `[]` / `{}` |

### Blank lines
| Key | Action |
|---|---|
| `[<Space>` / `]<Space>` | Add a blank line above / below, staying in normal mode (takes a count: `3]<Space>`) |

### Yank history
Every yank (`y`, not `d`/`c`) is saved to `~/.vim_yank_history`, newest first,
shared by all open Vims. Re-yanking something moves it back to the top.
Yanks over 100 KB aren't saved (they still work as normal yanks), so the file
never grows past about 2 MB.

| Key | Action |
|---|---|
| `<leader>p` | Pop up the last 20 yanks |
| `j` / `k`, `<CR>` | (in the popup) choose, then paste after the cursor |
| `1`–`9` | (in the popup) paste that entry straight away |
| `<Esc>` | (in the popup) cancel |

---

## Markdown (markdown files only)

| Key / Command | Action |
|---|---|
| `<leader>m` | Toggle a rendered preview (glow) in a split on the right; refreshes on save |
| `<leader>M` | Toggle inline rendering of the markup in the file itself |
| `]]` / `[[` | Next / previous heading (built in) |

glow keeps the `##` markers on H2+ headings deliberately (a terminal can't change
font size, so the `#` count shows the heading depth).

---

## Clipboard

This Vim is built without clipboard support (`-clipboard`), so `"+y` doesn't reach the
system clipboard, and `set clipboard=unnamedplus` has no effect.
`sudo apt install vim-gtk3` gives a Vim with clipboard support.

---

## LLM completion — llm-complete (local server on `localhost:5000`)

Insert-mode ghost-text completion; only active when the plugin is installed in
`.vim/pack/llm/` and your LLM server is running.

| Key | Action |
|---|---|
| `<Tab>` | Accept the whole suggestion |
| `<M-Right>` / `<C-Right>` / `<M-w>` | Accept one word |
| `<M-Down>` / `<C-Down>` / `<M-l>` | Accept one line |
| `<C-]>` | Manually trigger a suggestion |
| `<C-e>` | Dismiss the current suggestion |

Commands: `:LLMHealth`, `:LLMEnable` / `:LLMDisable`, `:LLMTrigger`, `:LLMStatus`.

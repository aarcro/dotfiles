# Neovim Keybindings & Features Reference

Configured in [init.lua](dotfiles/nvim/init.lua) and [home.nix](home.nix).  
**`<Leader>` is `,` (comma).**

---

## 1. General & Ergonomics

| Key | Mode | Action |
| :--- | :--- | :--- |
| `,,` | Insert, Visual | Exit to Normal mode (`<Esc>`) |
| `,,,` | Insert | Insert a literal `,` and exit to Normal mode |
| `;` | Normal | Enter command mode (`:`) |
| `cc` | Normal | Change 'til (`ct`) |
| `>` / `<` | Visual | Indent / dedent and keep visual selection (`>gv` / `<gv`) |
| `,/` | Normal | Clear search highlights (`:nohlsearch`) |
| `,p` | Normal | Toggle spell checking (`:setlocal spell!`) |
| `,zz` | Normal | Toggle vertically centered cursor (`scrolloff` `0` ↔ `999`) |

*(Note: Neovim handles terminal bracketed paste automatically, so the old `<C-p>` paste toggle is no longer needed.)*

---

## 2. Tabs & Fuzzy File Finder (`fzf-lua`)

| Key | Mode | Action |
| :--- | :--- | :--- |
| `<C-h>` / `<C-l>` | Normal, Insert | Switch to previous / next tab (`:tabprevious` / `:tabnext`) |
| `<C-n>` | Normal | Open `:tabnew ` prompt for manual path entry (use for gitignored/hidden files) |
| `,o` | Normal | Fuzzy-find files (`fzf-lua`), opens selection in current window |
| `,n` | Normal | Fuzzy-find files (`fzf-lua`), opens selection in a **new tab** |
| `,fg` | Normal | Live grep across workspace via `ripgrep` |

### Inside the `fzf-lua` Picker
| Key | Action |
| :--- | :--- |
| `<Enter>` | Open selected file (current window via `,o`, new tab via `,n`) |
| `<C-t>` | Open selected file in a new tab |
| `<C-s>` / `<C-v>` | Open selected file in a horizontal / vertical split |
| `<Esc>` | Cancel cleanly without opening an empty tab |

---

## 3. Code Autocomplete (`blink.cmp` — `super-tab` preset)

Completions come automatically from **LSP** (`basedpyright` / `ruff`), **file paths**, and **open buffers**.

| Key | Action |
| :--- | :--- |
| `<Tab>` | Accept the selected completion item (or insert a normal tab when menu is closed) |
| `<C-n>` / `<Down>` | Select next completion item |
| `<C-p>` / `<Up>` | Select previous completion item |
| `<C-Space>` | Manually open completion menu / toggle docs |
| `<C-e>` | Close completion menu |
| `<C-y>` | Accept selected completion item explicitly |
| `<C-b>` / `<C-f>` | Scroll completion documentation up / down |
| `<C-k>` | Toggle function signature help |

---

## 4. LSP (`basedpyright` + `ruff`)

- **`ruff`** (also available globally in Zsh) handles linting, import sorting, and formatting.
- **`basedpyright`** handles type checking, definitions, hover docs, references, and rename.

| Key | Mode | Action |
| :--- | :--- | :--- |
| `gd` | Normal | Go to definition |
| `,fm` | Normal | Format buffer via LSP (`ruff`) |
| `K` | Normal | Show hover documentation *(Neovim built-in)* |
| `gra` | Normal, Visual | Code actions — e.g. Ruff organize imports / quick fixes *(Neovim built-in)* |
| `grn` | Normal | Rename symbol across project *(Neovim built-in)* |
| `grr` | Normal | List all references *(Neovim built-in)* |
| `[d` / `]d` | Normal | Jump to previous / next diagnostic *(Neovim built-in)* |

---

## 5. Surround (`nvim-surround`)

| Key | Mode | Example / Action |
| :--- | :--- | :--- |
| `ys{motion}{char}` | Normal | Add surrounding: `ysiw"` wraps word in `"..."`, `yss)` wraps line in `(...)` |
| `cs{old}{new}` | Normal | Change surrounding: `cs'"` changes `'foo'` → `"foo"` |
| `ds{char}` | Normal | Delete surrounding: `ds"` removes surrounding quotes |
| `S{char}` | Visual | Wrap visual selection with `{char}` |

*(Tip: use `"`/`'`/`(`/`)`/`[`/`]`/`{`/`}` — opening brackets add a space inside, closing brackets do not.)*

---

## 6. Treesitter Syntax & Folding

Treesitter parsers are pre-installed via Nix for `bash`, `dockerfile`, `hcl`, `javascript`, `json`, `lua`, `markdown`, `nix`, `python`, `sql`, `terraform`, `toml`, `tsx`, `typescript`, and `yaml`. Files open completely unfolded (`foldlevelstart = 99`).

| Key | Mode | Action |
| :--- | :--- | :--- |
| `f` | Normal | Toggle fold under cursor (`za`) |
| `F` | Normal | Toggle all folds open / closed (`zR` / `zM`) |

---

## 7. Text Editing, Sorting & Debug Snippets

| Key | Mode | Action |
| :--- | :--- | :--- |
| `,t` | Normal | Strip trailing whitespace across buffer (preserves cursor) |
| `,s` | Normal | Sort current paragraph case-insensitively (`vip:sort i`) |
| `,S` | Normal | Sort comma-separated items on the current line |
| `,c` | Normal | Break a comma-separated line onto multiple indented lines |
| `,it` | Visual | Interleave two contiguous equal-sized blocks of lines |
| `,b` | Normal | Insert `import pdb; pdb.set_trace() # BREAKPOINT` above current line |
| `,d` | Normal | Insert Django debug template tag above current line |

---

## 8. Custom Commands & Abbreviations

| Command | Action |
| :--- | :--- |
| `:DiffSaved` | Open vertical diff comparing current buffer against saved file on disk |
| `:SS <pattern>` | Literal search (automatically escapes `/` and `\` regex characters) |
| `:Fixquote` | Convert curly quotes (`“` `”` `’`) to HTML entities |
| `:GoWide` | Convert commas to tabs with `ts=40` and `nowrap` for inspecting CSVs |
| `:Shell <cmd>` | Run shell command and display output in a bottom scratch split |
| `:Git [args]` | Run `git <args>` in a bottom scratch split |
| `:Gdif [args]` | Run `git diff <args>` with diff highlighting in a bottom scratch split |
| `cwd` / `cd.` | Command-line abbreviations that expand to `lcd %:p:h` (cd to current file's dir) |

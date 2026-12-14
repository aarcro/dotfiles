-- Lightweight Neovim config preserving core Vim settings & keybindings
vim.g.mapleader = ","

local opt = vim.opt
opt.modeline = true
-- Apple Terminal.app does not support 24-bit truecolor; forcing termguicolors
-- causes it to drop all syntax colors. Enable only on truecolor terminals.
local colorterm = vim.env.COLORTERM or ""
local is_truecolor = vim.env.TERM_PROGRAM ~= "Apple_Terminal"
  and (colorterm == "truecolor" or colorterm == "24bit")
opt.termguicolors = is_truecolor
if not is_truecolor then
  -- Apple Terminal.app does not parse Neovim 0.12's DCS XTGETTCAP startup
  -- queries (printing e.g. "+q4D73" over the top of the screen). `:mode` forces
  -- a full terminal clear + repaint (unlike `:redraw!`, which skips cells Neovim
  -- thinks are unchanged).
  local cleared = false
  local function force_repaint()
    if cleared then return end
    cleared = true
    vim.defer_fn(function()
      pcall(vim.cmd, "mode")
    end, 50)
  end
  vim.api.nvim_create_autocmd({ "TermResponse", "UIEnter" }, {
    once = true,
    callback = force_repaint,
  })
end
opt.tabstop = 4
opt.shiftwidth = 4
opt.expandtab = true
opt.smartindent = true
opt.hlsearch = true
opt.ignorecase = true
opt.smartcase = true
opt.colorcolumn = "80,110,120"
opt.showtabline = 2
opt.foldlevelstart = 99
opt.wildignore:append({
  "*.pyc",
  "*_build/*",
  "*/coverage/*",
  "*/serve[-_]static/*",
  "*/site[-_]media/*",
  "*/migrations/*",
  "*/node_modules/*",
  "*/*_env/*",
  "*/*venv/*",
})

pcall(vim.cmd.colorscheme, "desert")

-- Keep true black terminal background (built-in `desert` uses medium gray) and
-- subtle dark gray colorcolumns (matching old .vimrc `ctermbg=233`)
local function apply_black_bg()
  for _, hl in ipairs({ "Normal", "NormalNC", "EndOfBuffer", "SignColumn", "LineNr", "FoldColumn" }) do
    vim.api.nvim_set_hl(0, hl, { bg = "#000000", ctermbg = "NONE" })
  end
  vim.api.nvim_set_hl(0, "ColorColumn", { bg = "#121212", ctermbg = 233 })
end
apply_black_bg()
vim.api.nvim_create_autocmd("ColorScheme", { callback = apply_black_bg })

local map = vim.keymap.set

-- Escape quickly without reaching for the Touch Bar
map({ "i", "v" }, "<Leader><Leader>", "<Esc>")
map("i", "<Leader><Leader><Leader>", ",<Esc>")

-- Use ; as : in normal mode
map("n", ";", ":")

-- Use cc to change 'til
map("n", "cc", "ct")

-- Keep visual selection when indenting
map("v", ">", ">gv")
map("v", "<", "<gv")

-- Clear search highlights
map("n", "<Leader>/", "<cmd>nohlsearch<CR>", { silent = true })

-- Tab navigation
map("n", "<C-h>", "<cmd>tabprevious<CR>")
map("n", "<C-l>", "<cmd>tabnext<CR>")
map("i", "<C-h>", "<Esc><cmd>tabprevious<CR>")
map("i", "<C-l>", "<Esc><cmd>tabnext<CR>")
map("n", "<C-n>", ":tabnew ") -- manual path entry (works for ignored/hidden files)

-- Fuzzy file finder (fzf-lua)
local fzf = require("fzf-lua")
local fzf_actions = require("fzf-lua.actions")
fzf.setup({
  winopts = {
    height = 0.45,
    width = 0.85,
  },
})
map("n", "<Leader>o", fzf.files, { desc = "Fuzzy open file" })
map("n", "<Leader>n", function()
  fzf.files({
    actions = {
      ["default"] = fzf_actions.file_tabedit,
    },
  })
end, { desc = "Fuzzy open file in new tab" })
map("n", "<Leader>fg", fzf.live_grep, { desc = "Fuzzy live grep" })

-- Surround (cs, ds, ys)
require("nvim-surround").setup({})

-- Autocomplete menu with <Tab> selection (replaces supertab + jedi-vim)
require("blink.cmp").setup({
  keymap = { preset = "super-tab" },
  completion = {
    list = { selection = { preselect = true, auto_insert = true } },
  },
  sources = {
    default = { "lsp", "path", "buffer" },
  },
})

-- Native Neovim 0.11+ LSP (basedpyright for types/nav, ruff for lint/imports/format)
vim.lsp.config("*", {
  capabilities = require("blink.cmp").get_lsp_capabilities(),
})
vim.lsp.config("basedpyright", {
  settings = {
    basedpyright = {
      disableOrganizeImports = true,
      analysis = {
        typeCheckingMode = "basic",
      },
    },
  },
})
vim.lsp.enable({ "basedpyright", "ruff" })

vim.api.nvim_create_autocmd("LspAttach", {
  callback = function(ev)
    local opts = { buffer = ev.buf }
    map("n", "gd", vim.lsp.buf.definition, opts)
    map("n", "<Leader>fm", function()
      vim.lsp.buf.format({ async = true })
    end, opts)
  end,
})

-- Toggle spelling
map("n", "<Leader>p", "<cmd>setlocal spell!<CR>")

-- Toggle keeping cursor centered vertically
map("n", "<Leader>zz", function()
  vim.o.scrolloff = (vim.o.scrolloff == 0) and 999 or 0
end)

-- Strip trailing whitespace while preserving cursor position
map("n", "<Leader>t", function()
  local view = vim.fn.winsaveview()
  vim.cmd([[keeppatterns %s/\s\+$//e]])
  vim.fn.winrestview(view)
end)

-- Sort a paragraph (e.g. imports) or a comma-separated line
map("n", "<Leader>s", "vip:sort i<CR>")
map("n", "<Leader>S", function()
  local line = vim.api.nvim_get_current_line()
  local parts = vim.split(line, ",%s*")
  table.sort(parts)
  vim.api.nvim_set_current_line(table.concat(parts, ", "))
end)

-- Break up a long comma-separated line
map("n", "<Leader>c", "^mc:s/, /,\\\\r/g<CR>:nohlsearch<CR>V'c=k%i,<CR><Esc>")

-- Folding helpers
map("n", "f", "za")
map("n", "F", function()
  if (vim.b.folded or 1) == 0 then
    vim.cmd("normal! zM")
    vim.b.folded = 1
  else
    vim.cmd("normal! zR")
    vim.b.folded = 0
  end
end)

-- Debug snippets
map("n", "<Leader>b", "Oimport pdb; pdb.set_trace() # BREAKPOINT<Esc>==")
map("n", "<Leader>d", "O<pre> {% filter force_escape %} {% debug %} {% endfilter %}</pre>{# FIXME: DEBUG #}<Esc>")

-- Interleave two contiguous visual blocks
map("v", "<Leader>it", function()
  vim.cmd([[execute "normal! \<Esc>"]])
  local s = vim.fn.line("'<")
  local e = vim.fn.line("'>")
  if s > e then s, e = e, s end
  local size = math.floor((e - s + 1) / 2)
  for i = 0, size - 2 do
    vim.cmd(string.format("%dm%d", s + size + i, s + 2 * i))
  end
end)

-- Command-line abbreviations for cwd
vim.cmd([[
  cnoreabbrev cwd lcd %:p:h
  cnoreabbrev cd. lcd %:p:h
]])

-- Utility user commands
vim.api.nvim_create_user_command("DiffSaved", function()
  local ft = vim.bo.filetype
  vim.cmd("diffthis | vnew | r # | normal! 1Gdd")
  vim.cmd("diffthis")
  vim.bo.buftype = "nofile"
  vim.bo.bufhidden = "wipe"
  vim.bo.buflisted = false
  vim.bo.swapfile = false
  vim.bo.readonly = true
  vim.bo.filetype = ft
end, {})

vim.api.nvim_create_user_command("SS", function(opts)
  vim.fn.setreg("/", "\\V" .. vim.fn.escape(opts.args, "/\\"))
  pcall(vim.cmd, "normal! n")
end, { nargs = 1 })

vim.api.nvim_create_user_command("Fixquote", function()
  vim.cmd([[
    %s/“/\&ldquo;/ge
    %s/”/\&rdquo;/ge
    %s/’/\&rsquo;/ge
  ]])
end, {})

local function go_wide()
  vim.cmd([[%s/,/\t/ge]])
  vim.opt_local.tabstop = 40
  vim.opt_local.wrap = false
  vim.opt_local.sidescroll = 5
end
vim.api.nvim_create_user_command("GoWide", go_wide, {})

local function run_shell_cmd(cmdline, ft)
  local expanded = cmdline
  for part in cmdline:gmatch("%S+") do
    local first = part:sub(1, 1)
    if first == "%" or first == "#" or first == "<" then
      expanded = expanded:gsub(vim.pesc(part), vim.fn.fnameescape(vim.fn.expand(part)), 1)
    end
  end
  vim.cmd("botright new")
  vim.bo.buftype = "nofile"
  vim.bo.bufhidden = "wipe"
  vim.bo.buflisted = false
  vim.bo.swapfile = false
  vim.wo.wrap = false
  vim.api.nvim_buf_set_lines(0, 0, -1, false, {
    "You entered:    " .. cmdline,
    "Expanded Form:  " .. expanded,
    string.rep("=", #("Expanded Form:  " .. expanded)),
  })
  vim.cmd("silent $read !" .. expanded)
  vim.bo.modifiable = false
  vim.bo.filetype = ft or "txt"
  vim.cmd("1")
end

vim.api.nvim_create_user_command("Shell", function(opts)
  run_shell_cmd(opts.args, "txt")
end, { nargs = "+", complete = "shellcmd" })

vim.api.nvim_create_user_command("Git", function(opts)
  run_shell_cmd("git " .. opts.args, "txt")
end, { nargs = "*", complete = "file" })

vim.api.nvim_create_user_command("Gdif", function(opts)
  run_shell_cmd("git diff " .. opts.args, "diff")
end, { nargs = "*", complete = "file" })

-- Filetype overrides, Treesitter syntax/folding/indent, and per-language indentation
local group = vim.api.nvim_create_augroup("UserDotfiles", { clear = true })
vim.api.nvim_create_autocmd("FileType", {
  group = group,
  callback = function(args)
    local lang = vim.treesitter.language.get_lang(args.match)
    if lang and pcall(vim.treesitter.start, args.buf, lang) then
      vim.wo[0][0].foldmethod = "expr"
      vim.wo[0][0].foldexpr = "v:lua.vim.treesitter.foldexpr()"
      pcall(function()
        vim.bo[args.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
      end)
    end
  end,
})
vim.api.nvim_create_autocmd({ "BufRead", "BufNewFile" }, {
  group = group,
  pattern = { "*.html", "*.js" },
  callback = function()
    vim.opt_local.tabstop = 2
    vim.opt_local.shiftwidth = 2
  end,
})
vim.api.nvim_create_autocmd({ "BufRead", "BufNewFile" }, {
  group = group,
  pattern = "*.wsgi",
  callback = function() vim.bo.filetype = "python" end,
})
vim.api.nvim_create_autocmd({ "BufRead", "BufNewFile" }, {
  group = group,
  pattern = "psql.edit.*",
  callback = function() vim.bo.filetype = "sql" end,
})
vim.api.nvim_create_autocmd({ "BufRead", "BufNewFile" }, {
  group = group,
  pattern = "*.jst",
  callback = function() vim.bo.filetype = "javascript" end,
})

-- TENSHILUA · opciones base
local o = vim.opt

-- nvim-tree reemplaza a netrw
vim.g.loaded_netrw = 1
vim.g.loaded_netrwPlugin = 1

-- Interfaz
o.number = true
o.relativenumber = false
o.cursorline = true
o.signcolumn = "yes"
o.termguicolors = true
o.showmode = false
o.laststatus = 3
o.pumheight = 10
o.scrolloff = 8
o.sidescrolloff = 8
o.wrap = false
o.splitright = true
o.splitbelow = true
o.splitkeep = "screen"
o.confirm = true
o.list = true
o.listchars = { tab = "» ", trail = "·", nbsp = "␣" }
o.fillchars = { eob = " " }
o.shortmess:append("sI")
o.winborder = "rounded" -- Neovim 0.11+ (init.lua ya comprueba la versión)

-- Indentación
o.expandtab = true
o.shiftwidth = 2
o.tabstop = 2
o.softtabstop = 2
o.smartindent = true
o.breakindent = true

-- Búsqueda
o.ignorecase = true
o.smartcase = true
o.incsearch = true
o.hlsearch = true
o.inccommand = "split"
o.grepprg = "rg --vimgrep --smart-case"

-- Sistema / rendimiento
o.mouse = "a"
o.undofile = true
o.swapfile = false
o.updatetime = 250
o.timeoutlen = 400
o.completeopt = { "menu", "menuone", "noselect" }
vim.schedule(function()
  o.clipboard = "unnamedplus" -- portapapeles del sistema (sin frenar el arranque)
end)

-- Sesiones (persistence.nvim)
o.sessionoptions = { "buffers", "curdir", "tabpages", "winsize", "help", "globals", "skiprtp", "folds" }

-- Folds con Treesitter (abiertos por defecto)
o.foldmethod = "expr"
o.foldexpr = "v:lua.vim.treesitter.foldexpr()"
o.foldlevel = 99
o.foldlevelstart = 99

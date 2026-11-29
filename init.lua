-- ╭──────────────────────────────────────────────╮
-- │  THENSHILUA · Neovim IDE (lazy.nvim)         │
-- │  Requiere Neovim 0.10+ (recomendado 0.11+)   │
-- ╰──────────────────────────────────────────────╯
vim.loader.enable()

-- El leader debe definirse ANTES de cargar atajos o plugins
vim.g.mapleader = " "
vim.g.maplocalleader = "\\"

-- Bootstrap de lazy.nvim
local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not (vim.uv or vim.loop).fs_stat(lazypath) then
  local out = vim.fn.system({
    "git",
    "clone",
    "--filter=blob:none",
    "--branch=stable",
    "https://github.com/folke/lazy.nvim.git",
    lazypath,
  })
  if vim.v.shell_error ~= 0 then
    vim.api.nvim_echo({
      { "No se pudo clonar lazy.nvim:\n", "ErrorMsg" },
      { out,                              "WarningMsg" },
      { "\nPulsa una tecla para salir." },
    }, true, {})
    vim.fn.getchar()
    os.exit(1)
  end
end
vim.opt.rtp:prepend(lazypath)

-- Núcleo y definición central de lenguajes
require("core.options")
require("core.keymaps")
require("core.autocmds")
require("stack.languages")

require("lazy").setup({
  spec = { { import = "plugins" } },
  install = { colorscheme = { "tokyonight", "habamax" } },
  checker = { enabled = true, notify = false },
  change_detection = { notify = false },
  ui = { border = "rounded" },
  performance = {
    rtp = { disabled_plugins = { "gzip", "tarPlugin", "tohtml", "tutor", "zipPlugin" } },
  },
})

-- THENSHILUA · autocomandos
local function group(name)
  return vim.api.nvim_create_augroup("thenshilua_" .. name, { clear = true })
end
local au = vim.api.nvim_create_autocmd

-- Resaltar texto copiado
au("TextYankPost", {
  group = group("yank"),
  callback = function()
    (vim.hl or vim.highlight).on_yank({ timeout = 150 })
  end,
})

-- Cerrar ventanas auxiliares con q
au("FileType", {
  group = group("close_with_q"),
  pattern = {
    "help",
    "qf",
    "man",
    "notify",
    "checkhealth",
    "lspinfo",
    "startuptime",
    "dap-float",
    "query",
    "neotest-output",
    "neotest-summary",
  },
  callback = function(ev)
    vim.bo[ev.buf].buflisted = false
    vim.keymap.set("n", "q", "<cmd>close<CR>", { buffer = ev.buf, silent = true, desc = "Cerrar ventana" })
  end,
})

-- Restaurar la posición del cursor
au("BufReadPost", {
  group = group("last_pos"),
  callback = function(ev)
    local ft = vim.bo[ev.buf].filetype
    if ft == "gitcommit" or ft == "gitrebase" then
      return
    end
    local mark = vim.api.nvim_buf_get_mark(ev.buf, '"')
    if mark[1] > 0 and mark[1] <= vim.api.nvim_buf_line_count(ev.buf) then
      pcall(vim.api.nvim_win_set_cursor, 0, mark)
    end
  end,
})

-- Indentación por lenguaje
au("FileType", {
  group = group("indent"),
  pattern = { "python", "java", "rust" },
  callback = function()
    vim.bo.shiftwidth, vim.bo.tabstop, vim.bo.softtabstop = 4, 4, 4
  end,
})
au("FileType", {
  group = group("indent_go"),
  pattern = { "go", "gomod", "gowork" },
  callback = function()
    vim.bo.expandtab = false
    vim.bo.shiftwidth, vim.bo.tabstop = 4, 4
  end,
})

-- Detectar cambios externos, igualar splits al redimensionar, crear directorios al guardar
au({ "FocusGained", "TermClose", "TermLeave" }, { group = group("checktime"), command = "checktime" })
au("VimResized", { group = group("resize"), command = "tabdo wincmd =" })
au("BufWritePre", {
  group = group("mkdir"),
  callback = function(ev)
    if ev.match:match("^%w%w+:[\\/][\\/]") then
      return
    end
    vim.fn.mkdir(vim.fn.fnamemodify((vim.uv or vim.loop).fs_realpath(ev.match) or ev.match, ":p:h"), "p")
  end,
})

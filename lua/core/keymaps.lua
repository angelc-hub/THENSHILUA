-- THENSHILUA · atajos generales (leader = <Space>)
local map = vim.keymap.set
local function o(desc)
  return { silent = true, desc = desc }
end

-- Limpiar búsqueda
map("n", "<Esc>", "<cmd>nohlsearch<CR>", o("Limpiar resaltado de búsqueda"))

-- Guardar / cerrar
map({ "n", "i", "v" }, "<C-s>", "<cmd>w<CR><Esc>", o("Guardar"))
map("n", "<leader>w", "<cmd>w<CR>", o("Guardar archivo"))
map("n", "<leader>q", "<cmd>q<CR>", o("Cerrar ventana"))
map("n", "<leader>Q", "<cmd>qa<CR>", o("Salir de todo"))

-- Navegación entre ventanas
map("n", "<C-h>", "<C-w>h", o("Ventana izquierda"))
map("n", "<C-j>", "<C-w>j", o("Ventana inferior"))
map("n", "<C-k>", "<C-w>k", o("Ventana superior"))
map("n", "<C-l>", "<C-w>l", o("Ventana derecha"))
map("n", "<C-Up>", "<cmd>resize +2<CR>", o("Más alto"))
map("n", "<C-Down>", "<cmd>resize -2<CR>", o("Más bajo"))
map("n", "<C-Left>", "<cmd>vertical resize -2<CR>", o("Más estrecho"))
map("n", "<C-Right>", "<cmd>vertical resize +2<CR>", o("Más ancho"))
map("n", "<leader>|", "<C-w>v", o("Split vertical"))
map("n", "<leader>-", "<C-w>s", o("Split horizontal"))

-- Buffers
map("n", "<S-h>", "<cmd>bprevious<CR>", o("Buffer anterior"))
map("n", "<S-l>", "<cmd>bnext<CR>", o("Buffer siguiente"))
map("n", "<leader>bp", "<cmd>bprevious<CR>", o("Buffer anterior"))
map("n", "<leader>bn", "<cmd>bnext<CR>", o("Buffer siguiente"))
map("n", "<leader>bd", "<cmd>bdelete<CR>", o("Cerrar buffer"))
map("n", "<leader>bD", "<cmd>bdelete!<CR>", o("Cerrar buffer (forzar)"))
map("n", "<leader>bo", function()
  local cur = vim.api.nvim_get_current_buf()
  for _, b in ipairs(vim.api.nvim_list_bufs()) do
    if b ~= cur and vim.bo[b].buflisted and not vim.bo[b].modified then
      pcall(vim.api.nvim_buf_delete, b, {})
    end
  end
end, o("Cerrar los demás buffers"))

-- Mover bloques en modo visual
map("v", "J", ":m '>+1<CR>gv=gv", o("Mover bloque abajo"))
map("v", "K", ":m '<-2<CR>gv=gv", o("Mover bloque arriba"))

-- Indentar sin perder la selección
map("v", "<", "<gv", o("Desindentar"))
map("v", ">", ">gv", o("Indentar"))

-- Comodidades
map("n", "n", "nzzzv", o("Siguiente resultado centrado"))
map("n", "N", "Nzzzv", o("Resultado anterior centrado"))
map("n", "<C-d>", "<C-d>zz", o("Media página abajo"))
map("n", "<C-u>", "<C-u>zz", o("Media página arriba"))
map("x", "p", [["_dP]], o("Pegar sin perder el registro"))
map("n", "<leader>/", "gcc", { remap = true, desc = "Comentar línea" })
map("x", "<leader>/", "gc", { remap = true, desc = "Comentar selección" })

-- Terminal
map("t", "<Esc><Esc>", [[<C-\><C-n>]], o("Salir de modo terminal"))

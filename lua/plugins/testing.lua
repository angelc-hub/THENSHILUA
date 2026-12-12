-- Pruebas con neotest. Los adaptadores salen de lua/stack/languages.lua (Python, JS/TS, Rust, Go).
-- Rust usa el adaptador oficial de rustaceanvim (raw = true: el módulo ya es el adaptador).
-- Java: usa nvim-jdtls (<leader>jt / <leader>jn).
local languages = require("stack.languages")
local adapters = languages.neotest_adapters()

local deps = {
  "nvim-neotest/nvim-nio",
  "nvim-lua/plenary.nvim",
  "nvim-treesitter/nvim-treesitter",
}
for _, a in ipairs(adapters) do
  deps[#deps + 1] = a.repo
end

return {
  "nvim-neotest/neotest",
  dependencies = deps,
  keys = {
    {
      "<leader>Tr",
      function()
        require("neotest").run.run()
      end,
      desc = "Ejecutar test cercano",
    },
    {
      "<leader>Tf",
      function()
        require("neotest").run.run(vim.fn.expand("%"))
      end,
      desc = "Ejecutar archivo de tests",
    },
    {
      "<leader>Td",
      function()
        require("neotest").run.run({ strategy = "dap" })
      end,
      desc = "Depurar test cercano",
    },
    {
      "<leader>Tl",
      function()
        require("neotest").run.run_last()
      end,
      desc = "Repetir último test",
    },
    {
      "<leader>Ts",
      function()
        require("neotest").summary.toggle()
      end,
      desc = "Resumen de tests",
    },
    {
      "<leader>To",
      function()
        require("neotest").output.open({ enter = true, auto_close = true })
      end,
      desc = "Salida del test",
    },
    {
      "<leader>TO",
      function()
        require("neotest").output_panel.toggle()
      end,
      desc = "Panel de salida",
    },
    {
      "<leader>TS",
      function()
        require("neotest").run.stop()
      end,
      desc = "Detener test",
    },
  },
  config = function()
    local list = {}
    for _, a in ipairs(adapters) do
      local ok, mod = pcall(require, a.module)
      if ok then
        if a.raw then
          list[#list + 1] = mod -- el módulo ya es un adaptador (p. ej. rustaceanvim.neotest)
        else
          local built, adapter = pcall(mod, a.opts or {})
          if built then
            list[#list + 1] = adapter
          end
        end
      end
    end
    require("neotest").setup({
      adapters = list,
      status = { virtual_text = true },
      output = { open_on_run = false },
    })
  end,
}

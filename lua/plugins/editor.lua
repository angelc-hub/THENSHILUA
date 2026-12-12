-- Edición: explorador, pares, comentarios, autotag, saltos, trouble v3 y sesiones.
return {
  -- ── Explorador de archivos ───────────────────────────────────────────
  {
    "nvim-tree/nvim-tree.lua",
    lazy = false, -- necesario para reemplazar netrw al abrir directorios
    dependencies = { "nvim-tree/nvim-web-devicons" }, -- iconos Nerd Font v3
    keys = {
      { "<leader>e", "<cmd>NvimTreeToggle<CR>", desc = "Explorador de archivos" },
      { "<leader>E", "<cmd>NvimTreeFindFile<CR>", desc = "Revelar archivo actual" },
    },
    opts = {
      hijack_cursor = true,
      sync_root_with_cwd = true,
      respect_buf_cwd = true,
      update_focused_file = { enable = true, update_root = false },
      view = { width = 34, side = "left" },
      renderer = {
        group_empty = true,
        highlight_git = true,
        indent_markers = { enable = true },
        icons = { show = { file = true, folder = true, folder_arrow = true, git = true } },
      },
      filters = { dotfiles = false, custom = { "^\\.git$" } },
      git = { enable = true, ignore = false },
      diagnostics = { enable = true, show_on_dirs = true },
      actions = { open_file = { quit_on_open = false } },
    },
  },

  -- ── Cierre automático de pares (sin duplicados con blink: ver coding.lua) ──
  {
    "windwp/nvim-autopairs",
    event = "InsertEnter",
    opts = {
      check_ts = true,
      ts_config = { lua = { "string" }, javascript = { "template_string" } },
    },
  },

  -- ── Comentarios ──────────────────────────────────────────────────────
  -- gcc / gc{motion} / gc (visual) son NATIVOS desde Neovim 0.10: ya no hace falta Comment.nvim.
  -- Este plugin solo hace que el commentstring dependa de la zona del archivo según Treesitter
  -- (p. ej. {/* … */} en JSX/TSX o <!-- … --> en el HTML de Astro).
  {
    "JoosepAlviste/nvim-ts-context-commentstring",
    event = "VeryLazy",
    opts = { enable_autocmd = false },
    config = function(_, opts)
      require("ts_context_commentstring").setup(opts)
      local get_option = vim.filetype.get_option
      vim.filetype.get_option = function(filetype, option)
        if option == "commentstring" then
          local ok, cs = pcall(function()
            return require("ts_context_commentstring.internal").calculate_commentstring()
          end)
          if ok and cs then
            return cs
          end
        end
        return get_option(filetype, option)
      end
    end,
  },

  -- ── Cierre/renombrado de etiquetas HTML / JSX / Astro ────────────────
  {
    "windwp/nvim-ts-autotag",
    event = { "BufReadPost", "BufNewFile" },
    opts = { opts = { enable_close = true, enable_rename = true, enable_close_on_slash = false } },
  },

  -- ── Saltos rápidos ───────────────────────────────────────────────────
  {
    "folke/flash.nvim",
    event = "VeryLazy",
    opts = {},
    keys = {
      {
        "s",
        mode = { "n", "x", "o" },
        function()
          require("flash").jump()
        end,
        desc = "Flash: saltar",
      },
      {
        "S",
        mode = { "n", "x", "o" },
        function()
          require("flash").treesitter()
        end,
        desc = "Flash: Treesitter",
      },
      {
        "r",
        mode = "o",
        function()
          require("flash").remote()
        end,
        desc = "Flash: remoto",
      },
      {
        "R",
        mode = { "o", "x" },
        function()
          require("flash").treesitter_search()
        end,
        desc = "Flash: búsqueda Treesitter",
      },
      {
        "<C-s>",
        mode = "c",
        function()
          require("flash").toggle()
        end,
        desc = "Flash: alternar en búsqueda",
      },
    },
  },

  -- ── Trouble v3 ───────────────────────────────────────────────────────
  {
    "folke/trouble.nvim",
    cmd = "Trouble",
    dependencies = { "nvim-tree/nvim-web-devicons" },
    opts = {},
    keys = {
      { "<leader>xx", "<cmd>Trouble diagnostics toggle<CR>", desc = "Diagnósticos del proyecto" },
      { "<leader>xX", "<cmd>Trouble diagnostics toggle filter.buf=0<CR>", desc = "Diagnósticos del buffer" },
      { "<leader>xs", "<cmd>Trouble symbols toggle focus=false<CR>", desc = "Símbolos" },
      {
        "<leader>xl",
        "<cmd>Trouble lsp toggle focus=false win.position=right<CR>",
        desc = "Definiciones / referencias LSP",
      },
      { "<leader>xL", "<cmd>Trouble loclist toggle<CR>", desc = "Lista de ubicaciones" },
      { "<leader>xQ", "<cmd>Trouble qflist toggle<CR>", desc = "Lista quickfix" },
    },
  },

  -- ── Sesiones ─────────────────────────────────────────────────────────
  {
    "folke/persistence.nvim",
    event = "BufReadPre",
    opts = {},
    keys = {
      {
        "<leader>Sr",
        function()
          require("persistence").load()
        end,
        desc = "Restaurar sesión del directorio",
      },
      {
        "<leader>Ss",
        function()
          require("persistence").select()
        end,
        desc = "Seleccionar sesión",
      },
      {
        "<leader>Sl",
        function()
          require("persistence").load({ last = true })
        end,
        desc = "Restaurar última sesión",
      },
      {
        "<leader>Sd",
        function()
          require("persistence").stop()
        end,
        desc = "No guardar sesión al salir",
      },
    },
  },
}

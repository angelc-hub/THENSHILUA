-- Interfaz: colorscheme, alpha (inicio), bufferline, lualine, indent guides (ibl v3) y which-key v3.
return {
  -- ── Esquema de color ─────────────────────────────────────────────────
  {
    "folke/tokyonight.nvim",
    lazy = false,
    priority = 1000,
    opts = {
      style = "night",
      styles = { comments = { italic = true }, keywords = { italic = true } },
    },
    config = function(_, opts)
      require("tokyonight").setup(opts)
      vim.cmd.colorscheme("tokyonight")
    end,
  },

  -- ── Pantalla de inicio ───────────────────────────────────────────────
  {
    "goolord/alpha-nvim",
    event = "VimEnter",
    dependencies = { "nvim-tree/nvim-web-devicons" },
    config = function()
      local alpha = require("alpha")
      local dashboard = require("alpha.themes.dashboard")

      -- Letras en estilo "ANSI Shadow" (cada fila de una letra tiene el mismo ancho)
      local glyphs = {
        T = {
          "████████╗",
          "╚══██╔══╝",
          "   ██║   ",
          "   ██║   ",
          "   ██║   ",
          "   ╚═╝   ",
        },

        E = {
          "███████╗",
          "██╔════╝",
          "█████╗  ",
          "██╔══╝  ",
          "███████╗",
          "╚══════╝",
        },
        N = {
          "███╗   ██╗",
          "████╗  ██║",
          "██╔██╗ ██║",
          "██║╚██╗██║",
          "██║ ╚████║",
          "╚═╝  ╚═══╝",
        },
        S = {
          "███████╗",
          "██╔════╝",
          "███████╗",
          "╚════██║",
          "███████║",
          "╚══════╝",
        },
        H = {
          "██╗  ██╗",
          "██║  ██║",
          "███████║",
          "██╔══██║",
          "██║  ██║",
          "╚═╝  ╚═╝",
        },
        I = {
          "██╗",
          "██║",
          "██║",
          "██║",
          "██║",
          "╚═╝",
        },
        L = {
          "██╗     ",
          "██║     ",
          "██║     ",
          "██║     ",
          "███████╗",
          "╚══════╝",
        },
        U = {
          "██╗   ██╗",
          "██║   ██║",
          "██║   ██║",
          "██║   ██║",
          "╚██████╔╝",
          " ╚═════╝ ",
        },
        A = {
          " █████╗ ",
          "██╔══██╗",
          "███████║",
          "██╔══██║",
          "██║  ██║",
          "╚═╝  ╚═╝",
        },
      }
      local word = { "T", "E", "N", "S", "H", "I", "L", "U", "A" }
      local header = {}
      for row = 1, 6 do
        local parts = {}
        for _, ch in ipairs(word) do
          parts[#parts + 1] = glyphs[ch][row]
        end
        header[row] = table.concat(parts)
      end
      header[#header + 1] = ""
      header[#header + 1] = "·  m o d u l a r   ·   r á p i d o   ·   l i m p i o  ·"
      dashboard.section.header.val = header
      dashboard.section.header.opts.hl = "Type"

      dashboard.section.buttons.val = {
        dashboard.button("f", "▸  Buscar archivos", "<cmd>Telescope find_files<CR>"),
        dashboard.button("p", "▸  Proyectos recientes", "<cmd>Telescope projects<CR>"),
        dashboard.button(
          "s",
          "▸  Restaurar última sesión",
          "<cmd>lua require('persistence').load({ last = true })<CR>"
        ),
        dashboard.button("g", "▸  Buscar texto en el proyecto", "<cmd>Telescope live_grep<CR>"),
        dashboard.button(
          "c",
          "▸  Configuración",
          "<cmd>lua require('telescope.builtin').find_files({ cwd = vim.fn.stdpath('config') })<CR>"
        ),
        dashboard.button("q", "▸  Salir", "<cmd>qa<CR>"),
      }

      dashboard.section.footer.val = "TENSHILUA"
      dashboard.section.footer.opts.hl = "Comment"
      vim.api.nvim_create_autocmd("User", {
        pattern = "LazyVimStarted",
        once = true,
        callback = function()
          local s = require("lazy").stats()
          local ms = math.floor(s.startuptime * 100 + 0.5) / 100
          dashboard.section.footer.val = "⚡ " .. s.loaded .. "/" .. s.count .. " plugins · " .. ms .. " ms"
          pcall(vim.cmd, "AlphaRedraw")
        end,
      })

      alpha.setup(dashboard.opts)
    end,
  },

  -- ── Pestañas de buffers ──────────────────────────────────────────────
  {
    "akinsho/bufferline.nvim",
    version = "*",
    event = "VeryLazy",
    dependencies = { "nvim-tree/nvim-web-devicons" },
    keys = {
      { "<leader>bP", "<cmd>BufferLineTogglePin<CR>", desc = "Fijar/desfijar buffer" },
      { "<leader>bb", "<cmd>BufferLinePick<CR>", desc = "Elegir buffer" },
    },
    opts = {
      options = {
        mode = "buffers",
        diagnostics = "nvim_lsp",
        separator_style = "thin",
        show_buffer_close_icons = false,
        show_close_icon = false,
        always_show_bufferline = false,
        offsets = {
          { filetype = "NvimTree", text = "TENSHILUA", highlight = "Directory", text_align = "center" },
        },
      },
    },
  },

  -- ── Barra de estado ──────────────────────────────────────────────────
  {
    "nvim-lualine/lualine.nvim",
    event = "VeryLazy",
    dependencies = { "nvim-tree/nvim-web-devicons" },
    opts = function()
      local function lsp_names()
        local names = {}
        for _, c in ipairs(vim.lsp.get_clients({ bufnr = 0 })) do
          if c.name ~= "copilot" then
            names[#names + 1] = c.name
          end
        end
        return #names > 0 and ("LSP: " .. table.concat(names, ",")) or ""
      end

      local function dap_status()
        local dap = package.loaded["dap"] -- no fuerza la carga de nvim-dap
        if not dap then
          return ""
        end
        local s = dap.status()
        return s ~= "" and ("DAP: " .. s) or ""
      end

      local function ai_status()
        local cop = "Cop:-"
        if vim.g.tenshilua_copilot_off then
          cop = "Cop:off"
        elseif package.loaded["copilot"] then
          cop = "Cop:on"
        end
        return "AI:" .. (vim.g.tenshilua_ai_provider or "-") .. " " .. cop
      end

      return {
        options = {
          theme = "auto",
          globalstatus = true,
          component_separators = { left = "|", right = "|" },
          section_separators = { left = "", right = "" },
          disabled_filetypes = { statusline = { "alpha" } },
        },
        sections = {
          lualine_a = { "mode" },
          lualine_b = {
            "branch",
            {
              "diff",
              source = function()
                local g = vim.b.gitsigns_status_dict
                if g then
                  return { added = g.added, modified = g.changed, removed = g.removed }
                end
              end,
            },
          },
          lualine_c = { { "filename", path = 1 }, "diagnostics" },
          lualine_x = { dap_status, ai_status, lsp_names, "filetype" },
          lualine_y = { "progress" },
          lualine_z = {
            "location",
            function()
              return "TENSHILUA"
            end,
          },
        },
        extensions = { "nvim-tree", "lazy", "mason", "toggleterm", "quickfix", "trouble" },
      }
    end,
  },

  -- ── Guías de indentación (ibl v3) ────────────────────────────────────
  {
    "lukas-reineke/indent-blankline.nvim",
    main = "ibl",
    event = { "BufReadPost", "BufNewFile" },
    opts = {
      indent = { char = "│", tab_char = "│" },
      scope = { enabled = true, show_start = false, show_end = false },
      exclude = {
        filetypes = {
          "alpha",
          "help",
          "lazy",
          "mason",
          "NvimTree",
          "toggleterm",
          "trouble",
          "Avante",
          "AvanteInput",
          "dapui_scopes",
          "dapui_breakpoints",
          "dapui_stacks",
          "dapui_watches",
          "dapui_console",
          "dap-repl",
          "neotest-summary",
        },
      },
    },
  },

  -- ── which-key v3 ─────────────────────────────────────────────────────
  {
    "folke/which-key.nvim",
    event = "VeryLazy",
    keys = {
      {
        "<leader>?",
        function()
          require("which-key").show({ global = false })
        end,
        desc = "Atajos del buffer",
      },
    },
    opts = { preset = "modern", delay = 300, win = { border = "rounded" } },
    config = function(_, opts)
      local wk = require("which-key")
      wk.setup(opts)
      wk.add({
        { "<leader>a", group = "IA (Copilot / Avante)", mode = { "n", "v" } },
        { "<leader>b", group = "Buffers" },
        { "<leader>d", group = "Debug (DAP)", mode = { "n", "v" } },
        { "<leader>f", group = "Buscar (Telescope)" },
        { "<leader>g", group = "Git" },
        { "<leader>j", group = "Java (jdtls)", mode = { "n", "v" } },
        { "<leader>l", group = "Código / LSP", mode = { "n", "v" } },
        { "<leader>r", group = "Rename / Run (Rust)" },
        { "<leader>t", group = "Terminal" },
        { "<leader>u", group = "Toggles / UI" },
        { "<leader>x", group = "Diagnósticos / listas (Trouble)" },
        { "<leader>S", group = "Sesiones" },
        { "<leader>T", group = "Pruebas (neotest)" },
        { "<leader>e", desc = "Explorador de archivos" },
        { "g", group = "Ir a / LSP" },
        { "[", group = "Anterior" },
        { "]", group = "Siguiente" },
      })
    end,
  },
}

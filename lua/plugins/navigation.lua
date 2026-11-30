-- Navegación: Telescope, project.nvim, toggleterm (+ lazygit) y gitsigns.
return {
  -- ── Telescope ────────────────────────────────────────────────────────
  -- Si tu versión de Neovim da problemas con master, fija: branch = "0.1.x"
  {
    "nvim-telescope/telescope.nvim",
    cmd = "Telescope",
    dependencies = {
      "nvim-lua/plenary.nvim",
      "nvim-tree/nvim-web-devicons",
      "ahmedkhalf/project.nvim", -- extensión "projects"
      {
        "nvim-telescope/telescope-fzf-native.nvim",
        build = "make",
        cond = function()
          return vim.fn.executable("make") == 1
        end,
      },
    },
    keys = {
      { "<leader>ff", "<cmd>Telescope find_files<CR>",                    desc = "Archivos" },
      { "<leader>fg", "<cmd>Telescope live_grep<CR>",                     desc = "Buscar texto (live grep)" },
      { "<leader>fw", "<cmd>Telescope grep_string<CR>",                   desc = "Palabra bajo el cursor" },
      { "<leader>fb", "<cmd>Telescope buffers<CR>",                       desc = "Buffers" },
      { "<leader>fr", "<cmd>Telescope oldfiles<CR>",                      desc = "Archivos recientes" },
      { "<leader>fp", "<cmd>Telescope projects<CR>",                      desc = "Proyectos" },
      { "<leader>fh", "<cmd>Telescope help_tags<CR>",                     desc = "Ayuda" },
      { "<leader>fk", "<cmd>Telescope keymaps<CR>",                       desc = "Atajos" },
      { "<leader>fd", "<cmd>Telescope diagnostics<CR>",                   desc = "Diagnósticos" },
      { "<leader>fs", "<cmd>Telescope lsp_document_symbols<CR>",          desc = "Símbolos del documento" },
      { "<leader>fS", "<cmd>Telescope lsp_dynamic_workspace_symbols<CR>", desc = "Símbolos del workspace" },
      {
        "<leader>fc",
        function()
          require("telescope.builtin").find_files({ cwd = vim.fn.stdpath("config") })
        end,
        desc = "Configuración de THENSHILUA",
      },
    },
    config = function()
      local telescope = require("telescope")
      local actions = require("telescope.actions")
      telescope.setup({
        defaults = {
          prompt_prefix = "> ",
          selection_caret = "▸ ",
          path_display = { "truncate" },
          sorting_strategy = "ascending",
          layout_config = { prompt_position = "top", horizontal = { preview_width = 0.55 } },
          file_ignore_patterns = { "node_modules/", "%.git/", "target/", "dist/", "__pycache__/", "%.class$" },
          mappings = {
            i = {
              ["<C-j>"] = actions.move_selection_next,
              ["<C-k>"] = actions.move_selection_previous,
              ["<C-q>"] = actions.send_to_qflist + actions.open_qflist,
            },
          },
        },
        pickers = { find_files = { hidden = true } },
      })
      pcall(telescope.load_extension, "fzf")
      pcall(telescope.load_extension, "projects")
    end,
  },

  -- ── Proyectos ────────────────────────────────────────────────────────
  {
    "ahmedkhalf/project.nvim",
    event = "VeryLazy",
    main = "project_nvim",
    opts = {
      detection_methods = { "pattern" }, -- evita APIs LSP obsoletas
      patterns = { ".git", "Cargo.toml", "package.json", "pom.xml", "build.gradle", "go.mod", "pyproject.toml", "astro.config.mjs" },
      show_hidden = true,
      silent_chdir = true,
    },
  },

  -- ── Terminal + lazygit ───────────────────────────────────────────────
  {
    "akinsho/toggleterm.nvim",
    version = "*",
    cmd = { "ToggleTerm", "TermExec" },
    keys = {
      { [[<C-\>]],    "<cmd>ToggleTerm direction=float<CR>",              mode = { "n", "t" },         desc = "Terminal flotante" },
      { "<leader>tf", "<cmd>ToggleTerm direction=float<CR>",              desc = "Terminal flotante" },
      { "<leader>th", "<cmd>ToggleTerm size=15 direction=horizontal<CR>", desc = "Terminal horizontal" },
      { "<leader>tv", "<cmd>ToggleTerm size=70 direction=vertical<CR>",   desc = "Terminal vertical" },
      {
        "<leader>gg",
        function()
          if vim.fn.executable("lazygit") == 0 then
            return vim.notify("lazygit no está instalado", vim.log.levels.WARN, { title = "THENSHILUA" })
          end
          _G.__thenshilua_lazygit = _G.__thenshilua_lazygit
              or require("toggleterm.terminal").Terminal:new({
                cmd = "lazygit",
                hidden = true,
                direction = "float",
                float_opts = { border = "curved" },
                on_open = function()
                  vim.cmd("startinsert!")
                end,
              })
          _G.__thenshilua_lazygit:toggle()
        end,
        desc = "Lazygit",
      },
    },
    opts = {
      direction = "float",
      shade_terminals = false,
      float_opts = { border = "curved" },
      size = function(term)
        if term.direction == "horizontal" then
          return 15
        end
        if term.direction == "vertical" then
          return math.floor(vim.o.columns * 0.4)
        end
      end,
    },
    config = function(_, opts)
      require("toggleterm").setup(opts)
      vim.api.nvim_create_autocmd("TermOpen", {
        pattern = "term://*toggleterm#*",
        callback = function(ev)
          local function m(lhs, rhs)
            vim.keymap.set("t", lhs, rhs, { buffer = ev.buf })
          end
          m("<C-h>", [[<Cmd>wincmd h<CR>]])
          m("<C-j>", [[<Cmd>wincmd j<CR>]])
          m("<C-k>", [[<Cmd>wincmd k<CR>]])
          m("<C-l>", [[<Cmd>wincmd l<CR>]])
        end,
      })
    end,
  },

  -- ── Git ──────────────────────────────────────────────────────────────
  -- ── Git ──────────────────────────────────────────────────────────────
  {
    "lewis6991/gitsigns.nvim",
    event = { "BufReadPre", "BufNewFile" },
    keys = {
      { "<leader>gj", function() require("gitsigns").nav_hunk("next") end, desc = "Next Hunk" },
      { "<leader>gk", function() require("gitsigns").nav_hunk("prev") end, desc = "Prev Hunk" },
      { "<leader>gl", function() require("gitsigns").blame_line() end,     desc = "Blame" },
      { "<leader>gp", function() require("gitsigns").preview_hunk() end,   desc = "Preview Hunk" },
      { "<leader>gr", function() require("gitsigns").reset_hunk() end,     desc = "Reset Hunk" },
      { "<leader>gR", function() require("gitsigns").reset_buffer() end,   desc = "Reset Buffer" },
      { "<leader>gs", function() require("gitsigns").stage_hunk() end,     desc = "Stage Hunk" },
      {
        "<leader>gu",
        function()
          local gs = require("gitsigns")
          if gs.undo_stage_hunk then
            gs.undo_stage_hunk()
          else
            gs.stage_hunk() -- en versiones nuevas, stage_hunk alterna
          end
        end,
        desc = "Undo Stage Hunk",
      },
      { "<leader>go", "<cmd>Telescope git_status<CR>",                                desc = "Open changed file" },
      { "<leader>gb", "<cmd>Telescope git_branches<CR>",                              desc = "Checkout branch" },
      { "<leader>gc", "<cmd>Telescope git_commits<CR>",                               desc = "Checkout commit" },
      { "<leader>gd", "<cmd>Gitsigns diffthis HEAD<CR>",                              desc = "Diff" },
      -- Extras que ya tenías
      { "<leader>gS", function() require("gitsigns").stage_buffer() end,              desc = "Stage Buffer" },
      { "<leader>gB", function() require("gitsigns").toggle_current_line_blame() end, desc = "Toggle line blame" },
    },
    opts = {
      signs = {
        add = { text = "▎" },
        change = { text = "▎" },
        delete = { text = "▁" },
        topdelete = { text = "▔" },
        changedelete = { text = "▎" },
        untracked = { text = "▎" },
      },
      current_line_blame_opts = { delay = 400 },
      -- Solo navegación con ]h / [h y el objeto de texto "ih"; el resto vive en <leader>g
      on_attach = function(bufnr)
        local gs = require("gitsigns")
        local function m(mode, lhs, rhs, desc)
          vim.keymap.set(mode, lhs, rhs, { buffer = bufnr, desc = desc })
        end
        m("n", "]h", function()
          if vim.wo.diff then
            vim.cmd.normal({ "]c", bang = true })
          else
            gs.nav_hunk("next")
          end
        end, "Siguiente hunk")
        m("n", "[h", function()
          if vim.wo.diff then
            vim.cmd.normal({ "[c", bang = true })
          else
            gs.nav_hunk("prev")
          end
        end, "Hunk anterior")
        m({ "o", "x" }, "ih", "<cmd><C-U>Gitsigns select_hunk<CR>", "Seleccionar hunk")
      end,
    },
  },
}

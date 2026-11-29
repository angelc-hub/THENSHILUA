-- Código: autocompletado (blink.cmp + LuaSnip), Treesitter, formateo (conform) y linting (nvim-lint).
-- Todo lo específico de cada lenguaje se lee de lua/stack/languages.lua
local languages = require("stack.languages")

return {
  -- ── Autocompletado ───────────────────────────────────────────────────
  -- Convive con Copilot: Copilot usa <M-l>/<M-]>/<M-[>/<C-]> (ver ai.lua) y blink usa
  -- <CR>/<Tab>/<S-Tab>/<C-n>/<C-p>. El texto fantasma de Copilot se oculta con el menú abierto.
  {
    "saghen/blink.cmp",
    version = "1.*",
    event = { "InsertEnter", "CmdlineEnter" },
    dependencies = {
      {
        "L3MON4D3/LuaSnip",
        version = "v2.*",
        build = vim.fn.executable("make") == 1 and "make install_jsregexp" or nil,
        dependencies = { "rafamadriz/friendly-snippets" },
        config = function()
          require("luasnip.loaders.from_vscode").lazy_load()
        end,
      },
    },
    opts_extend = { "sources.default" },
    opts = {
      keymap = {
        preset = "none",
        ["<C-space>"] = { "show", "show_documentation", "hide_documentation" },
        ["<C-e>"] = { "hide", "fallback" },
        ["<CR>"] = { "accept", "fallback" },
        ["<Tab>"] = { "select_next", "snippet_forward", "fallback" },
        ["<S-Tab>"] = { "select_prev", "snippet_backward", "fallback" },
        ["<C-n>"] = { "select_next", "fallback" },
        ["<C-p>"] = { "select_prev", "fallback" },
        ["<C-b>"] = { "scroll_documentation_up", "fallback" },
        ["<C-f>"] = { "scroll_documentation_down", "fallback" },
      },
      appearance = { nerd_font_variant = "mono" },
      completion = {
        list = { selection = { preselect = false, auto_insert = true } },
        accept = { auto_brackets = { enabled = false } }, -- los pares los cierra nvim-autopairs
        menu = { border = "rounded" },
        documentation = { auto_show = true, auto_show_delay_ms = 250, window = { border = "rounded" } },
        ghost_text = { enabled = false }, -- el texto fantasma es de Copilot
      },
      signature = { enabled = true, window = { border = "rounded" } },
      snippets = { preset = "luasnip" },
      sources = {
        default = { "lsp", "path", "snippets", "buffer" },
        per_filetype = { lua = { inherit_defaults = true, "lazydev" } },
        providers = {
          lazydev = { name = "LazyDev", module = "lazydev.integrations.blink", score_offset = 100 },
        },
      },
    },
    config = function(_, opts)
      require("blink.cmp").setup(opts)
      local grp = vim.api.nvim_create_augroup("thenshilua_blink_copilot", { clear = true })
      vim.api.nvim_create_autocmd("User", {
        group = grp,
        pattern = "BlinkCmpMenuOpen",
        callback = function()
          vim.b.copilot_suggestion_hidden = true
        end,
      })
      vim.api.nvim_create_autocmd("User", {
        group = grp,
        pattern = "BlinkCmpMenuClose",
        callback = function()
          vim.b.copilot_suggestion_hidden = false
        end,
      })
    end,
  },

  -- ── Treesitter (rama master: estable, solo requiere compilador C) ────
  -- ── Treesitter (rama main: compatible con Neovim 0.11/0.12) ──────────
  {
    "nvim-treesitter/nvim-treesitter",
    branch = "main",
    lazy = false, -- la rama main no soporta carga diferida
    build = ":TSUpdate",
    config = function()
      require("nvim-treesitter").setup({})
      require("nvim-treesitter").install(languages.parsers()) -- asíncrono; omite los ya instalados

      vim.api.nvim_create_autocmd("FileType", {
        group = vim.api.nvim_create_augroup("thenshilua_treesitter", { clear = true }),
        callback = function(ev)
          if not pcall(vim.treesitter.start, ev.buf) then
            return -- sin parser para este filetype
          end
          if vim.bo[ev.buf].filetype ~= "python" then
            vim.bo[ev.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
          end
        end,
      })
    end,
  },
  -- ── Formateo ─────────────────────────────────────────────────────────
  {
    "stevearc/conform.nvim",
    event = { "BufWritePre" },
    cmd = { "ConformInfo" },
    keys = {
      {
        "<leader>lf",
        function()
          require("conform").format({ async = true, lsp_format = "fallback" })
        end,
        mode = { "n", "v" },
        desc = "Formatear",
      },
      {
        "<leader>uf",
        function()
          vim.g.disable_autoformat = not vim.g.disable_autoformat
          vim.notify(
            "Formateo al guardar: " .. (vim.g.disable_autoformat and "OFF" or "ON"),
            vim.log.levels.INFO,
            { title = "THENSHILUA" }
          )
        end,
        desc = "Alternar formateo al guardar",
      },
    },
    opts = function()
      return {
        formatters_by_ft = languages.formatters_by_ft(),
        format_on_save = function(bufnr)
          if vim.g.disable_autoformat or vim.b[bufnr].disable_autoformat then
            return
          end
          return { timeout_ms = 2000, lsp_format = "fallback" }
        end,
      }
    end,
  },

  -- ── Linting ──────────────────────────────────────────────────────────
  {
    "mfussenegger/nvim-lint",
    event = { "BufReadPost", "BufNewFile", "BufWritePost" },
    config = function()
      local lint = require("lint")
      lint.linters_by_ft = languages.linters_by_ft() -- Rust: clippy vía rust-analyzer · Java: jdtls

      local exe = { eslint_d = "eslint_d", ruff = "ruff", golangcilint = "golangci-lint" }
      local eslint_cfg = {
        "eslint.config.js",
        "eslint.config.mjs",
        "eslint.config.cjs",
        "eslint.config.ts",
        ".eslintrc",
        ".eslintrc.js",
        ".eslintrc.cjs",
        ".eslintrc.json",
        ".eslintrc.yaml",
        ".eslintrc.yml",
      }

      local function run()
        local names = lint.linters_by_ft[vim.bo.filetype]
        if not names then
          return
        end
        local active = {}
        for _, n in ipairs(names) do
          if vim.fn.executable(exe[n] or n) == 1 then
            -- eslint_d solo si el proyecto tiene configuración de ESLint (evita errores ruidosos)
            if n ~= "eslint_d" or vim.fs.root(0, eslint_cfg) then
              active[#active + 1] = n
            end
          end
        end
        if #active > 0 then
          lint.try_lint(active)
        end
      end

      vim.api.nvim_create_autocmd({ "BufReadPost", "BufWritePost", "InsertLeave" }, {
        group = vim.api.nvim_create_augroup("thenshilua_lint", { clear = true }),
        callback = run,
      })
    end,
  },
}

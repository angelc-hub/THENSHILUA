-- ╭───────────────────────────────────────────────────────────────────────╮
-- │ THENSHILUA · fuente única de verdad de lenguajes                      │
-- │ Para añadir un lenguaje basta con agregar una entrada a M.languages.  │
-- │ Campos (todos opcionales):                                            │
-- │   parsers    parsers de Treesitter                                    │
-- │   lsp        { servidor_lspconfig = opciones }  (vía mason-lspconfig) │
-- │   tools      paquetes de Mason (formateadores, linters, jdtls, ...)   │
-- │   formatters { filetype = { "conform", ... } }                        │
-- │   linters    { filetype = { "nvim-lint", ... } }                      │
-- │   dap        adaptadores de mason-nvim-dap                            │
-- │   neotest    { { repo = "...", module = "...", opts = {} } }          │
-- ╰───────────────────────────────────────────────────────────────────────╯
local M = {}

local web_fmt = { "prettierd", "prettier", stop_after_first = true }
local ts_hints = { includeInlayParameterNameHints = "literals" }

M.languages = {
  -- Base: Lua, shell, docs y datos
  base = {
    parsers = { "lua", "vim", "vimdoc", "query", "regex", "bash", "markdown", "markdown_inline", "yaml", "toml" },
    lsp = {
      lua_ls = {
        settings = {
          Lua = {
            completion = { callSnippet = "Replace" },
            workspace = { checkThirdParty = false },
            hint = { enable = true },
          },
        },
      },
      bashls = {},
    },
    tools = { "stylua" },
    formatters = {
      lua = { "stylua" },
      markdown = web_fmt,
      yaml = web_fmt,
    },
  },

  python = {
    parsers = { "python" },
    lsp = {
      pyright = {
        settings = { python = { analysis = { typeCheckingMode = "basic", autoImportCompletions = true } } },
      },
    },
    tools = { "ruff" },
    formatters = { python = { "ruff_fix", "ruff_format", "ruff_organize_imports" } },
    linters = { python = { "ruff" } },
    dap = { "python" },
    neotest = {
      {
        repo = "nvim-neotest/neotest-python",
        module = "neotest-python",
        opts = { runner = "pytest", dap = { justMyCode = false } },
      },
    },
  },

  javascript = {
    parsers = { "javascript", "typescript", "tsx", "jsdoc", "html", "css", "json" },
    lsp = {
      ts_ls = { settings = { typescript = { inlayHints = ts_hints }, javascript = { inlayHints = ts_hints } } },
      html = {},
      cssls = {},
      jsonls = {},
    },
    tools = { "prettierd", "prettier", "eslint_d" },
    formatters = {
      javascript = web_fmt,
      javascriptreact = web_fmt,
      typescript = web_fmt,
      typescriptreact = web_fmt,
      html = web_fmt,
      css = web_fmt,
      json = web_fmt,
      jsonc = web_fmt,
    },
    linters = {
      javascript = { "eslint_d" },
      javascriptreact = { "eslint_d" },
      typescript = { "eslint_d" },
      typescriptreact = { "eslint_d" },
    },
    dap = { "js" },
    neotest = {
      { repo = "nvim-neotest/neotest-jest", module = "neotest-jest", opts = {} },
      { repo = "marilari88/neotest-vitest", module = "neotest-vitest", opts = {} },
    },
  },

  -- YAML (incluye application.yml de Spring): validación y autocompletado con esquemas de SchemaStore.
  -- No completa propiedades de Spring (eso requiere spring-boot.nvim). El formateo lo hace Prettier (conform).
  yaml = {
    parsers = { "yaml" },
    lsp = {
      yamlls = {
        settings = {
          yaml = { keyOrdering = false, format = { enable = false }, validate = true },
          redhat = { telemetry = { enabled = false } },
        },
      },
    },
  },

  -- Prisma: LSP oficial; el formateo lo hace el propio servidor (conform usa lsp_format = "fallback")
  prisma = {
    parsers = { "prisma" },
    lsp = { prismals = {} },
  },

  -- Java: jdtls lo gestiona nvim-jdtls (ver lsp.lua); pruebas con <leader>jt / <leader>jn
  java = {
    parsers = { "java" },
    tools = { "jdtls", "google-java-format" },
    formatters = { java = { "google-java-format" } },
    dap = { "javadbg", "javatest" },
  },

  -- Rust: rust-analyzer lo gestiona rustaceanvim (ver lsp.lua)
  rust = {
    parsers = { "rust" },
    tools = { "rust-analyzer" },
    formatters = { rust = { "rustfmt" } }, -- rustfmt viene con rustup
    dap = { "codelldb" },
    neotest = {
      { repo = "rouge8/neotest-rust", module = "neotest-rust", opts = {} }, -- requiere cargo-nextest
    },
  },

  astro = {
    parsers = { "astro" },
    lsp = { astro = {} },
    formatters = { astro = web_fmt }, -- requiere prettier-plugin-astro en el proyecto
    linters = { astro = { "eslint_d" } },
    neotest = {
      { repo = "marilari88/neotest-vitest", module = "neotest-vitest", opts = {} },
    },
  },

  go = {
    parsers = { "go", "gomod", "gowork", "gosum" },
    lsp = {
      gopls = {
        settings = {
          gopls = {
            gofumpt = true,
            staticcheck = true,
            analyses = { unusedparams = true, shadow = true },
            hints = { parameterNames = true, assignVariableTypes = true },
          },
        },
      },
    },
    tools = { "gofumpt", "goimports", "golangci-lint" },
    formatters = { go = { "goimports", "gofumpt" } },
    linters = { go = { "golangcilint" } },
    dap = { "delve" },
    neotest = {
      { repo = "fredrikaverpil/neotest-golang", module = "neotest-golang", opts = {} },
    },
  },
}

---------------------------------------------------------------------------
-- Agregadores (usados por lsp, coding, dap y testing)
---------------------------------------------------------------------------
local function merge_map(field)
  local out = {}
  for _, lang in pairs(M.languages) do
    for k, v in pairs(lang[field] or {}) do
      out[k] = vim.deepcopy(v)
    end
  end
  return out
end

local function merge_list(field)
  local seen, out = {}, {}
  for _, lang in pairs(M.languages) do
    for _, v in ipairs(lang[field] or {}) do
      if not seen[v] then
        seen[v] = true
        out[#out + 1] = v
      end
    end
  end
  table.sort(out)
  return out
end

function M.lsp_servers()
  return merge_map("lsp")
end
function M.parsers()
  return merge_list("parsers")
end
function M.tools()
  return merge_list("tools")
end
function M.dap_adapters()
  return merge_list("dap")
end
function M.formatters_by_ft()
  return merge_map("formatters")
end
function M.linters_by_ft()
  return merge_map("linters")
end

function M.neotest_adapters()
  local seen, out = {}, {}
  for _, lang in pairs(M.languages) do
    for _, a in ipairs(lang.neotest or {}) do
      if not seen[a.repo] then
        seen[a.repo] = true
        out[#out + 1] = a
      end
    end
  end
  table.sort(out, function(x, y)
    return x.repo < y.repo
  end)
  return out
end

return M

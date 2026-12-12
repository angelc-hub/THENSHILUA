-- LSP: servidores, herramientas y atajos. La lista de lenguajes sale de lua/stack/languages.lua.
-- Java (nvim-jdtls) y Rust (rustaceanvim) gestionan su propio cliente y se configuran aquí.
local languages = require("stack.languages")

-- JDK con el que se EJECUTA el servidor jdtls (el JDK de tu proyecto es independiente).
-- El mínimo oficial de jdtls es JDK 21; si una versión nueva de jdtls pide uno más reciente,
-- basta con apuntar TENSHILUA_JDTLS_JAVA_HOME a él.
-- Orden: TENSHILUA_JDTLS_JAVA_HOME → SDKMAN (25*) → /usr/libexec/java_home -v 25 (macOS) → JAVA_HOME / PATH.
local function jdtls_java_home()
  local custom = os.getenv("TENSHILUA_JDTLS_JAVA_HOME")
  if custom and custom ~= "" then
    return custom
  end
  local sdkman = os.getenv("SDKMAN_DIR") or (vim.env.HOME .. "/.sdkman")
  local found = vim.fn.glob(sdkman .. "/candidates/java/25*", true, true)
  if #found > 0 then
    table.sort(found)
    return found[#found]
  end
  if vim.fn.executable("/usr/libexec/java_home") == 1 then
    local out = vim.trim(vim.fn.system({ "/usr/libexec/java_home", "-v", "25" }))
    if vim.v.shell_error == 0 and out ~= "" then
      return out
    end
  end
end

local function java_start()
  local ok, jdtls = pcall(require, "jdtls")
  if not ok then
    return
  end
  if vim.fn.executable("jdtls") == 0 then
    vim.notify(
      "jdtls no está instalado: ejecuta :Mason (mason-tool-installer lo instala al arrancar).",
      vim.log.levels.WARN,
      { title = "TENSHILUA · Java" }
    )
    return
  end
  local root = vim.fs.root(
    0,
    { "gradlew", "mvnw", "pom.xml", "build.gradle", "build.gradle.kts", "settings.gradle", ".git" }
  ) or vim.fn.getcwd()
  -- Un workspace por proyecto: nombre de la carpeta + hash de la ruta completa (evita choques entre
  -- dos proyectos con el mismo nombre en rutas distintas).
  local workspace = vim.fn.stdpath("cache")
    .. "/jdtls/"
    .. vim.fn.fnamemodify(root, ":p:h:t")
    .. "-"
    .. vim.fn.sha256(root):sub(1, 8)
  local pkgs = vim.fn.stdpath("data") .. "/mason/packages"

  -- Lombok: jdtls necesita el agente para entender @Data, @Getter, @Builder, etc.
  local lombok = pkgs .. "/jdtls/lombok.jar"
  local cmd = { "jdtls" }
  if vim.uv.fs_stat(lombok) then
    cmd[#cmd + 1] = "--jvm-arg=-javaagent:" .. lombok
  end
  vim.list_extend(cmd, { "-data", workspace })

  -- JDK con el que corre el servidor (no cambia el Java de tu proyecto)
  local java_home = jdtls_java_home()

  -- Bundles de depuración y test (paquetes java-debug-adapter y java-test de Mason; los instala
  -- mason-tool-installer al arrancar). La primera vez, reabre el archivo Java cuando terminen de instalarse.
  local bundles =
    vim.fn.glob(pkgs .. "/java-debug-adapter/extension/server/com.microsoft.java.debug.plugin-*.jar", true, true)
  for _, jar in ipairs(vim.fn.glob(pkgs .. "/java-test/extension/server/*.jar", true, true)) do
    local name = vim.fn.fnamemodify(jar, ":t")
    if name ~= "com.microsoft.java.test.runner-jar-with-dependencies.jar" and name ~= "jacocoagent.jar" then
      bundles[#bundles + 1] = jar
    end
  end

  jdtls.start_or_attach({
    cmd = cmd,
    cmd_env = java_home and { JAVA_HOME = java_home } or nil,
    root_dir = root,
    capabilities = require("blink.cmp").get_lsp_capabilities(),
    settings = { java = { signatureHelp = { enabled = true }, format = { enabled = false } } },
    init_options = { bundles = bundles },
    on_attach = function(_, bufnr)
      pcall(jdtls.setup_dap, { hotcodereplace = "auto" })
      pcall(function()
        require("jdtls.dap").setup_dap_main_class_configs()
      end)
      local function m(mode, lhs, rhs, desc)
        vim.keymap.set(mode, lhs, rhs, { buffer = bufnr, desc = desc })
      end
      m("n", "<leader>jo", jdtls.organize_imports, "Java: organizar imports")
      m("n", "<leader>jv", jdtls.extract_variable, "Java: extraer variable")
      m("n", "<leader>jc", jdtls.extract_constant, "Java: extraer constante")
      m("v", "<leader>jm", function()
        jdtls.extract_method(true)
      end, "Java: extraer método")
      m("n", "<leader>jt", jdtls.test_class, "Java: test de la clase")
      m("n", "<leader>jn", jdtls.test_nearest_method, "Java: test más cercano")
    end,
  })
end

return {
  -- ── Mason + lspconfig ────────────────────────────────────────────────
  {
    "neovim/nvim-lspconfig",
    event = { "BufReadPre", "BufNewFile" },
    dependencies = {
      { "mason-org/mason.nvim", cmd = "Mason", opts = { ui = { border = "rounded" } } },
      "mason-org/mason-lspconfig.nvim",
      "WhoIsSethDaniel/mason-tool-installer.nvim",
      "saghen/blink.cmp",
      { "b0o/SchemaStore.nvim", version = false }, -- esquemas JSON/YAML para jsonls y yamlls
    },
    keys = {
      { "<leader>lm", "<cmd>Mason<CR>", desc = "Mason" },
      { "<leader>li", "<cmd>checkhealth vim.lsp<CR>", desc = "Información del LSP" },
    },
    config = function()
      vim.diagnostic.config({
        severity_sort = true,
        update_in_insert = false,
        underline = true,
        virtual_text = { prefix = "●", spacing = 2 },
        float = { border = "rounded", source = true },
        signs = {
          text = {
            [vim.diagnostic.severity.ERROR] = "✘",
            [vim.diagnostic.severity.WARN] = "▲",
            [vim.diagnostic.severity.INFO] = "»",
            [vim.diagnostic.severity.HINT] = "⚑",
          },
        },
      })

      -- Atajos al adjuntar cualquier cliente LSP
      vim.api.nvim_create_autocmd("LspAttach", {
        group = vim.api.nvim_create_augroup("tenshilua_lsp_attach", { clear = true }),
        callback = function(ev)
          local function m(mode, lhs, rhs, desc)
            vim.keymap.set(mode, lhs, rhs, { buffer = ev.buf, desc = desc })
          end
          local function tb(name)
            return function()
              require("telescope.builtin")[name]()
            end
          end
          m("n", "gd", tb("lsp_definitions"), "Ir a definición")
          m("n", "gr", tb("lsp_references"), "Referencias")
          m("n", "gD", vim.lsp.buf.declaration, "Ir a declaración")
          m("n", "gi", tb("lsp_implementations"), "Ir a implementación")
          m("n", "K", vim.lsp.buf.hover, "Documentación (hover)")
          m("n", "<leader>rn", vim.lsp.buf.rename, "Renombrar símbolo")
          m({ "n", "v" }, "<leader>ca", vim.lsp.buf.code_action, "Acciones de código")
          m("n", "<leader>lr", vim.lsp.buf.rename, "Renombrar símbolo")
          m({ "n", "v" }, "<leader>la", vim.lsp.buf.code_action, "Acciones de código")
          m("n", "<leader>ld", vim.diagnostic.open_float, "Diagnóstico flotante")
          m("i", "<C-k>", vim.lsp.buf.signature_help, "Ayuda de firma")
          m("n", "<leader>uh", function()
            local on = vim.lsp.inlay_hint.is_enabled({ bufnr = ev.buf })
            vim.lsp.inlay_hint.enable(not on, { bufnr = ev.buf })
          end, "Alternar inlay hints")
        end,
      })

      local servers = languages.lsp_servers()

      -- SchemaStore: package.json, tsconfig, docker-compose, GitHub Actions, etc.
      -- Se inyecta aquí (y no en languages.lua) porque el plugin solo está cargado en este punto.
      local ok_ss, schemastore = pcall(require, "schemastore")
      if ok_ss then
        if servers.jsonls then
          servers.jsonls = vim.tbl_deep_extend("force", servers.jsonls, {
            settings = { json = { schemas = schemastore.json.schemas(), validate = { enable = true } } },
          })
        end
        if servers.yamlls then
          servers.yamlls = vim.tbl_deep_extend("force", servers.yamlls, {
            settings = { yaml = { schemaStore = { enable = false, url = "" }, schemas = schemastore.yaml.schemas() } },
          })
        end
      end

      require("mason-lspconfig").setup({
        ensure_installed = vim.tbl_keys(servers),
        automatic_enable = false, -- los habilitamos nosotros abajo (jdtls y rust-analyzer van aparte)
      })

      -- Herramientas: formateadores, linters, jdtls, rust-analyzer y los adaptadores DAP
      -- (debugpy, js-debug-adapter, delve, codelldb, java-debug-adapter, java-test): todo sale de languages.tools().
      require("mason-tool-installer").setup({
        ensure_installed = languages.tools(),
        run_on_start = true,
        start_delay = 3000,
        debounce_hours = 24,
      })

      local caps = require("blink.cmp").get_lsp_capabilities()
      for name, cfg in pairs(servers) do
        vim.lsp.config(name, vim.tbl_deep_extend("force", { capabilities = caps }, cfg))
        vim.lsp.enable(name)
      end
    end,
  },

  -- ── Lua: API de Neovim en lua_ls ─────────────────────────────────────
  {
    "folke/lazydev.nvim",
    ft = "lua",
    opts = { library = { { path = "${3rd}/luv/library", words = { "vim%.uv" } } } },
  },

  -- ── Java ─────────────────────────────────────────────────────────────
  {
    "mfussenegger/nvim-jdtls",
    ft = "java",
    dependencies = { "saghen/blink.cmp" },
    config = function()
      vim.api.nvim_create_autocmd("FileType", {
        group = vim.api.nvim_create_augroup("tenshilua_jdtls", { clear = true }),
        pattern = "java",
        callback = java_start,
      })
      java_start() -- buffer que disparó la carga
    end,
  },

  -- ── Rust ─────────────────────────────────────────────────────────────
  {
    "mrcjkb/rustaceanvim",
    version = "^6",
    lazy = false, -- se activa solo al abrir un .rs
    init = function()
      vim.g.rustaceanvim = function()
        local uv = vim.uv or vim.loop
        local pkg = vim.fn.stdpath("data") .. "/mason/packages/codelldb/extension/"
        local codelldb = pkg .. "adapter/codelldb" .. (vim.fn.has("win32") == 1 and ".exe" or "")
        local sys = uv.os_uname().sysname
        local lib = pkg
          .. (
            sys == "Linux" and "lldb/lib/liblldb.so"
            or sys == "Darwin" and "lldb/lib/liblldb.dylib"
            or "lldb/bin/liblldb.dll"
          )
        local conf = {
          server = {
            default_settings = {
              ["rust-analyzer"] = {
                cargo = { allFeatures = true },
                check = { command = "clippy" },
                inlayHints = { lifetimeElisionHints = { enable = "skip_trivial" } },
              },
            },
            on_attach = function(_, bufnr)
              local function m(lhs, cmd, desc)
                vim.keymap.set("n", lhs, function()
                  vim.cmd.RustLsp(cmd)
                end, { buffer = bufnr, desc = desc })
              end
              m("<leader>ca", "codeAction", "Rust: acciones de código")
              m("<leader>rr", "runnables", "Rust: ejecutables")
              m("<leader>dR", "debuggables", "Rust: depurar (codelldb)")
              m("<leader>rt", "testables", "Rust: tests")
            end,
          },
        }
        if uv.fs_stat(codelldb) and uv.fs_stat(lib) then
          conf.dap = { adapter = require("rustaceanvim.config").get_codelldb_adapter(codelldb, lib) }
        end
        return conf
      end
    end,
  },
}

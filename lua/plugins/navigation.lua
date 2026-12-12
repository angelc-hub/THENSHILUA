-- Navegación: Telescope, project.nvim, toggleterm (+ lazygit) y gitsigns.
-- ── Ejecutar el proyecto (Spring Boot, Node, Cargo, Go) ───────────────
-- <leader>tr abre/oculta una terminal por proyecto con su comando de arranque; <leader>tx lo detiene.
local run_markers = { "pom.xml", "build.gradle", "build.gradle.kts", "package.json", "Cargo.toml", "go.mod" }
local run_terms = {} -- "raíz::comando" → Terminal de toggleterm

local function run_notify(msg, level)
  vim.notify(msg, level or vim.log.levels.INFO, { title = "TENSHILUA · Ejecutar" })
end

local function run_root()
  return vim.fs.root(0, run_markers) or vim.fs.root(vim.fn.getcwd(), run_markers)
end

local function run_options(root)
  local function has(f)
    return vim.uv.fs_stat(root .. "/" .. f) ~= nil
  end
  local opts = {}
  if has("pom.xml") then
    opts[#opts + 1] = {
      label = "Spring Boot (Maven)",
      cmd = has("mvnw") and "./mvnw spring-boot:run" or "mvn spring-boot:run",
    }
  end
  if has("build.gradle") or has("build.gradle.kts") then
    opts[#opts + 1] = {
      label = "Spring Boot (Gradle)",
      cmd = has("gradlew") and "./gradlew bootRun" or "gradle bootRun",
    }
  end
  if has("package.json") then
    local ok, pkg = pcall(vim.json.decode, table.concat(vim.fn.readfile(root .. "/package.json"), "\n"))
    local scripts = (ok and type(pkg) == "table" and type(pkg.scripts) == "table") and pkg.scripts or {}
    local script = scripts.dev and "dev" or (scripts.start and "start" or nil)
    if script then
      local pm = has("pnpm-lock.yaml") and "pnpm" or (has("yarn.lock") and "yarn" or "npm run")
      opts[#opts + 1] = { label = "Node (" .. script .. ")", cmd = pm .. " " .. script }
    end
  end
  if has("Cargo.toml") then
    opts[#opts + 1] = { label = "Rust (cargo run)", cmd = "cargo run" }
  end
  if has("go.mod") then
    opts[#opts + 1] = { label = "Go (go run)", cmd = "go run ." }
  end
  return opts
end

local function run_project()
  local root = run_root()
  if not root then
    return run_notify("No encontré pom.xml, build.gradle, package.json, Cargo.toml ni go.mod.", vim.log.levels.WARN)
  end
  local options = run_options(root)
  if #options == 0 then
    return run_notify("No sé arrancar este proyecto (¿falta el script dev/start?).", vim.log.levels.WARN)
  end

  local function launch(opt)
    local key = root .. "::" .. opt.cmd
    local term = run_terms[key]
    if term and term._exited then -- el proceso terminó: se reinicia desde cero
      term:shutdown()
      term = nil
    end
    if not term then
      term = require("toggleterm.terminal").Terminal:new({
        cmd = opt.cmd,
        dir = root,
        direction = "horizontal",
        hidden = true,
        close_on_exit = false, -- si falla, el error se queda a la vista
        on_exit = function(t)
          t._exited = true
        end,
      })
      run_terms[key] = term
    end
    term:toggle(15)
  end

  if #options == 1 then
    launch(options[1])
  else
    vim.ui.select(options, {
      prompt = "Ejecutar:",
      format_item = function(o)
        return o.label
      end,
    }, function(choice)
      if choice then
        launch(choice)
      end
    end)
  end
end

local function stop_project()
  local root = run_root()
  local stopped = 0
  for key, term in pairs(run_terms) do
    if root and vim.startswith(key, root .. "::") then
      stopped = stopped + 1
      run_terms[key] = nil
      if term.job_id then
        pcall(vim.fn.chansend, term.job_id, "\3") -- Ctrl-C: apagado limpio del servidor
      end
      vim.defer_fn(function()
        pcall(function()
          term:shutdown()
        end)
      end, 800)
    end
  end
  run_notify(stopped > 0 and "Proyecto detenido." or "No hay ningún proyecto en ejecución desde Neovim.")
end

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
      { "<leader>ff", "<cmd>Telescope find_files<CR>", desc = "Archivos" },
      { "<leader>fg", "<cmd>Telescope live_grep<CR>", desc = "Buscar texto (live grep)" },
      { "<leader>fw", "<cmd>Telescope grep_string<CR>", desc = "Palabra bajo el cursor" },
      { "<leader>fb", "<cmd>Telescope buffers<CR>", desc = "Buffers" },
      { "<leader>fr", "<cmd>Telescope oldfiles<CR>", desc = "Archivos recientes" },
      { "<leader>fp", "<cmd>Telescope projects<CR>", desc = "Proyectos" },
      { "<leader>fh", "<cmd>Telescope help_tags<CR>", desc = "Ayuda" },
      { "<leader>fk", "<cmd>Telescope keymaps<CR>", desc = "Atajos" },
      { "<leader>fd", "<cmd>Telescope diagnostics<CR>", desc = "Diagnósticos" },
      { "<leader>fs", "<cmd>Telescope lsp_document_symbols<CR>", desc = "Símbolos del documento" },
      { "<leader>fS", "<cmd>Telescope lsp_dynamic_workspace_symbols<CR>", desc = "Símbolos del workspace" },
      {
        "<leader>fc",
        function()
          require("telescope.builtin").find_files({ cwd = vim.fn.stdpath("config") })
        end,
        desc = "Configuración de TENSHILUA",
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
      patterns = {
        ".git",
        "Cargo.toml",
        "package.json",
        "pom.xml",
        "build.gradle",
        "go.mod",
        "pyproject.toml",
        "astro.config.mjs",
      },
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
      {
        [[<C-\>]],
        "<cmd>ToggleTerm direction=float<CR>",
        mode = { "n", "t" },
        desc = "Terminal flotante",
      },
      { "<leader>tf", "<cmd>ToggleTerm direction=float<CR>", desc = "Terminal flotante" },
      { "<leader>th", "<cmd>ToggleTerm size=15 direction=horizontal<CR>", desc = "Terminal horizontal" },
      { "<leader>tv", "<cmd>ToggleTerm size=70 direction=vertical<CR>", desc = "Terminal vertical" },
      {
        "<leader>tr",
        function()
          run_project()
        end,
        desc = "Ejecutar proyecto (Spring/Node/Cargo/Go)",
      },
      {
        "<leader>tx",
        function()
          stop_project()
        end,
        desc = "Detener proyecto en ejecución",
      },
      {
        "<leader>gg",
        function()
          if vim.fn.executable("lazygit") == 0 then
            return vim.notify("lazygit no está instalado", vim.log.levels.WARN, { title = "TENSHILUA" })
          end
          _G.__tenshilua_lazygit = _G.__tenshilua_lazygit
            or require("toggleterm.terminal").Terminal:new({
              cmd = "lazygit",
              hidden = true,
              direction = "float",
              float_opts = { border = "curved" },
              on_open = function()
                vim.cmd("startinsert!")
              end,
            })
          _G.__tenshilua_lazygit:toggle()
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
  {
    "lewis6991/gitsigns.nvim",
    event = { "BufReadPre", "BufNewFile" },
    keys = {
      {
        "<leader>gj",
        function()
          require("gitsigns").nav_hunk("next")
        end,
        desc = "Next Hunk",
      },
      {
        "<leader>gk",
        function()
          require("gitsigns").nav_hunk("prev")
        end,
        desc = "Prev Hunk",
      },
      {
        "<leader>gl",
        function()
          require("gitsigns").blame_line()
        end,
        desc = "Blame",
      },
      {
        "<leader>gp",
        function()
          require("gitsigns").preview_hunk()
        end,
        desc = "Preview Hunk",
      },
      {
        "<leader>gr",
        function()
          require("gitsigns").reset_hunk()
        end,
        desc = "Reset Hunk",
      },
      {
        "<leader>gR",
        function()
          require("gitsigns").reset_buffer()
        end,
        desc = "Reset Buffer",
      },
      {
        "<leader>gs",
        function()
          require("gitsigns").stage_hunk()
        end,
        desc = "Stage Hunk",
      },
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
      { "<leader>go", "<cmd>Telescope git_status<CR>", desc = "Open changed file" },
      { "<leader>gb", "<cmd>Telescope git_branches<CR>", desc = "Checkout branch" },
      { "<leader>gc", "<cmd>Telescope git_commits<CR>", desc = "Checkout commit" },
      { "<leader>gd", "<cmd>Gitsigns diffthis HEAD<CR>", desc = "Diff" },
      -- Extras que ya tenías
      {
        "<leader>gS",
        function()
          require("gitsigns").stage_buffer()
        end,
        desc = "Stage Buffer",
      },
      {
        "<leader>gB",
        function()
          require("gitsigns").toggle_current_line_blame()
        end,
        desc = "Toggle line blame",
      },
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
        -- Con `:` el rango visual se limpia con <C-U>; con `<cmd>` NO se usa <C-U> (daba un error E492)
        m({ "o", "x" }, "ih", ":<C-U>Gitsigns select_hunk<CR>", "Seleccionar hunk")
      end,
    },
  },
}

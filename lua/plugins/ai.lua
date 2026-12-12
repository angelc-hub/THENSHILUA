-- ╭───────────────────────────────────────────────────────────────────────╮
-- │ IA tolerante a fallos: GitHub Copilot + Avante                        │
-- │ · Sin API keys / sin Node / sin sesión de Copilot → arranque SILENCIOSO│
-- │ · Los avisos solo aparecen cuando TÚ intentas usar la función          │
-- ╰───────────────────────────────────────────────────────────────────────╯
local title = "TENSHILUA · IA"
local function notify(msg, level)
  vim.notify(msg, level or vim.log.levels.INFO, { title = title })
end

local function has_env(name)
  local v = os.getenv(name)
  return v ~= nil and v ~= ""
end

-- Una línea del .env: `NOMBRE=valor` o `export NOMBRE=valor`. Devuelve nil si no es una asignación.
local function parse_env_line(line)
  local key, value = line:match("^%s*export%s+([%w_]+)%s*=%s*(.-)%s*$")
  if key then
    return key, value
  end
  return line:match("^%s*([%w_]+)%s*=%s*(.-)%s*$")
end

-- Carga ~/.config/nvim/.env (ignorado por git) sin pisar variables ya exportadas en el shell.
-- Las variables vacías se ignoran, así que copiar .env.example tal cual es seguro.
local function load_dotenv()
  local f = io.open(vim.fn.stdpath("config") .. "/.env", "r")
  if not f then
    return
  end
  for line in f:lines() do
    local key, value = parse_env_line(line)
    if key and value ~= "" and not has_env(key) then
      value = value:gsub('^"(.*)"$', "%1"):gsub("^'(.*)'$", "%1")
      vim.env[key] = value
    end
  end
  f:close()
end
load_dotenv()

-- Node para Copilot. Con nvm/fnm/asdf el `node` del PATH puede cambiar por proyecto (.nvmrc);
-- TENSHILUA_COPILOT_NODE fija una ruta estable (p. ej. /opt/homebrew/bin/node) para Copilot.
local function copilot_node()
  local custom = os.getenv("TENSHILUA_COPILOT_NODE")
  return (custom and custom ~= "") and custom or "node"
end
local function node_ok()
  return vim.fn.executable(copilot_node()) == 1
end

-- Proveedores cloud en orden de prioridad
local cloud = {
  { name = "claude", env = "ANTHROPIC_API_KEY" },
  { name = "openai", env = "OPENAI_API_KEY" },
  { name = "gemini", env = "GEMINI_API_KEY" },
  { name = "openrouter", env = "OPENROUTER_API_KEY" },
}

-- Comprueba si Ollama responde (solo se llama cuando el usuario usa la IA, nunca al arrancar).
-- `NUL` en Windows y `/dev/null` en el resto para descartar el cuerpo de la respuesta.
local null_device = vim.fn.has("win32") == 1 and "NUL" or "/dev/null"
local function ollama_running()
  local ok, res = pcall(function()
    return vim
      .system({ "curl", "-s", "-m", "1", "-o", null_device, "-w", "%{http_code}", "http://127.0.0.1:11434" }, { text = true })
      :wait(1500)
  end)
  return ok and res and res.code == 0 and tostring(res.stdout):match("200") ~= nil
end

-- Elección del usuario (proveedor), global para todos los proyectos
local state_file = vim.fn.stdpath("state") .. "/tenshilua_ai.json"
local function read_state()
  local f = io.open(state_file, "r")
  if not f then
    return {}
  end
  local ok, data = pcall(vim.json.decode, f:read("*a"))
  f:close()
  return (ok and type(data) == "table") and data or {}
end
local function write_state(tbl)
  vim.fn.mkdir(vim.fn.fnamemodify(state_file, ":h"), "p")
  local f = io.open(state_file, "w")
  if f then
    f:write(vim.json.encode(tbl))
    f:close()
  end
end

local function available(name)
  for _, p in ipairs(cloud) do
    if p.name == name then
      return has_env(p.env)
    end
  end
  return name == "ollama" and ollama_running()
end

--- Orden: TENSHILUA_AI_PROVIDER → última elección guardada → primer proveedor con clave → Ollama.
local function resolve_provider()
  local forced = os.getenv("TENSHILUA_AI_PROVIDER")
  if forced and forced ~= "" and available(forced) then
    return forced
  end
  local saved = read_state().provider
  if saved and available(saved) then
    return saved
  end
  for _, p in ipairs(cloud) do
    if has_env(p.env) then
      return p.name
    end
  end
  if ollama_running() then
    return "ollama"
  end
  return nil
end

local function warn_missing()
  notify(
    "Avante no tiene credenciales. Exporta una de estas variables (o ponla en ~/.config/nvim/.env) y reinicia Neovim:\n"
      .. "  ANTHROPIC_API_KEY · OPENAI_API_KEY · GEMINI_API_KEY · OPENROUTER_API_KEY\n"
      .. "(o inicia Ollama en http://127.0.0.1:11434).",
    vim.log.levels.WARN
  )
end

-- Cambia de proveedor al instante y recuerda la elección para todos los proyectos
local function switch_provider(name)
  if not available(name) then
    return notify(
      name .. " no está disponible" .. (name == "ollama" and " (¿está corriendo Ollama?)" or " (falta su API key)"),
      vim.log.levels.WARN
    )
  end
  local st = read_state()
  st.provider = name
  write_state(st)
  vim.g.tenshilua_ai_provider = name
  local forced = os.getenv("TENSHILUA_AI_PROVIDER")
  if forced and forced ~= "" and forced ~= name then
    notify(
      "TENSHILUA_AI_PROVIDER=" .. forced .. " en tu .env gana al reiniciar. Bórralo para que se recuerde tu elección.",
      vim.log.levels.WARN
    )
  end
  if package.loaded["avante"] then
    local ok, err = pcall(vim.cmd, "AvanteSwitchProvider " .. name) -- cambia en caliente
    if not ok then
      notify("Elección guardada; se aplicará al reiniciar. (" .. tostring(err) .. ")", vim.log.levels.WARN)
      return
    end
  end
  notify("Proveedor de IA: " .. name)
end

local function pick_provider()
  local names = {}
  for _, p in ipairs(cloud) do
    if has_env(p.env) then
      names[#names + 1] = p.name
    end
  end
  if ollama_running() then
    names[#names + 1] = "ollama"
  end
  if #names == 0 then
    return warn_missing()
  end
  vim.ui.select(names, { prompt = "Proveedor de IA:" }, function(choice)
    if choice then
      switch_provider(choice)
    end
  end)
end

-- Ejecuta una acción de Avante SOLO si hay proveedor; carga el plugin bajo demanda.
-- Primero intenta la función de avante.api; si no existe (o no es una función simple), usa el comando :Avante*.
local function avante(fn_name, cmd)
  return function()
    local provider = resolve_provider()
    if not provider then
      return warn_missing()
    end
    vim.g.tenshilua_ai_provider = provider
    require("lazy").load({ plugins = { "avante.nvim" } })
    local ok, api = pcall(require, "avante.api")
    local done = ok and fn_name and type(api[fn_name]) == "function" and pcall(api[fn_name])
    if not done then
      local ok2, err = pcall(vim.cmd, cmd)
      if not ok2 then
        notify("Avante: " .. tostring(err), vim.log.levels.WARN)
      end
    end
  end
end

-- Estado inicial de Copilot (TENSHILUA_COPILOT=0 lo arranca desactivado)
vim.g.tenshilua_copilot_off = os.getenv("TENSHILUA_COPILOT") == "0"

local function copilot_toggle()
  if not node_ok() then
    return notify("Copilot requiere Node.js (>= 20) en el PATH.", vim.log.levels.WARN)
  end
  require("lazy").load({ plugins = { "copilot.lua" } })
  if vim.g.tenshilua_copilot_off then
    pcall(vim.cmd, "Copilot enable")
    vim.g.tenshilua_copilot_off = false
    notify("Copilot activado")
  else
    pcall(vim.cmd, "Copilot disable")
    vim.g.tenshilua_copilot_off = true
    notify("Copilot desactivado")
  end
end

local function ai_status()
  local provider = resolve_provider()
  local node = node_ok() and ("disponible (" .. copilot_node() .. ")") or "NO encontrado (Copilot no funcionará)"
  local lines = {
    "Avante : " .. (provider and ("listo (" .. provider .. ")") or "sin credenciales"),
    "Node.js: " .. node,
    "Copilot: "
      .. (
        vim.g.tenshilua_copilot_off and "desactivado"
        or (package.loaded["copilot"] and "activo" or "sin cargar (se carga al escribir)")
      ),
  }
  notify(table.concat(lines, "\n"))
  if package.loaded["copilot"] then
    pcall(vim.cmd, "Copilot status") -- si no hay sesión o plan, aquí se ve
  end
end

return {
  -- ── GitHub Copilot (autocompletado inline) ───────────────────────────
  {
    "zbirenbaum/copilot.lua",
    cmd = "Copilot",
    -- Carga al abrir un archivo (no al primer InsertEnter) para que Copilot se enganche al buffer desde el inicio
    event = { "BufReadPost", "BufNewFile" },
    init = function()
      local map = vim.keymap.set
      map("n", "<leader>ac", copilot_toggle, { desc = "IA: activar/desactivar Copilot" })
      map("n", "<leader>as", ai_status, { desc = "IA: estado de credenciales/sesión" })
      map("n", "<leader>al", function()
        if not node_ok() then
          return notify("Instala Node.js para usar Copilot.", vim.log.levels.WARN)
        end
        require("lazy").load({ plugins = { "copilot.lua" } })
        pcall(vim.cmd, "Copilot auth")
      end, { desc = "IA: iniciar sesión en Copilot" })
    end,
    config = function()
      -- Sin Node.js: no hacemos nada (ni errores ni popups)
      if not node_ok() then
        vim.g.tenshilua_copilot_off = true
        return
      end
      local ok, copilot = pcall(require, "copilot")
      if not ok then
        return
      end
      local ok_setup = pcall(copilot.setup, {
        panel = { enabled = false },
        suggestion = {
          enabled = true,
          auto_trigger = true,
          debounce = 90,
          keymap = {
            accept = "<M-l>",
            accept_word = "<M-w>",
            accept_line = "<M-j>",
            next = "<M-]>",
            prev = "<M-[>",
            dismiss = "<C-]>",
          },
        },
        -- No sugerir en archivos que suelen contener secretos (.env, claves, certificados)
        should_attach = function(_, bufname)
          -- Mismas comprobaciones que el valor por defecto de copilot.lua…
          if not vim.bo.buflisted or vim.bo.buftype ~= "" then
            return false
          end
          -- …más la exclusión de secretos
          local name = vim.fn.fnamemodify(bufname, ":t")
          if name == ".env" or vim.startswith(name, ".env.") or name:match("%.pem$") or name:match("%.key$") then
            return false
          end
          return true
        end,
        filetypes = {
          yaml = true,
          markdown = true,
          help = false,
          gitcommit = false,
          gitrebase = false,
          hgcommit = false,
          svn = false,
          cvs = false,
          ["."] = false,
        },
        copilot_node_command = copilot_node(),
        logger = {
          -- Silencioso por defecto; TENSHILUA_COPILOT_DEBUG=1 muestra errores del servidor para diagnosticar
          print_log_level = has_env("TENSHILUA_COPILOT_DEBUG") and vim.log.levels.WARN or vim.log.levels.OFF,
        },
      })
      if not ok_setup then
        vim.g.tenshilua_copilot_off = true
        return
      end
      if vim.g.tenshilua_copilot_off then
        pcall(vim.cmd, "Copilot disable")
      end
    end,
  },

  -- ── Avante (chat + edición asistida con diff) ────────────────────────
  {
    "yetone/avante.nvim",
    version = false,
    lazy = true, -- NUNCA se carga al arrancar; solo vía los atajos <leader>a… (con comprobación de credenciales)
    build = vim.fn.has("win32") == 1 and "powershell -ExecutionPolicy Bypass -File Build.ps1 -BuildFromSource false"
      or "make",
    dependencies = {
      "nvim-lua/plenary.nvim",
      "MunifTanjim/nui.nvim",
      { "ColinKennedy/mega.cmdparse", dependencies = { "ColinKennedy/mega.logging" } },
      "nvim-tree/nvim-web-devicons",
      {
        "MeanderingProgrammer/render-markdown.nvim",
        ft = { "markdown", "Avante" },
        opts = { file_types = { "markdown", "Avante" } },
      },
      { "HakonHarnes/img-clip.nvim", event = "VeryLazy", opts = {} },
    },
    init = function()
      local map = vim.keymap.set
      map(
        { "n", "v" },
        "<leader>aa",
        avante("ask", "AvanteAsk"),
        { desc = "IA: preguntar (también sobre la selección)" }
      )
      map({ "n", "v" }, "<leader>ae", avante("edit", "AvanteEdit"), { desc = "IA: editar selección (diff)" })
      -- El comando real es :AvanteToggle (no "Avante toggle")
      map("n", "<leader>at", avante("toggle", "AvanteToggle"), { desc = "IA: abrir/cerrar chat de Avante" })
      map("n", "<leader>ar", avante("refresh", "AvanteRefresh"), { desc = "IA: refrescar respuesta" })
      map("n", "<leader>af", avante("focus", "AvanteFocus"), { desc = "IA: enfocar ventana de Avante" })
      -- Cambiar de proveedor / modelo sin tocar la configuración
      map("n", "<leader>ap", pick_provider, { desc = "IA: elegir proveedor" })
      map("n", "<leader>am", avante(nil, "AvanteModels"), { desc = "IA: elegir modelo" })
      map("n", "<leader>ao", function()
        switch_provider("ollama")
      end, { desc = "IA: usar Ollama (Qwen local)" })
      map("n", "<leader>ag", function()
        switch_provider("gemini")
      end, { desc = "IA: usar Gemini" })
    end,
    config = function()
      local provider = resolve_provider()
      if not provider then
        return warn_missing() -- plugin cargado pero sin setup: no hay tracebacks
      end
      vim.g.tenshilua_ai_provider = provider
      local ok, err = pcall(function()
        require("avante").setup({
          provider = provider,
          -- Modelos por defecto (se pueden fijar en .env con GEMINI_MODEL / OLLAMA_MODEL)
          providers = {
            claude = {
              endpoint = "https://api.anthropic.com",
              model = "claude-sonnet-5-5",
              extra_request_body = { temperature = 0.5, max_tokens = 8192 },
            },
            openai = {
              endpoint = "https://api.openai.com/v1",
              model = "gpt-4o",
              extra_request_body = { temperature = 0.5, max_completion_tokens = 8192 },
            },
            gemini = { model = os.getenv("GEMINI_MODEL") or "gemini-3.5-flash-lite" },
            openrouter = {
              __inherited_from = "openai",
              endpoint = "https://openrouter.ai/api/v1",
              api_key_name = "OPENROUTER_API_KEY",
              model = "anthropic/claude-sonnet-4.5",
            },
            ollama = {
              endpoint = "http://127.0.0.1:11434",
              model = os.getenv("OLLAMA_MODEL") or "qwen2.5-coder:7b",
            },
          },
          behaviour = { auto_suggestions = false, auto_apply_diff_after_generation = false },
          input = { provider = "native" },
          windows = { position = "right", width = 32 },
          -- Teclas propias de Avante movidas para no chocar con TENSHILUA / which-key
          mappings = {
            ask = "<leader>aa",
            edit = "<leader>ae",
            refresh = "<leader>ar",
            focus = "<leader>af",
            toggle = {
              default = "<leader>at",
              debug = "<leader>aD",
              hint = "<leader>aH",
              suggestion = "<leader>aS",
              repomap = "<leader>aR",
            },
          },
        })
      end)
      if not ok then
        notify("No se pudo iniciar Avante: " .. tostring(err), vim.log.levels.WARN)
      end
    end,
  },
}

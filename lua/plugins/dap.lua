-- Depuración (DAP): Python (debugpy), JS/Node (js-debug), Rust/C++ (codelldb), Go (delve), Java (jdtls + java-debug).
-- Java: nvim-jdtls inyecta la configuración DAP (ver lsp.lua) · Rust: rustaceanvim (:RustLsp debuggables).
-- Los paquetes de Mason de cada adaptador se instalan al arrancar con mason-tool-installer (ver lsp.lua y
-- languages.tools()), no al pulsar la primera tecla de debug: así jdtls ya tiene sus bundles en la primera sesión.

return {
  "mfussenegger/nvim-dap",
  dependencies = {
    "rcarriga/nvim-dap-ui",
    "nvim-neotest/nvim-nio",
    "theHamsta/nvim-dap-virtual-text",
    "jay-babu/mason-nvim-dap.nvim",
    "mason-org/mason.nvim",
    "mfussenegger/nvim-dap-python",
    "leoluz/nvim-dap-go",
  },
  keys = {
    {
      "<F5>",
      function()
        require("dap").continue()
      end,
      desc = "Debug: continuar / iniciar",
    },
    {
      "<F10>",
      function()
        require("dap").step_over()
      end,
      desc = "Debug: step over",
    },
    {
      "<F11>",
      function()
        require("dap").step_into()
      end,
      desc = "Debug: step into",
    },
    {
      "<F12>",
      function()
        require("dap").step_out()
      end,
      desc = "Debug: step out",
    },
    {
      "<leader>db",
      function()
        require("dap").toggle_breakpoint()
      end,
      desc = "Toggle breakpoint",
    },
    {
      "<leader>dB",
      function()
        require("dap").set_breakpoint(vim.fn.input("Condición: "))
      end,
      desc = "Breakpoint condicional",
    },
    {
      "<leader>dc",
      function()
        require("dap").continue()
      end,
      desc = "Continuar / iniciar (F5)",
    },
    {
      "<leader>do",
      function()
        require("dap").step_over()
      end,
      desc = "Step over (F10)",
    },
    {
      "<leader>di",
      function()
        require("dap").step_into()
      end,
      desc = "Step into (F11)",
    },
    {
      "<leader>dO",
      function()
        require("dap").step_out()
      end,
      desc = "Step out (F12)",
    },
    {
      "<leader>dt",
      function()
        require("dap").terminate()
      end,
      desc = "Terminar sesión",
    },
    {
      "<leader>dl",
      function()
        require("dap").run_last()
      end,
      desc = "Repetir última sesión",
    },
    {
      "<leader>dr",
      function()
        require("dap").repl.toggle()
      end,
      desc = "REPL",
    },
    {
      "<leader>du",
      function()
        require("dapui").toggle()
      end,
      desc = "Toggle UI de debug",
    },
    {
      "<leader>de",
      function()
        require("dapui").eval()
      end,
      mode = { "n", "v" },
      desc = "Evaluar expresión",
    },
  },
  config = function()
    local dap = require("dap")
    local dapui = require("dapui")

    -- UI
    dapui.setup()
    require("nvim-dap-virtual-text").setup({})
    dap.listeners.before.attach.dapui_config = function()
      dapui.open()
    end
    dap.listeners.before.launch.dapui_config = function()
      dapui.open()
    end
    dap.listeners.before.event_terminated.dapui_config = function()
      dapui.close()
    end
    dap.listeners.before.event_exited.dapui_config = function()
      dapui.close()
    end

    vim.fn.sign_define("DapBreakpoint", { text = "●", texthl = "DiagnosticError" })
    vim.fn.sign_define("DapBreakpointCondition", { text = "◆", texthl = "DiagnosticWarn" })
    vim.fn.sign_define("DapBreakpointRejected", { text = "○", texthl = "DiagnosticHint" })
    vim.fn.sign_define("DapLogPoint", { text = "◉", texthl = "DiagnosticInfo" })
    vim.fn.sign_define("DapStopped", { text = "▶", texthl = "DiagnosticOk", linehl = "Visual" })

    -- mason-nvim-dap solo CONFIGURA los adaptadores ya instalados (la instalación la hace mason-tool-installer
    -- con los paquetes de languages.dap_adapters()). Python, JS, Go y Java se configuran a mano abajo;
    -- el resto (p. ej. codelldb) usa el handler por defecto.
    local noop = function() end
    require("mason-nvim-dap").setup({
      ensure_installed = {},
      automatic_installation = false,
      handlers = {
        function(config)
          require("mason-nvim-dap").default_setup(config)
        end,
        python = noop,
        js = noop,
        delve = noop,
        javadbg = noop,
        javatest = noop,
      },
    })

    -- Python (debugpy desde Mason, con respaldo a python3 del sistema)
    local venv = vim.fn.stdpath("data") .. "/mason/packages/debugpy/venv/"
    local py = vim.fn.has("win32") == 1 and (venv .. "Scripts/python.exe") or (venv .. "bin/python")
    require("dap-python").setup((vim.uv or vim.loop).fs_stat(py) and py or "python3")

    -- Go (delve)
    require("dap-go").setup()

    -- C / C++ / Rust (codelldb) para ejecutables sueltos
    dap.adapters.codelldb = dap.adapters.codelldb
      or {
        type = "server",
        port = "${port}",
        executable = { command = "codelldb", args = { "--port", "${port}" } },
      }
    dap.configurations.c = dap.configurations.c
      or {
        {
          name = "Lanzar ejecutable (codelldb)",
          type = "codelldb",
          request = "launch",
          program = function()
            return vim.fn.input("Ejecutable: ", vim.fn.getcwd() .. "/", "file")
          end,
          cwd = "${workspaceFolder}",
          stopOnEntry = false,
        },
      }
    dap.configurations.cpp = dap.configurations.cpp or dap.configurations.c

    -- JavaScript / TypeScript en Node (js-debug-adapter)
    dap.adapters["pwa-node"] = {
      type = "server",
      host = "localhost",
      port = "${port}",
      executable = { command = "js-debug-adapter", args = { "${port}" } },
    }
    local skip = { "<node_internals>/**", "node_modules/**" }
    local js_configs = {
      {
        type = "pwa-node",
        request = "launch",
        name = "Node: lanzar archivo actual",
        program = "${file}",
        cwd = "${workspaceFolder}",
        sourceMaps = true,
        skipFiles = skip,
      },
      {
        type = "pwa-node",
        request = "launch",
        name = "Node: lanzar con tsx (TypeScript)",
        program = "${file}",
        cwd = "${workspaceFolder}",
        runtimeExecutable = "tsx",
        sourceMaps = true,
        skipFiles = skip,
      },
      {
        type = "pwa-node",
        request = "attach",
        name = "Node: adjuntar a proceso",
        processId = require("dap.utils").pick_process,
        cwd = "${workspaceFolder}",
      },
    }
    for _, ft in ipairs({ "javascript", "typescript", "javascriptreact", "typescriptreact" }) do
      dap.configurations[ft] = js_configs
    end
  end,
}

# THENSHILUA

Distribución modular de Neovim (lazy.nvim) convertida en un IDE moderno, rápido y limpio para **Python, JavaScript/TypeScript, Java, Rust, Astro y Go**, con depuración (DAP), pruebas (neotest) e IA tolerante a fallos (Copilot + Avante).

Compatible con Neovim **0.10 / 0.11+** (recomendado 0.11+; con `mason-lspconfig` v2 se necesita 0.11+).

## Arquitectura

```
~/.config/nvim/
├── init.lua                  # vim.loader, bootstrap de lazy.nvim, carga core + stack
├── .env.example              # variables opcionales para proveedores de IA
├── .stylua.toml              # formato Lua
├── .github/workflows/ci.yml  # stylua --check + arranque headless
└── lua/
    ├── core/                 # opciones, atajos y autocomandos base
    │   ├── options.lua
    │   ├── keymaps.lua
    │   └── autocmds.lua
    ├── stack/
    │   └── languages.lua     # FUENTE ÚNICA: LSP, formateo, lint, parsers, DAP y tests por lenguaje
    └── plugins/              # un archivo por dominio (lazy.nvim los importa solos)
        ├── ui.lua            # tema, alpha, bufferline, lualine, ibl v3, which-key v3
        ├── editor.lua        # nvim-tree, autopairs, Comment, ts-autotag, flash, trouble v3, persistence
        ├── navigation.lua    # telescope, project.nvim, toggleterm + lazygit, gitsigns
        ├── coding.lua        # blink.cmp + LuaSnip, treesitter, conform, nvim-lint
        ├── lsp.lua           # mason, mason-lspconfig, lspconfig, jdtls, rustaceanvim
        ├── dap.lua           # nvim-dap + UI + adaptadores
        ├── testing.lua       # neotest + adaptadores
        └── ai.lua            # copilot.lua + avante.nvim
```

**Añadir un lenguaje:** agrega una entrada en `lua/stack/languages.lua` (`parsers`, `lsp`, `tools`, `formatters`, `linters`, `dap`, `neotest`). `lsp.lua`, `coding.lua`, `dap.lua` y `testing.lua` la recogen automáticamente.

## Instalación

```bash
# 1. Respalda tu configuración actual (si existe)
mv ~/.config/nvim ~/.config/nvim.bak
# 2. Copia THENSHILUA en ~/.config/nvim  (clon, zip o copia manual)
# 3. Abre Neovim: lazy.nvim se instala solo. Cuando termine, reinicia.
nvim
```

En Windows la ruta es `%LOCALAPPDATA%\nvim`. Para la mejor experiencia en Windows se recomienda **WSL2**.

## Requisitos del sistema

### Comunes a todos los lenguajes
`git`, `curl`, `unzip`, `tar`, **ripgrep** (`rg`), **fd**, un **compilador C** (`gcc`/`clang`) y `make` (parsers de Treesitter, telescope-fzf-native, LuaSnip, binarios de Avante), una **Nerd Font v3+** configurada en tu terminal, y opcionalmente `lazygit`.

| OS | Comando de referencia |
|---|---|
| Debian / Ubuntu | `sudo apt install git curl unzip tar build-essential ripgrep fd-find lazygit` (`fd-find` instala el binario `fdfind`: enlázalo como `fd`) |
| Fedora | `sudo dnf install git curl unzip tar gcc make ripgrep fd-find lazygit` |
| Arch | `sudo pacman -S git curl unzip tar base-devel ripgrep fd lazygit` |
| macOS | `xcode-select --install && brew install git curl ripgrep fd lazygit` |
| Windows | `winget install Git.Git BurntSushi.ripgrep.MSVC sharkdp.fd JesseDuffield.lazygit` + compilador (`scoop install gcc make` o MSYS2/Visual Studio Build Tools) |

Neovim 0.11+: gestor del sistema, `brew install neovim`, `winget install Neovim.Neovim` o el binario oficial.

### Por lenguaje

| Lenguaje | Necesitas instalar tú | Lo instala Mason / plugins |
|---|---|---|
| **Python** | Python 3.9+ con `venv` y `pip` (Debian/Ubuntu: `python3 python3-venv python3-pip`; Fedora: `python3 python3-pip`; Arch: `python python-pip`; macOS: `brew install python`; Windows: `winget install Python.Python.3.12`). Para pruebas: `pytest` en tu entorno del proyecto | `pyright`, `ruff`, `debugpy`, `neotest-python` |
| **JavaScript / TypeScript** | **Node.js ≥ 20 + npm** (`nodejs npm` / `brew install node` / `winget install OpenJS.NodeJS.LTS`). Para pruebas: `jest` o `vitest` en el proyecto. Para ejecutar TS al depurar: `npm i -g tsx` | `ts_ls`, `html`, `cssls`, `jsonls`, `prettierd`, `prettier`, `eslint_d`, `js-debug-adapter` |
| **Java** | **JDK 21+** (`openjdk-21-jdk` / `java-21-openjdk-devel` / `jdk21-openjdk` / `brew install openjdk@21` / `winget install EclipseAdoptium.Temurin.21.JDK`) y Maven o Gradle (o sus wrappers del proyecto). Define `JAVA_HOME` | `jdtls`, `google-java-format`, `java-debug-adapter`, `java-test` |
| **Rust** | Toolchain con **rustup** (`curl https://sh.rustup.rs -sSf \| sh`; en Windows `winget install Rustlang.Rustup`), más `rustup component add rustfmt clippy rust-analyzer`. Para pruebas: `cargo install cargo-nextest` | `rust-analyzer`, `codelldb` |
| **Astro** | Node.js ≥ 20. En cada proyecto: `npm i -D typescript prettier prettier-plugin-astro` | `astro-ls`, parser `astro` |
| **Go** | **Go 1.22+** (`golang` / `go` / `brew install go` / `winget install GoLang.Go`). Asegura `$(go env GOPATH)/bin` en el `PATH` | `gopls`, `delve`, `gofumpt`, `goimports`, `golangci-lint` |

### IA (opcional)
Para **Copilot**: Node.js ≥ 20 y una cuenta con plan activo (`:Copilot auth`). Para **Avante**: una variable de entorno de las de `.env.example` (o Ollama en `127.0.0.1:11434`). Avante descarga binarios precompilados con `make`; si prefieres compilar necesitas `cargo`.

## Verificación manual (dentro de Neovim)

1. `:Lazy` → todos los plugins instalados y sin errores. Si falta algo, `:Lazy sync`.
2. `:Mason` → servidores, formateadores, linters y adaptadores DAP instalados (arrancan solos unos segundos después de abrir Neovim; revisa también `:MasonLog`).
3. `:checkhealth` → revisa secciones `vim.lsp`, `lazy`, `mason`, `nvim-treesitter`, `which-key`, `conform` y `neotest`.
4. Abre un archivo de cada lenguaje: `<leader>li` (estado LSP), `<leader>lf` (formatear) y `<F5>` (depurar).
5. `<leader>as` muestra el estado de credenciales de Avante y de Copilot.

## Atajos principales (`<leader>` = Espacio; `<leader>?` muestra los del buffer)

| Grupo | Atajos |
|---|---|
| `<leader>f` Buscar | `ff` archivos · `fg` live grep · `fb` buffers · `fr` recientes · `fp` proyectos · `fh` ayuda · `fd` diagnósticos · `fs`/`fS` símbolos · `fc` config |
| `<leader>b` Buffers | `bd` cerrar · `bp` anterior · `bn` siguiente · `bo` cerrar otros · `bP` fijar · también `Shift-h/l` |
| `<leader>l` LSP | `la` code action · `lr` rename · `lf` formatear · `ld` diagnóstico flotante · `li` info · `lm` Mason · además `gd gr gD gi K <leader>rn <leader>ca` |
| `<leader>d` Debug | `db` breakpoint · `dc`/`F5` continuar · `do`/`F10` step over · `di`/`F11` step into · `dO`/`F12` step out · `dt` terminar · `du` UI · `dr` REPL · `de` evaluar |
| `<leader>g` Git | `gg` lazygit · `gp` preview hunk · `gr` reset hunk · `gh` stage hunk · `gb` blame · `gs` estado · `]h`/`[h` navegar |
| `<leader>t` Terminal | `tf` flotante · `th` horizontal · `tv` vertical · `Ctrl-\` alterna |
| `<leader>a` IA | `aa` preguntar · `ae` editar (diff) · `at` chat · `ar` refrescar · `ac` Copilot on/off · `as` estado · `al` login Copilot |
| `<leader>T` Pruebas | `Tr` cercano · `Tf` archivo · `Td` depurar · `Ts` resumen · `To`/`TO` salida · `Tl` repetir · `TS` detener |
| `<leader>x` Trouble | `xx` proyecto · `xX` buffer · `xs` símbolos · `xl` LSP · `xL` loclist · `xQ` quickfix |
| `<leader>S` Sesiones | `Sr` restaurar · `Sl` última · `Ss` elegir · `Sd` no guardar al salir |

Copilot: `Alt-l` acepta, `Alt-w` palabra, `Alt-]`/`Alt-[` navegan, `Ctrl-]` descarta. Autocompletado: `Enter` acepta, `Tab`/`Shift-Tab` navegan. Saltos: `s` (flash).

## Solución a fallos comunes

| Síntoma | Solución |
|---|---|
| Iconos como cuadros `?` | Instala una Nerd Font v3+ y selecciónala en tu terminal |
| Treesitter falla al compilar | Instala `gcc`/`clang` y `make`; ejecuta `:TSUpdate` |
| `mason-lspconfig` da error en Neovim 0.10 | Actualiza a 0.11+ o fija `mason-lspconfig.nvim` a `v1.*` en `lsp.lua` |
| `jdtls` no arranca | Verifica `java -version` (≥ 21), `JAVA_HOME` y `:Mason` (jdtls instalado); revisa `:LspLog` |
| Rust sin depuración | Instala `codelldb` desde `:Mason`; usa `<leader>dR` (debuggables) |
| Copilot no sugiere | `<leader>as` para ver el estado; Node ≥ 20 en el `PATH`; `<leader>al` para iniciar sesión; confirma tu plan activo |
| Avante dice "sin credenciales" | Exporta una clave de `.env.example` en tu shell y reinicia Neovim (la terminal debe heredar la variable) |
| Avante: binario no encontrado | `:Lazy build avante.nvim` (necesita `make` y `curl`; con `cargo` puede compilar desde fuente) |
| ESLint no marca nada | `eslint_d` solo corre si el proyecto tiene archivo de configuración de ESLint |
| Astro no formatea | Añade `prettier` y `prettier-plugin-astro` al proyecto |
| Tests de Rust/Go no aparecen | Rust: `cargo install cargo-nextest` · Go: parser `go` instalado y `go` en el `PATH` |
| Telescope da errores con tu versión | En `navigation.lua` fija `branch = "0.1.x"` |
| El formateo al guardar molesta | `<leader>uf` lo alterna |
| CI falla en `stylua --check` | Ejecuta `stylua .` una vez en local y confirma los cambios |

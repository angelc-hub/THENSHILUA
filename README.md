# TENSHILUA

Una distribución modular de Neovim (`lazy.nvim`) convertida en un IDE moderno, rápido y limpio para **Python, JavaScript/TypeScript, Java, Rust, Astro y Go** (con soporte base para Lua, Bash, YAML y Prisma). Incluye depuración (DAP), pruebas (neotest) e IA tolerante a fallos (Copilot + Avante).

Requiere **Neovim 0.11 o superior** (probado con 0.12). Si tienes una versión anterior, `init.lua` lo avisa al arrancar. Treesitter usa la rama `main` de nvim-treesitter, que no funciona en 0.10.

## Vista previa

![Dashboard de TENSHILUA](./assets/dashboard.png)

## Flujo de trabajo

| Explorador y código | Vista dividida (Split) |
| :---: | :---: |
| ![Explorador de archivos y editor](./assets/editor-tree.png) | ![Dos paneles con diagnóstico](assets/split-lsp.png) |

## Arquitectura

```
~/.config/nvim/
├── init.lua                  # comprobación de versión, vim.loader, bootstrap de lazy.nvim, carga core + stack
├── .env.example              # variables de entorno opcionales (IA, Copilot, Java)
├── .gitignore                # ignora .env (secretos) y lazy-lock.json
├── .stylua.toml              # configuración de formato Lua
├── .github/workflows/ci.yml  # stylua --check + arranque headless + parsers de Treesitter
└── lua/
    ├── core/                 # opciones base, atajos y autocomandos
    │   ├── options.lua
    │   ├── keymaps.lua
    │   └── autocmds.lua
    ├── stack/
    │   └── languages.lua     # FUENTE ÚNICA: LSP, formato, lint, parsers, DAP y tests por lenguaje
    └── plugins/              # un archivo por dominio (lazy.nvim los importa solo)
        ├── ui.lua            # tema, alpha, bufferline, lualine, ibl v3, which-key v3
        ├── editor.lua        # nvim-tree, autopairs, commentstring (gc nativo), ts-autotag, flash, trouble v3, persistence
        ├── navigation.lua    # telescope, project.nvim, toggleterm + lazygit, gitsigns
        ├── coding.lua        # blink.cmp + LuaSnip, treesitter, conform, nvim-lint
        ├── lsp.lua           # mason, mason-lspconfig, lspconfig, jdtls, rustaceanvim
        ├── dap.lua           # nvim-dap + UI + adaptadores
        ├── testing.lua       # neotest + adaptadores
        └── ai.lua            # copilot.lua + avante.nvim
```

**Añadir un lenguaje:** agrega una entrada en `lua/stack/languages.lua` (`parsers`, `lsp`, `tools`, `formatters`, `linters`, `dap`, `neotest`). `lsp.lua`, `coding.lua`, `dap.lua` y `testing.lua` la toman solos:

- El paquete de Mason de cada adaptador `dap` (debugpy, js-debug-adapter, delve, codelldb, java-debug-adapter, java-test) se instala automáticamente al arrancar; no hace falta repetirlo en `tools`.
- Si un módulo de `neotest` ya **es** el adaptador (como `rustaceanvim.neotest`), márcalo con `raw = true`.
- Si dos lenguajes definen la misma clave (por ejemplo el mismo filetype en `formatters`) con valores distintos, Neovim avisa al arrancar.

## Instalación

```bash
# 1. Haz copia de tu configuración actual (si la hay)
mv ~/.config/nvim ~/.config/nvim.bak
# 2. Copia TENSHILUA en ~/.config/nvim (clon, zip o copia manual)
# 3. Abre Neovim: lazy.nvim se instala solo. Al terminar, reinicia.
nvim
```

En Windows la ruta es `%LOCALAPPDATA%\nvim`. Para la mejor experiencia en Windows se recomienda **WSL2**.

## Requisitos del sistema

### Comunes a todos los lenguajes

`git`, `curl`, `unzip`, `tar`, **ripgrep** (`rg`), **fd**, un **compilador C** (`gcc`/`clang`) y `make` (parsers de Treesitter, telescope-fzf-native, LuaSnip y binarios de Avante), el **CLI `tree-sitter`** (necesario para compilar los parsers; ver tabla), **Node.js ≥ 20 con npm** (Mason instala con npm varios servidores: `pyright`, `bashls`, `yamlls`, `prismals`, `ts_ls`…; además Copilot lo exige), una **Nerd Font v3+** configurada en tu terminal y, opcionalmente, `lazygit`.

| SO | Comando de referencia |
|---|---|
| Debian / Ubuntu | `sudo apt install git curl unzip tar build-essential ripgrep fd-find lazygit nodejs npm` (`fd-find` instala el binario `fdfind`: enlázalo como `fd`) y `npm install -g tree-sitter-cli` (o `cargo install tree-sitter-cli`) |
| Fedora | `sudo dnf install git curl unzip tar gcc make ripgrep fd-find lazygit nodejs npm tree-sitter-cli` |
| Arch | `sudo pacman -S git curl unzip tar base-devel ripgrep fd lazygit nodejs npm tree-sitter-cli` |
| macOS | `xcode-select --install && brew install git curl ripgrep fd lazygit node tree-sitter-cli` |
| Windows | `winget install Git.Git BurntSushi.ripgrep.MSVC sharkdp.fd JesseDuffield.lazygit OpenJS.NodeJS.LTS` + compilador (`scoop install gcc make` o MSYS2/Visual Studio Build Tools) + `npm install -g tree-sitter-cli` |

Neovim 0.11+ (comprueba con `nvim --version`): gestor de paquetes del sistema, `brew install neovim`, `winget install Neovim.Neovim` o el binario oficial.

### Por lenguaje

| Lenguaje | Debes instalar | Lo instalan Mason / los plugins |
|---|---|---|
| **Python** | Python 3.9+ con `venv` y `pip` (Debian/Ubuntu: `python3 python3-venv python3-pip`; Fedora: `python3 python3-pip`; Arch: `python python-pip`; macOS: `brew install python`; Windows: `winget install Python.Python.3.12`). Para tests: `pytest` en el entorno del proyecto | `pyright`, `ruff`, `debugpy`, `neotest-python` |
| **JavaScript / TypeScript** | **Node.js ≥ 20 + npm**. Para tests: `jest` o `vitest` en el proyecto. Para ejecutar TS al depurar: `npm i -g tsx` | `ts_ls`, `html`, `cssls`, `jsonls`, `prettierd`, `prettier`, `eslint_d`, `js-debug-adapter` |
| **Java** | **JDK 21+** (`openjdk-21-jdk` / `java-21-openjdk-devel` / `jdk21-openjdk` / `brew install openjdk@21` / `winget install EclipseAdoptium.Temurin.21.JDK`) y Maven o Gradle (o los wrappers del proyecto). Define `JAVA_HOME`. Ver nota de JDK abajo | `jdtls`, `google-java-format`, `java-debug-adapter`, `java-test` |
| **Rust** | Toolchain con **rustup** (`curl https://sh.rustup.rs -sSf \| sh`; en Windows `winget install Rustlang.Rustup`) y `rustup component add rustfmt clippy rust-analyzer`. Para tests no hace falta `cargo-nextest` | `rust-analyzer`, `codelldb` |
| **Astro** | Node.js ≥ 20. En cada proyecto: `npm i -D typescript prettier prettier-plugin-astro` | `astro-ls`, parser `astro` |
| **Go** | **Go 1.22+** (`golang` / `go` / `brew install go` / `winget install GoLang.Go`). Asegura que `$(go env GOPATH)/bin` esté en tu `PATH` | `gopls`, `delve`, `gofumpt`, `goimports`, `golangci-lint` |
| **Lua / Bash** | Nada más | `lua_ls`, `bashls`, `stylua` |
| **YAML** | Nada más (valida `application.yml` y archivos de GitHub Actions/docker-compose con SchemaStore; no autocompleta propiedades de Spring) | `yamlls`, `prettier` |
| **Prisma** | Node.js ≥ 20 | `prismals` (también formatea) |

**Nota sobre el JDK de jdtls:** el servidor `jdtls` es independiente del JDK de tu proyecto. Su mínimo oficial es **JDK 21**. TENSHILUA lo ejecuta con el primero que encuentre de esta lista: `TENSHILUA_JDTLS_JAVA_HOME` → un JDK 25 de SDKMAN → `/usr/libexec/java_home -v 25` (macOS) → `JAVA_HOME`/`PATH`. Si una versión nueva de jdtls exige un JDK más reciente que el que tienes por defecto, instala ese JDK y apunta `TENSHILUA_JDTLS_JAVA_HOME` a él.

### Variables de entorno (opcionales)

Copia `.env.example` a `~/.config/nvim/.env` (está en `.gitignore`) o exporta las variables en tu shell. Neovim lee ese archivo al arrancar sin pisar las variables que ya tengas exportadas, e ignora las que estén vacías.

| Variable | Para qué sirve |
|---|---|
| `ANTHROPIC_API_KEY`, `OPENAI_API_KEY`, `GEMINI_API_KEY`, `OPENROUTER_API_KEY` | Proveedores de Avante (basta con uno; también sirve Ollama en `127.0.0.1:11434`) |
| `TENSHILUA_AI_PROVIDER` | Fuerza el proveedor: `claude`, `openai`, `gemini`, `openrouter` u `ollama` |
| `GEMINI_MODEL`, `OLLAMA_MODEL` | Modelo a usar (por defecto `gemini-3.5-flash-lite` y `qwen2.5-coder:7b`) |
| `TENSHILUA_COPILOT=0` | Arranca con Copilot desactivado (se activa luego con `<leader>ac`) |
| `TENSHILUA_COPILOT_NODE` | Ruta fija a `node` para Copilot (útil con nvm/fnm/asdf) |
| `TENSHILUA_COPILOT_DEBUG` | Cualquier valor no vacío muestra los errores del servidor de Copilot |
| `TENSHILUA_JDTLS_JAVA_HOME` | JDK con el que se ejecuta el servidor jdtls |

### IA (opcional)

Para **Copilot**: Node.js ≥ 20 y una cuenta con suscripción activa (`:Copilot auth`). Copilot no se adjunta a `.env`, `.env.*`, `*.pem` ni `*.key`. Para **Avante**: una variable de entorno de la tabla anterior (u Ollama en `127.0.0.1:11434`). Avante descarga binarios precompilados con `make`; si prefieres compilar desde el código fuente, necesitas `cargo`.

## Verificación manual (dentro de Neovim)

1. `:Lazy` → todos los plugins instalados y sin errores. Si falta alguno, `:Lazy sync`.
2. `:Mason` → servidores, formateadores, linters y adaptadores DAP instalados. Se instalan solos unos segundos después de abrir Neovim (revisa también `:MasonLog`). **La primera vez que uses Java**, reabre el archivo `.java` cuando terminen de instalarse `jdtls`, `java-debug-adapter` y `java-test`.
3. `:checkhealth` → revisa las secciones `vim.lsp`, `lazy`, `mason`, `nvim-treesitter`, `which-key`, `conform` y `neotest`.
4. `tree-sitter --version` debe responder, y este comando debe imprimir `function`: `nvim --headless "+lua print(type(require('nvim-treesitter').install))" +qa`.
5. Abre un archivo de cada lenguaje: `<leader>li` (estado del LSP), `<leader>lf` (formatear) y `<F5>` (depurar).
6. `<leader>as` muestra el estado de credenciales de Avante y de Copilot.

## Atajos principales (`<leader>` = Espacio; `<leader>?` muestra los atajos del buffer)

| Grupo | Atajos |
|---|---|
| General | `Ctrl-s` guardar · `<leader>w` guardar · `<leader>q` cerrar ventana · `<leader>Q` salir de todo · `<leader>e` explorador · `<leader>E` revelar archivo · `<leader>\|` / `<leader>-` splits · `Ctrl-h/j/k/l` moverse entre ventanas · `Ctrl-flechas` redimensionar · `<leader>/` comentar (también `gcc` / `gc`) · `s` / `S` flash |
| `<leader>f` Buscar | `ff` archivos · `fg` live grep · `fw` palabra bajo el cursor · `fb` buffers · `fr` recientes · `fp` proyectos · `fh` ayuda · `fk` atajos · `fd` diagnósticos · `fs`/`fS` símbolos · `fc` configuración |
| `<leader>b` Buffers | `bd` cerrar · `bD` cerrar (forzar) · `bp` anterior · `bn` siguiente · `bo` cerrar los demás · `bP` fijar · `bb` elegir · también `Shift-h/l` |
| `<leader>l` LSP | `la` acciones de código · `lr` renombrar · `lf` formatear · `ld` diagnóstico flotante · `li` información · `lm` Mason · además `gd gr gD gi K <leader>rn <leader>ca` y `Ctrl-k` (firma, modo insertar) · `<leader>uh` inlay hints · `<leader>uf` formateo al guardar on/off |
| `<leader>d` Depurar | `db` breakpoint · `dB` condicional · `dc`/`F5` continuar · `do`/`F10` step over · `di`/`F11` step into · `dO`/`F12` step out · `dt` terminar · `dl` repetir última · `du` UI · `dr` REPL · `de` evaluar · `dR` depurar en Rust |
| `<leader>g` Git | `gg` lazygit · `gj`/`gk` y `]h`/`[h` siguiente/anterior hunk · `gp` previsualizar hunk · `gs` stage hunk · `gS` stage buffer · `gu` deshacer stage · `gr` reset hunk · `gR` reset buffer · `gl` blame de la línea · `gB` blame permanente on/off · `gd` diff · `go` archivos modificados · `gb` ramas · `gc` commits · objeto de texto `ih` |
| `<leader>t` Terminal | `tf` flotante · `th` horizontal · `tv` vertical · `Ctrl-\` alternar · `tr` ejecutar el proyecto (Spring Boot, Node, Cargo, Go) · `tx` detenerlo |
| `<leader>a` IA | `aa` preguntar · `ae` editar (diff) · `at` chat · `ar` refrescar · `af` enfocar Avante · `ap` elegir proveedor · `am` elegir modelo · `ao` Ollama · `ag` Gemini · `ac` Copilot on/off · `as` estado · `al` login de Copilot |
| `<leader>T` Pruebas | `Tr` cercano · `Tf` archivo · `Td` depurar · `Ts` resumen · `To`/`TO` salida · `Tl` repetir último · `TS` detener |
| `<leader>j` Java | `jo` organizar imports · `jv` extraer variable · `jc` extraer constante · `jm` extraer método (visual) · `jt` test de la clase · `jn` test más cercano |
| `<leader>r` Rust | `rr` ejecutables · `rt` tests · `ca` acciones de código · `dR` depurar |
| `<leader>x` Trouble | `xx` proyecto · `xX` buffer · `xs` símbolos · `xl` LSP · `xL` loclist · `xQ` quickfix |
| `<leader>S` Sesiones | `Sr` restaurar · `Sl` última · `Ss` seleccionar · `Sd` no guardar al salir |

Copilot: `Alt-l` aceptar, `Alt-w` palabra, `Alt-j` línea, `Alt-]`/`Alt-[` navegar, `Ctrl-]` descartar. Autocompletado: `Enter` aceptar, `Tab`/`Shift-Tab` navegar, `Ctrl-Space` abrir menú.

## Solución de problemas

| Síntoma | Solución |
|---|---|
| Iconos como cajas `?` | Instala una Nerd Font v3+ y selecciónala en tu terminal |
| Al arrancar sale "TENSHILUA requiere Neovim 0.11" | Actualiza Neovim a 0.11 o superior |
| Treesitter no compila los parsers | Instala `gcc`/`clang`, `make` y el CLI `tree-sitter` (`tree-sitter --version` debe responder); ejecuta `:TSUpdate` |
| `attempt to call method 'range' (a nil value)` al abrir Markdown u otros archivos | nvim-treesitter está en la rama antigua `master`, incompatible con Neovim 0.12. Cierra Neovim, ejecuta `rm -rf ~/.local/share/nvim/lazy/nvim-treesitter` y `rm -f ~/.config/nvim/lazy-lock.json`, abre `nvim` y ejecuta `:Lazy sync` |
| `attempt to call field 'install' (a nil value)` en `coding.lua` | Misma causa: se cargó la rama `master`. Aplica la misma limpieza y confirma que la rama es `main` |
| Mason: `failed to install gopls` (o `delve`, `gofumpt`…) | Falta Go: instálalo, abre una terminal nueva, confirma `go version` y ejecuta `:MasonInstall gopls`. Detalles en `:MasonLog` |
| Mason: fallan `pyright`, `bashls`, `yamlls`, `ts_ls`… | Falta Node.js/npm: instálalo, abre una terminal nueva y ejecuta `:MasonInstall <paquete>` |
| `jdtls` no arranca | Verifica `java -version` (≥ 21), `JAVA_HOME` y `:Mason` (jdtls instalado); revisa `:LspLog`. Si tu jdtls pide un JDK más nuevo, define `TENSHILUA_JDTLS_JAVA_HOME` |
| Java sin depuración ni tests | Comprueba en `:Mason` que `java-debug-adapter` y `java-test` están instalados y reabre el archivo `.java` |
| Rust sin depuración | Instala `codelldb` con `:Mason`; usa `<leader>dR` (debuggables) |
| Copilot no sugiere | `<leader>as` para ver el estado; Node ≥ 20 en el `PATH`; `<leader>al` para iniciar sesión; confirma que tienes suscripción activa |
| Avante dice "sin credenciales" | Exporta una variable de la tabla de entorno (o ponla en `~/.config/nvim/.env`) y reinicia Neovim |
| Avante: binario no encontrado | `:Lazy build avante.nvim` (requiere `make` y `curl`; con `cargo` puede compilar desde el código fuente) |
| ESLint no lintea | `eslint_d` solo se ejecuta si el proyecto tiene un archivo de configuración de ESLint |
| Astro no formatea | Añade `prettier` y `prettier-plugin-astro` al proyecto |
| Los tests de Rust o Go no aparecen | Rust: abre un archivo `.rs` para que rust-analyzer cargue el proyecto · Go: parser `go` instalado y `go` en el `PATH` |
| Telescope da errores con tu versión | En `navigation.lua` fija `branch = "0.1.x"` |
| Formatear al guardar molesta | `<leader>uf` lo activa/desactiva |
| Falla `stylua --check` en el CI | Ejecuta `stylua .` una vez en local y sube los cambios |

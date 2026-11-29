
# Project Title

A brief description of what this project does and who it's for

# THENSHILUA

A modular Neovim distribution (`lazy.nvim`) turned into a modern, fast, and clean IDE for **Python, JavaScript/TypeScript, Java, Rust, Astro, and Go**, featuring debugging (DAP), testing (neotest), and fault-tolerant AI (Copilot + Avante).

Requires **Neovim 0.11 or newer** (tested with 0.12). Treesitter uses the `main` branch of nvim-treesitter, which does not work on 0.10.

![THENSHILUA Home Screen](assets/alpha-dashboard.png)
![THENSHILUA Code View](assets/code-dashboard.png)
![THENSHILUA Split View](assets/code-split-dashboard.png)

## Architecture

```
~/.config/nvim/
├── init.lua                  # vim.loader, lazy.nvim bootstrap, loads core + stack
├── .env.example              # optional environment variables for AI providers
├── .stylua.toml              # Lua formatting config
├── .github/workflows/ci.yml  # stylua --check + headless startup
└── lua/
    ├── core/                 # base options, keymaps, and autocmds
    │   ├── options.lua
    │   ├── keymaps.lua
    │   └── autocmds.lua
    ├── stack/
    │   └── languages.lua     # SINGLE SOURCE: LSP, formatting, lint, parsers, DAP, and tests per language
    └── plugins/              # one file per domain (lazy.nvim imports them automatically)
        ├── ui.lua            # theme, alpha, bufferline, lualine, ibl v3, which-key v3
        ├── editor.lua        # nvim-tree, autopairs, Comment, ts-autotag, flash, trouble v3, persistence
        ├── navigation.lua    # telescope, project.nvim, toggleterm + lazygit, gitsigns
        ├── coding.lua        # blink.cmp + LuaSnip, treesitter, conform, nvim-lint
        ├── lsp.lua           # mason, mason-lspconfig, lspconfig, jdtls, rustaceanvim
        ├── dap.lua           # nvim-dap + UI + adapters
        ├── testing.lua       # neotest + adapters
        └── ai.lua            # copilot.lua + avante.nvim
```

**Adding a language:** add an entry in `lua/stack/languages.lua` (`parsers`, `lsp`, `tools`, `formatters`, `linters`, `dap`, `neotest`). `lsp.lua`, `coding.lua`, `dap.lua`, and `testing.lua` will pick it up automatically.

## Installation

```bash
# 1. Back up your current configuration (if any)
mv ~/.config/nvim ~/.config/nvim.bak
# 2. Copy THENSHILUA into ~/.config/nvim (clone, zip, or manual copy)
# 3. Open Neovim: lazy.nvim installs itself. When finished, restart.
nvim
```

On Windows, the path is `%LOCALAPPDATA%\nvim`. For the best experience on Windows, **WSL2** is recommended.

## System Requirements

### Common to all languages
`git`, `curl`, `unzip`, `tar`, **ripgrep** (`rg`), **fd**, a **C compiler** (`gcc`/`clang`) and `make` (Treesitter parsers, telescope-fzf-native, LuaSnip, Avante binaries), the **`tree-sitter` CLI** (required to compile Treesitter parsers; see table), a **Nerd Font v3+** configured in your terminal, and optionally `lazygit`.

| OS | Reference command |
|---|---|
| Debian / Ubuntu | `sudo apt install git curl unzip tar build-essential ripgrep fd-find lazygit` (`fd-find` installs the `fdfind` binary: link it as `fd`) and `npm install -g tree-sitter-cli` (or `cargo install tree-sitter-cli`) |
| Fedora | `sudo dnf install git curl unzip tar gcc make ripgrep fd-find lazygit tree-sitter-cli` |
| Arch | `sudo pacman -S git curl unzip tar base-devel ripgrep fd lazygit tree-sitter-cli` |
| macOS | `xcode-select --install && brew install git curl ripgrep fd lazygit tree-sitter-cli` |
| Windows | `winget install Git.Git BurntSushi.ripgrep.MSVC sharkdp.fd JesseDuffield.lazygit` + compiler (`scoop install gcc make` or MSYS2/Visual Studio Build Tools) + `npm install -g tree-sitter-cli` |

Neovim 0.11+ (check with `nvim --version`): system package manager, `brew install neovim`, `winget install Neovim.Neovim`, or the official binary.

### Per language

| Language | You need to install | Installed by Mason / plugins |
|---|---|---|
| **Python** | Python 3.9+ with `venv` and `pip` (Debian/Ubuntu: `python3 python3-venv python3-pip`; Fedora: `python3 python3-pip`; Arch: `python python-pip`; macOS: `brew install python`; Windows: `winget install Python.Python.3.12`). For testing: `pytest` in your project environment | `pyright`, `ruff`, `debugpy`, `neotest-python` |
| **JavaScript / TypeScript** | **Node.js ≥ 20 + npm** (`nodejs npm` / `brew install node` / `winget install OpenJS.NodeJS.LTS`). For testing: `jest` or `vitest` in the project. For running TS when debugging: `npm i -g tsx` | `ts_ls`, `html`, `cssls`, `jsonls`, `prettierd`, `prettier`, `eslint_d`, `js-debug-adapter` |
| **Java** | **JDK 21+** (`openjdk-21-jdk` / `java-21-openjdk-devel` / `jdk21-openjdk` / `brew install openjdk@21` / `winget install EclipseAdoptium.Temurin.21.JDK`) and Maven or Gradle (or project wrappers). Define `JAVA_HOME` | `jdtls`, `google-java-format`, `java-debug-adapter`, `java-test` |
| **Rust** | Toolchain with **rustup** (`curl https://sh.rustup.rs -sSf \| sh`; on Windows `winget install Rustlang.Rustup`), plus `rustup component add rustfmt clippy rust-analyzer`. For testing: `cargo install cargo-nextest` | `rust-analyzer`, `codelldb` |
| **Astro** | Node.js ≥ 20. In each project: `npm i -D typescript prettier prettier-plugin-astro` | `astro-ls`, `astro` parser |
| **Go** | **Go 1.22+** (`golang` / `go` / `brew install go` / `winget install GoLang.Go`). Ensure `$(go env GOPATH)/bin` is in your `PATH` | `gopls`, `delve`, `gofumpt`, `goimports`, `golangci-lint` |

### AI (optional)
For **Copilot**: Node.js ≥ 20 and an account with an active subscription (`:Copilot auth`). For **Avante**: an environment variable from `.env.example` (or Ollama at `127.0.0.1:11434`). Avante downloads precompiled binaries using `make`; if you prefer to compile from source, you need `cargo`.

## Manual Verification (inside Neovim)

1. `:Lazy` → all plugins installed and error-free. If anything is missing, `:Lazy sync`.
2. `:Mason` → servers, formatters, linters, and DAP adapters installed (they start automatically a few seconds after opening Neovim; also check `:MasonLog`).
3. `:checkhealth` → check `vim.lsp`, `lazy`, `mason`, `nvim-treesitter`, `which-key`, `conform`, and `neotest` sections.
4. `tree-sitter --version` must respond, and `git -C ~/.local/share/nvim/lazy/nvim-treesitter branch --show-current` must print `main`.
5. Open a file of each language: `<leader>li` (LSP status), `<leader>lf` (format), and `<F5>` (debug).
6. `<leader>as` shows the credential status for Avante and Copilot.

## Main Keymaps (`<leader>` = Space; `<leader>?` displays buffer keymaps)

| Group | Keymaps |
|---|---|
| `<leader>f` Find | `ff` files · `fg` live grep · `fb` buffers · `fr` recent · `fp` projects · `fh` help · `fd` diagnostics · `fs`/`fS` symbols · `fc` config |
| `<leader>b` Buffers | `bd` close · `bp` previous · `bn` next · `bo` close others · `bP` pin · also `Shift-h/l` |
| `<leader>l` LSP | `la` code action · `lr` rename · `lf` format · `ld` floating diagnostic · `li` info · `lm` Mason · plus `gd gr gD gi K <leader>rn <leader>ca` |
| `<leader>d` Debug | `db` breakpoint · `dc`/`F5` continue · `do`/`F10` step over · `di`/`F11` step into · `dO`/`F12` step out · `dt` terminate · `du` UI · `dr` REPL · `de` evaluate |
| `<leader>g` Git | `gg` lazygit · `gp` preview hunk · `gr` reset hunk · `gh` stage hunk · `gb` blame · `gs` status · `]h`/`[h` navigate |
| `<leader>t` Terminal | `tf` floating · `th` horizontal · `tv` vertical · `Ctrl-\` toggle |
| `<leader>a` AI | `aa` ask · `ae` edit (diff) · `at` chat · `ar` refresh · `ac` Copilot on/off · `as` status · `al` Copilot login |
| `<leader>T` Testing | `Tr` nearest · `Tf` file · `Td` debug · `Ts` summary · `To`/`TO` output · `Tl` run last · `TS` stop |
| `<leader>x` Trouble | `xx` project · `xX` buffer · `xs` symbols · `xl` LSP · `xL` loclist · `xQ` quickfix |
| `<leader>S` Sessions | `Sr` restore · `Sl` last · `Ss` select · `Sd` don't save on exit |

Copilot: `Alt-l` accept, `Alt-w` word, `Alt-]`/`Alt-[` navigate, `Ctrl-]` dismiss. Completion: `Enter` accept, `Tab`/`Shift-Tab` navigate. Motions: `s` (flash).

## Troubleshooting

| Symptom | Solution |
|---|---|
| Icons showing as `?` boxes | Install a Nerd Font v3+ and select it in your terminal |
| Treesitter fails to compile parsers | Install `gcc`/`clang`, `make`, and the `tree-sitter` CLI (`tree-sitter --version` must respond); run `:TSUpdate` |
| `attempt to call method 'range' (a nil value)` when opening Markdown or other files | nvim-treesitter is on the old `master` branch, which is incompatible with Neovim 0.12. Close Neovim, run `rm -rf ~/.local/share/nvim/lazy/nvim-treesitter` and `rm -f ~/.config/nvim/lazy-lock.json`, open `nvim`, and run `:Lazy sync` |
| `attempt to call field 'install' (a nil value)` in `coding.lua` | Same cause: the `master` branch was loaded. Apply the same cleanup and confirm the branch is `main` |
| Mason: `failed to install gopls` (or `delve`, `gofumpt`…) | Go is missing: install Go, open a new terminal, confirm `go version`, and run `:MasonInstall gopls`. Details in `:MasonLog` |
| Treesitter or `mason-lspconfig` errors on Neovim 0.10 | Update to Neovim 0.11+ (minimum supported version) |
| `jdtls` doesn't start | Verify `java -version` (≥ 21), `JAVA_HOME`, and `:Mason` (jdtls installed); check `:LspLog` |
| Rust without debugging | Install `codelldb` via `:Mason`; use `<leader>dR` (debuggables) |
| Copilot not suggesting | `<leader>as` to check status; Node ≥ 20 in `PATH`; `<leader>al` to log in; confirm active subscription |
| Avante says "no credentials" | Export an environment variable from `.env.example` in your shell and restart Neovim (terminal must inherit the variable) |
| Avante: binary not found | `:Lazy build avante.nvim` (requires `make` and `curl`; with `cargo` it can compile from source) |
| ESLint not linting | `eslint_d` only runs if the project has an ESLint configuration file |
| Astro not formatting | Add `prettier` and `prettier-plugin-astro` to the project |
| Rust/Go tests not showing | Rust: `cargo install cargo-nextest` · Go: `go` parser installed and `go` in `PATH` |
| Telescope errors with your version | In `navigation.lua` pin `branch = "0.1.x"` |
| Formatting on save is annoying | `<leader>uf` toggles it |
| CI fails on `stylua --check` | Run `stylua .` once locally and commit the changes |

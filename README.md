# Config de Neovim 0.13 (sin LazyVim)

## Instalación

Necesita Neovim 0.13 o posterior, git, un compilador de C (treesitter compila los parsers en el equipo), Node.js
LTS (servidores web y prettier) y, para C#, el SDK de .NET.

Pasos: instalar los requisitos de tu sistema (macOS o Ubuntu / WSL) y después clonar la configuración.

### macOS

```sh
xcode-select --install                     # git y compilador de C
brew install neovim node ripgrep fd lazygit
brew install --cask dotnet-sdk             # solo para C#
brew install --cask font-jetbrains-mono-nerd-font
```

### Ubuntu / WSL

```sh
sudo apt update
sudo apt install -y build-essential git curl unzip tar gzip ripgrep fd-find
```

Neovim, desde la versión estable oficial (el de `apt` puede ser anterior a 0.13; en ARM cambia `x86_64` por `arm64`).
Los mismos comandos sirven para actualizarlo:

```sh
curl -LO https://github.com/neovim/neovim/releases/latest/download/nvim-linux-x86_64.tar.gz
sudo rm -rf /opt/nvim-linux-x86_64
sudo tar -C /opt -xzf nvim-linux-x86_64.tar.gz
sudo ln -sf /opt/nvim-linux-x86_64/bin/nvim /usr/local/bin/nvim
rm nvim-linux-x86_64.tar.gz
nvim --version
```

- Sin `build-essential` la instalación falla con `Failed to compile parser` / `Failed to execute the C compiler`.
- **Node.js y npm:** tienen que ser los de Linux. Instala la LTS con [nvm](https://github.com/nvm-sh/nvm) o, si el
  Node de `apt` es reciente, añade también `sudo apt install -y npm`. Comprueba con `which node npm`: ninguno puede
  estar en `/mnt/c/...`.
- **npm de Windows en WSL:** si `vtsls`, `eslint`, `tailwindcss` o `jsonls` se cierran con `Cannot find module
  '.../mason/@.../bin/...'`, Mason instaló con el npm de Windows. Con el npm de Linux ya disponible, cierra Neovim y
  reinstala las herramientas:

  ```sh
  rm -rf ~/.local/share/nvim/mason
  nvim --headless +ToolsInstall +qa
  ```
- **lazygit** (`space g g`): si tu versión de Ubuntu no lo trae en `apt`, sigue sus
  [instrucciones](https://github.com/jesseduffield/lazygit#installation).
- **Iconos (WSL):** instala una [Nerd Font](https://www.nerdfonts.com) en Windows y selecciónala en la terminal.
- **Portapapeles:** si copiar hacia Windows no funciona, `sudo apt install wl-clipboard`.

### Clonar la configuración

Si ya hay algo en `~/.config/nvim`, apártalo antes: `mv ~/.config/nvim ~/.config/nvim.bak`.

```sh
git clone git@github.com:EugenioUrueta/nvim.git ~/.config/nvim
# sin clave SSH: git clone https://github.com/EugenioUrueta/nvim.git ~/.config/nvim
nvim --headless +ToolsInstall +qa          # primera vez, sin interfaz
```

## Estructura

```
init.lua
lua/config/    options, keymaps, autocmds, winbar, pack (hooks), languages (tabla), tools, picker_style, dashboard
lua/plugins/   ui, picker, git, completion, lsp, treesitter, format, dap, test, extras
lua/registry/  correcciones locales a paquetes de Mason
```

Al abrir `nvim` sin archivos sale la pantalla de inicio, con las teclas principales y algunos trucos
(`lua/config/dashboard.lua`).

Con la pantalla dividida, el nombre de cada archivo aparece encima de su panel y la barra superior se oculta
(salvo si hay varias pestañas); `lua/config/winbar.lua`.

## Atajos (líder = espacio)

| Atajo | Acción |
|---|---|
| `space space` / `space s g` / `space s w` | archivos / texto / palabra |
| `space e` | árbol (`a` crear, `r` renombrar, `d` borrar, `y` copiar, `p` pegar, `/` o `i` filtrar) |
| `space ,` / `space f r` / `space f p` / `space f c` | buffers / recientes / proyectos / esta config |
| `S-h` / `S-l` / `space b d` / `space b o` | buffer anterior / siguiente / cerrar / cerrar los demás |
| `C-h/j/k/l`, `space -`, `space \|`, `space w d` | moverse entre ventanas, dividir, cerrar |
| `C-s` / `space q q` | guardar / salir |
| `g d` / `g r` / `g I` / `g y` / `g D` / `K` | definición / referencias / implementación / tipo / declaración / ayuda |
| `space c a` / `c r` / `c o` / `c c` | acciones / renombrar / organizar imports / CodeLens |
| `space c f` / `space c d` / `]d` `[d` | formatear / diagnóstico de la línea / saltar entre diagnósticos |
| `space x x` / `x X` / `x q` / `x t` | diagnósticos / del buffer / quickfix / TODO |
| `space g g` / `g b` / `g f` / `g L` / `g l` | lazygit / blame / historial de archivo / de línea / del repo |
| `space g s` / `g d` | archivos modificados / diff |
| `]h` `[h`, `space g h s/r/p/b/B/d` | hunks: saltar, preparar, descartar, ver, blame, diff |
| `space s r` | buscar y reemplazar |
| `za` / `zM` / `zR` / `zr` / `zm` | plegar o abrir aquí / plegar todo / abrir todo / abrir un nivel / plegar un nivel |
| `space s b/d/s/S/k/h/t/R` | en el buffer / diagnósticos / símbolos / atajos / ayuda / TODO / repetir |
| `gsa` / `gsd` / `gsr` (`gsf`, `gsF`, `gsh`) | añadir / quitar / cambiar comillas, paréntesis o etiquetas |
| `yib` / `yab` | copiar lo de dentro / incluido el `()`, `[]` o `{}` (también `cib`, `dib`, `vib`; `q` = comillas) |
| `y` `p` `P`, `[y` `]y`, `space p` | copiar y pegar, ciclar el historial, verlo |
| `space d b/B/c/o/O/i/C/l/t/r/u/e` | depurar |
| `space t r/t/T/l/d/s/o/O/S/w` | tests |
| `space q s` / `q S` / `q l` / `q d` | restaurar sesión / elegir / última / no guardar |
| `space u C` | cambiar tema (se recuerda) |
| `space u f/d/h/w/m` | formato al guardar / diagnósticos / inlay hints / wrap / render Markdown |
| `space c p` / `space n` | vista previa de Markdown / avisos |

La caja de filtro del árbol solo se ve mientras escribes en ella (`Enter` o `/` vuelven a la lista; el filtro
se mantiene hasta que lo borres). El aspecto del árbol, los selectores y el resto de ventanas flotantes
(planas, sin líneas) está en `lua/config/picker_style.lua`.

**Multicursor** (nativo): `Q` pone o quita un cursor, `q=` hace que los movimientos se repitan en todos,
`gQ` los recupera, `Esc` (o `space m q`) los quita. Mientras hay cursores, blink.cmp está desactivado
(usa `C-n` / `C-p`) y `p`/`P` son los nativos.

## Formato al guardar

Solo se usa una herramienta si el proyecto la usa (se busca desde la carpeta del archivo hacia arriba):

| Herramienta | Al guardar actúa si hay |
|---|---|
| prettier | un `.prettierrc*` o `prettier.config.*`, o `prettier` en `package.json` (clave o dependencia) |
| csharpier | un `.csharpierrc*`, `csharpier` en `dotnet-tools.json` (o `.config/`) o `CSharpier.MsBuild` en un `.csproj` / `Directory.*.props` |
| stylua | un `stylua.toml`, `.stylua.toml` o `.editorconfig` |
| rustfmt, goimports | siempre (estándar del lenguaje) |
| jq | nunca |

El LSP solo formatea al guardar si hay `.editorconfig` y el filetype no tiene formateador (p. ej. Razor), o es
C# sin csharpier. En TS/JS los imports se organizan y ESLint arregla lo suyo antes, como siempre.

El formato manual (`space c f`, `gq`) no mira nada de esto: formatea siempre.

## Añadir un lenguaje

Una línea en `lua/config/languages.lua`:

```lua
python = { parsers = { "python" }, mason = { "basedpyright", "ruff" }, format = { python = { "ruff_format" } } },
```

Reinicia; lo que falte se instala solo. Cualquier servidor instalado desde `:Mason` se activa sin tocar nada.
Go está preparado y se activa cuando exista el ejecutable `go`.

## Actualizar y restaurar

**Traer los cambios del repo a un equipo ya instalado:**

```sh
cd ~/.config/nvim
git pull
nvim --headless +ToolsInstall +qa          # instala herramientas y parsers nuevos
```

Después abre `nvim`, ejecuta `:packupdate ++lockfile` y aplica con `:write` para dejar los plugins en las mismas
versiones que el repo. Si `git pull` se queja de `nvim-pack-lock.json`, descarta el cambio local con
`git restore nvim-pack-lock.json` y repite.

**Actualizar plugins y herramientas** (haz commit de `nvim-pack-lock.json` para llevarlo a otros equipos):

- Plugins: `:packupdate`, revisa los cambios y `:write` para aplicar (`:quit` descarta).
- Herramientas: `:Mason` y `U`. Parsers: `:TSUpdate`.
- Restaurar plugins: recupera la versión anterior de `nvim-pack-lock.json` (conviene versionar esta carpeta
  con git), reinicia y ejecuta `:packupdate ++offline ++lockfile`.
- Volver a la config antigua (si la conservas): `NVIM_APPNAME=nvim-lazyvim nvim`.

## Depurar .NET

`space d c` en un proyecto C# elige "Lanzar proyecto (compila antes)": usa el `.csproj` más cercano al buffer (o el
último elegido, o te deja elegir uno ejecutable del directorio), ejecuta `dotnet build -c Debug` sin bloquear el
editor (si falla, muestra los errores y no depura) y lanza la dll con la carpeta del proyecto como directorio de
trabajo. El entorno sale de `Properties/launchSettings.json` (perfil `Project`; si hay varios te pregunta y
recuerda la elección): variables, `applicationUrl` como `ASPNETCORE_URLS` y `commandLineArgs`. Sin ese fichero, un
proyecto Web arranca en `Development`. Con varios `TargetFramework` usa el `net` más alto. `space d l` repite y
vuelve a compilar. Hay también "Lanzar dll existente (sin compilar)" y "Adjuntar a proceso .NET".

## Notas

- **Depurar Rust** en macOS requiere activar el modo desarrollador una vez: `sudo DevToolsSecurity -enable`.
- **Rust**: `rust-analyzer` viene de rustup (`rustup component add rust-analyzer`).
- **Razor**: al guardar (con `.editorconfig`) se formatea, pero los `@using` no se reordenan.
- `lua/registry/` fija dos paquetes de Mason (`roslyn-language-server` y `netcoredbg` en arm64) porque los
  oficiales no sirven todavía. Quita la entrada cuando se arreglen; hasta entonces no se actualizan solos.

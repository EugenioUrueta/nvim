local opt = vim.opt

-- Búsqueda
opt.ignorecase = true -- ignora mayúsculas/minúsculas
opt.smartcase = true -- salvo que escribas una mayúscula
opt.inccommand = "nosplit"
opt.grepprg = "rg --vimgrep"
opt.grepformat = "%f:%l:%c:%m"

-- Portapapeles del sistema (permite copiar/pegar archivos entre instancias)
opt.clipboard = "unnamedplus"

-- Interfaz
opt.number = true
opt.relativenumber = true
opt.signcolumn = "yes"
opt.cursorline = true
opt.termguicolors = true
-- Flotantes sin líneas: un margen del color de su fondo (ver picker_style.lua)
opt.winborder = "solid"
opt.laststatus = 3
opt.showmode = false
opt.wrap = false
opt.linebreak = true
opt.scrolloff = 4
opt.sidescrolloff = 8
opt.splitright = true
opt.splitbelow = true
opt.splitkeep = "screen"
opt.mouse = "a"
opt.confirm = true
-- Plegado de funciones, métodos y clases según la sintaxis (za, zM, zR)
opt.foldmethod = "expr"
opt.foldexpr = "v:lua.vim.treesitter.foldexpr()"
opt.foldtext = "" -- la línea plegada conserva sus colores
opt.fillchars:append({ fold = " " })
opt.foldlevel = 99 -- al abrir un archivo, todo desplegado

-- Edición
opt.expandtab = true
opt.shiftwidth = 2
opt.tabstop = 2
opt.shiftround = true
opt.smartindent = true
opt.virtualedit = "block"
opt.undofile = true
opt.updatetime = 200
opt.timeoutlen = 300

-- ui2 (experimental): mensajes sin "Press ENTER" y abribles con g<
-- Si falla tras actualizar Neovim, borra estas líneas.
pcall(function()
  require("vim._core.ui2").enable()
end)

-- Plugins internos que no se usan (netrw lo sustituye el árbol de snacks)
for _, name in ipairs({ "netrw", "netrwPlugin", "gzip", "tarPlugin", "zipPlugin", "tutor_mode_plugin" }) do
  vim.g["loaded_" .. name] = 1
end

vim.g.autoformat = true -- formatear al guardar (<leader>uf)

vim.diagnostic.config({
  severity_sort = true,
  virtual_text = { spacing = 4, source = "if_many", prefix = "●" },
  float = { source = "if_many" },
  -- Al saltar con ]d / [d, mostrar el diagnóstico
  jump = {
    on_jump = function(diagnostic, bufnr)
      if diagnostic then
        vim.diagnostic.open_float({ bufnr = bufnr, scope = "cursor", focus = false })
      end
    end,
  },
  signs = {
    text = {
      [vim.diagnostic.severity.ERROR] = " ",
      [vim.diagnostic.severity.WARN] = " ",
      [vim.diagnostic.severity.HINT] = " ",
      [vim.diagnostic.severity.INFO] = " ",
    },
  },
})

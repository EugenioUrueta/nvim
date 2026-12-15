-- Config propia de Neovim 0.13 (vim.pack + LSP nativo). Ver README.md
vim.loader.enable()
vim.g.mapleader = " "
vim.g.maplocalleader = "\\"

require("config.options")
require("config.cmdline") -- línea de comandos flotante sobre ui2
require("config.messages") -- resultado de los comandos como avisos
require("config.pack") -- hooks de compilación: antes de cualquier vim.pack.add
require("config.keymaps")
require("config.autocmds")

-- El orden importa: ui primero (tema e iconos), mason/lsp antes de treesitter
for _, name in ipairs({ "ui", "picker", "git", "completion", "lsp", "treesitter", "format", "dap", "test", "extras" }) do
  require("plugins." .. name)
end

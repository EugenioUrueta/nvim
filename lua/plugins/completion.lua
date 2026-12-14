-- Autocompletado (blink.cmp 1.x) y snippets
require("config.pack").add({
  "rafamadriz/friendly-snippets",
  { src = "saghen/blink.cmp", version = vim.version.range("1.*") },
})

local mc_ns = vim.api.nvim_create_namespace("nvim.multicursor")

require("blink.cmp").setup({
  -- Con cursores múltiples se desactiva: al aceptar, duplicaba el texto en los cursores
  -- secundarios. El completado nativo (<C-n> / <C-p>) sigue funcionando.
  enabled = function()
    return #vim.api.nvim_buf_get_extmarks(0, mc_ns, 0, -1, { limit = 1 }) == 0
  end,
  keymap = { preset = "enter", ["<C-y>"] = { "select_and_accept" } },
  completion = {
    documentation = { auto_show = true, auto_show_delay_ms = 200 },
    accept = { auto_brackets = { enabled = true } },
  },
  signature = { enabled = true },
  -- Al escribir un comando (:) la lista de opciones aparece sola
  cmdline = {
    completion = {
      menu = {
        auto_show = function()
          return vim.fn.getcmdtype() == ":"
        end,
      },
    },
  },
  sources = { default = { "lsp", "path", "snippets", "buffer" } },
})

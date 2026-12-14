-- Edición, búsqueda y reemplazo, diagnósticos, markdown, portapapeles y sesiones
require("config.pack").add({
  "nvim-mini/mini.ai",
  "nvim-mini/mini.pairs",
  "nvim-mini/mini.surround",
  "nvim-lua/plenary.nvim",
  "folke/todo-comments.nvim",
  "folke/trouble.nvim",
  "MagicDuck/grug-far.nvim",
  "gbprod/yanky.nvim",
  "folke/persistence.nvim",
  "MeanderingProgrammer/render-markdown.nvim",
  "iamcco/markdown-preview.nvim",
})

local map = vim.keymap.set

require("mini.pairs").setup({ modes = { insert = true, command = false, terminal = false } })

-- ib/ab: cualquier paréntesis, corchete o llave; iq/aq: cualquier comilla.
-- an/in quedan nativos (selección incremental de 0.13)
require("mini.ai").setup({ n_lines = 500, mappings = { around_next = "", inside_next = "" } })

-- gs* para rodear: `s` queda nativo
require("mini.surround").setup({
  mappings = {
    add = "gsa",
    delete = "gsd",
    replace = "gsr",
    find = "gsf",
    find_left = "gsF",
    highlight = "gsh",
    suffix_last = "l",
    suffix_next = "n",
  },
})

require("todo-comments").setup({})
map("n", "<leader>st", function()
  Snacks.picker.todo_comments()
end, { desc = "Comentarios TODO" })

require("trouble").setup({})
map("n", "<leader>xx", "<Cmd>Trouble diagnostics toggle<CR>", { desc = "Diagnósticos" })
map("n", "<leader>xX", "<Cmd>Trouble diagnostics toggle filter.buf=0<CR>", { desc = "Diagnósticos del buffer" })
map("n", "<leader>xq", "<Cmd>Trouble qflist toggle<CR>", { desc = "Lista quickfix" })
map("n", "<leader>xt", "<Cmd>Trouble todo toggle<CR>", { desc = "Lista de TODO" })

-- Sus flotantes traen "rounded" fijo
local float = { border = "solid" }
require("grug-far").setup({ helpWindow = float, historyWindow = float, previewWindow = float })
map({ "n", "x" }, "<leader>sr", function()
  local ext = vim.bo.buftype == "" and vim.fn.expand("%:e")
  require("grug-far").open({
    transient = true,
    prefills = { filesFilter = ext and ext ~= "" and "*." .. ext or nil },
  })
end, { desc = "Buscar y reemplazar" })

require("yanky").setup({ highlight = { timer = 150 } })
map({ "n", "x" }, "y", "<Plug>(YankyYank)", { desc = "Copiar" })
-- Con cursores múltiples se usa el pegado nativo: el de yanky pega en todos lo
-- copiado por el cursor principal en vez de lo de cada uno
local mc_ns = vim.api.nvim_create_namespace("nvim.multicursor")
local function put(lhs, plug, desc)
  map({ "n", "x" }, lhs, function()
    local multi = #vim.api.nvim_buf_get_extmarks(0, mc_ns, 0, -1, { limit = 1 }) > 0
    return multi and lhs or plug
  end, { expr = true, remap = true, desc = desc })
end
put("p", "<Plug>(YankyPutAfter)", "Pegar después")
put("P", "<Plug>(YankyPutBefore)", "Pegar antes")
put("gp", "<Plug>(YankyGPutAfter)", "Pegar después (cursor al final)")
put("gP", "<Plug>(YankyGPutBefore)", "Pegar antes (cursor al final)")
map("n", "[y", "<Plug>(YankyCycleForward)", { desc = "Copia anterior del historial" })
map("n", "]y", "<Plug>(YankyCycleBackward)", { desc = "Copia siguiente del historial" })
map({ "n", "x" }, "<leader>p", function()
  Snacks.picker.yanky()
end, { desc = "Historial de copiado" })

require("persistence").setup({})
map("n", "<leader>qs", function()
  require("persistence").load()
end, { desc = "Restaurar sesión" })
map("n", "<leader>qS", function()
  require("persistence").select()
end, { desc = "Elegir sesión" })
map("n", "<leader>ql", function()
  require("persistence").load({ last = true })
end, { desc = "Última sesión" })
map("n", "<leader>qd", function()
  require("persistence").stop()
end, { desc = "No guardar esta sesión" })

require("render-markdown").setup({})
map("n", "<leader>um", "<Cmd>RenderMarkdown toggle<CR>", { desc = "Alternar render de Markdown" })

vim.g.mkdp_filetypes = { "markdown" }
map("n", "<leader>cp", "<Cmd>MarkdownPreviewToggle<CR>", { desc = "Vista previa de Markdown" })

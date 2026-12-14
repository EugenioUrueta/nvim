-- Atajos generales. Los de cada plugin viven junto a su configuración.
local map = vim.keymap.set

-- Fuera los `gr*` por defecto para que `gr` responda al instante
for _, lhs in ipairs({ "grn", "gra", "grx", "grr", "gri", "grt" }) do
  pcall(vim.keymap.del, "n", lhs)
end
pcall(vim.keymap.del, "x", "gra")

-- Multicursor nativo: `Q`, `gQ` y `q=` se quedan como vienen.
local clear_mc = "<Cmd>call nvim_buf_clear_namespace(0, nvim_create_namespace('nvim.multicursor'), 0, -1)<CR>"
map("n", "<Esc>", "<Cmd>nohlsearch<CR>" .. clear_mc, { desc = "Limpiar búsqueda y cursores múltiples" })
map("n", "<leader>mq", clear_mc, { desc = "Limpiar cursores múltiples" })

-- Ventanas
map("n", "<C-h>", "<C-w>h", { desc = "Ventana izquierda" })
map("n", "<C-j>", "<C-w>j", { desc = "Ventana abajo" })
map("n", "<C-k>", "<C-w>k", { desc = "Ventana arriba" })
map("n", "<C-l>", "<C-w>l", { desc = "Ventana derecha" })
map("n", "<leader>-", "<C-w>s", { desc = "Dividir abajo" })
map("n", "<leader>|", "<C-w>v", { desc = "Dividir a la derecha" })
map("n", "<leader>wd", "<C-w>c", { desc = "Cerrar ventana" })

-- Guardar y salir
map({ "n", "i", "x", "s" }, "<C-s>", "<Cmd>write<CR><Esc>", { desc = "Guardar" })
map("n", "<leader>qq", "<Cmd>qa<CR>", { desc = "Salir de todo" })

-- Indentar sin perder la selección
map("x", "<", "<gv")
map("x", ">", ">gv")

-- Diagnósticos
map("n", "<leader>cd", vim.diagnostic.open_float, { desc = "Diagnóstico de la línea" })
-- `]d` / `[d` (siguiente/anterior) son nativos; el flotante se configura en options.lua

-- Interruptores <leader>u
local function toggle(lhs, desc, get, set)
  map("n", lhs, function()
    local value = not get()
    set(value)
    vim.notify(desc .. (value and ": activado" or ": desactivado"))
  end, { desc = "Alternar " .. desc })
end

toggle("<leader>uf", "formato al guardar", function()
  return vim.g.autoformat
end, function(v)
  vim.g.autoformat = v
end)
toggle("<leader>ud", "diagnósticos", vim.diagnostic.is_enabled, vim.diagnostic.enable)
toggle("<leader>uh", "pistas en línea", vim.lsp.inlay_hint.is_enabled, vim.lsp.inlay_hint.enable)
toggle("<leader>uw", "ajuste de línea", function()
  return vim.wo.wrap
end, function(v)
  vim.wo.wrap = v
end)

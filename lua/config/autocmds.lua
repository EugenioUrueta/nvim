local function augroup(name)
  return vim.api.nvim_create_augroup("user_" .. name, { clear = true })
end
local autocmd = vim.api.nvim_create_autocmd

-- Wrap para leer con fluidez, sin corrector ortográfico
autocmd("FileType", {
  group = augroup("wrap_nospell"),
  pattern = { "text", "plaintex", "typst", "gitcommit", "markdown", "markdown.mdx" },
  callback = function()
    vim.opt_local.wrap = true
    vim.opt_local.spell = false
  end,
})

-- Sin diagnósticos en Markdown
autocmd("FileType", {
  group = augroup("markdown_no_diagnostics"),
  pattern = { "markdown", "markdown.mdx" },
  callback = function(ev)
    vim.diagnostic.enable(false, { bufnr = ev.buf })
  end,
})

-- La línea entre paneles toma un tono del propio tema (en kanagawa, sumiInk6). Solo cambia
-- el color del texto: el fondo que define cada tema se conserva. Los flotantes, en picker_style.lua
local function split_borders()
  local hl = vim.api.nvim_get_hl(0, { name = "WinSeparator", link = false })
  hl.fg, hl.bold = vim.api.nvim_get_hl(0, { name = "NonText", link = false }).fg, false
  vim.api.nvim_set_hl(0, "WinSeparator", hl)
end
autocmd("ColorScheme", { group = augroup("split_borders"), callback = split_borders })

-- Volver a la última posición del cursor
autocmd("BufReadPost", {
  group = augroup("last_position"),
  callback = function(ev)
    local mark = vim.api.nvim_buf_get_mark(ev.buf, '"')
    local lines = vim.api.nvim_buf_line_count(ev.buf)
    if vim.bo[ev.buf].filetype ~= "gitcommit" and mark[1] > 0 and mark[1] <= lines then
      pcall(vim.api.nvim_win_set_cursor, 0, mark)
    end
  end,
})

-- Crear las carpetas que falten al guardar
autocmd("BufWritePre", {
  group = augroup("mkdir"),
  callback = function(ev)
    if not ev.match:match("^%w%w+:[\\/][\\/]") then
      vim.fn.mkdir(vim.fn.fnamemodify(ev.match, ":p:h"), "p")
    end
  end,
})

-- Reajustar splits al cambiar el tamaño del terminal
autocmd("VimResized", { group = augroup("resize"), command = "wincmd =" })

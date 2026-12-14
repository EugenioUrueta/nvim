-- Formateo e imports al guardar
require("config.pack").add({ "stevearc/conform.nvim" })

local conform = require("conform")
conform.setup({
  formatters_by_ft = require("config.tools").formatters_by_ft,
  default_format_opts = { lsp_format = "fallback", timeout_ms = 10000 },
})
-- conform ya prefiere el prettier de node_modules del proyecto

local ts_filetypes = { typescript = true, typescriptreact = true, javascript = true, javascriptreact = true }

-- Organizar imports con vtsls de forma síncrona (también borra los no usados)
local function organize_imports(buf)
  local client = vim.lsp.get_clients({ bufnr = buf, name = "vtsls" })[1]
  if not client then
    return
  end
  local response = client:request_sync("textDocument/codeAction", {
    textDocument = vim.lsp.util.make_text_document_params(buf),
    range = {
      start = { line = 0, character = 0 },
      ["end"] = { line = vim.api.nvim_buf_line_count(buf), character = 0 },
    },
    context = { only = { "source.organizeImports" }, diagnostics = {} },
  }, 3000, buf)
  for _, action in ipairs(response and response.result or {}) do
    -- vtsls devuelve la acción sin edición: hay que resolverla
    if not action.edit and not action.command then
      local resolved = client:request_sync("codeAction/resolve", action, 3000, buf)
      action = resolved and resolved.result or action
    end
    if action.edit then
      vim.lsp.util.apply_workspace_edit(action.edit, client.offset_encoding)
    end
    local command = type(action.command) == "table" and action.command or (action.command and action)
    if command then
      client:request_sync(
        "workspace/executeCommand",
        { command = command.command, arguments = command.arguments },
        3000,
        buf
      )
    end
  end
end

local function eslint_fix(buf)
  if vim.lsp.get_clients({ bufnr = buf, name = "eslint" })[1] then
    vim.api.nvim_buf_call(buf, function()
      vim.cmd("silent! LspEslintFixAll")
    end)
  end
end

vim.api.nvim_create_autocmd("BufWritePre", {
  group = vim.api.nvim_create_augroup("user_format", { clear = true }),
  -- nested: Razor crea un buffer HTML virtual al formatear y necesita sus autocmds para conectar html-lsp
  nested = true,
  callback = function(ev)
    if not vim.g.autoformat or vim.bo[ev.buf].buftype ~= "" or vim.bo[ev.buf].filetype == "bigfile" then
      return
    end
    -- Orden: imports -> eslint -> formateador
    if ts_filetypes[vim.bo[ev.buf].filetype] then
      organize_imports(ev.buf)
      eslint_fix(ev.buf)
    end
    conform.format({ bufnr = ev.buf })
  end,
})

vim.keymap.set({ "n", "x" }, "<leader>cf", function()
  conform.format()
end, { desc = "Formatear" })
vim.o.formatexpr = "v:lua.require'conform'.formatexpr()"

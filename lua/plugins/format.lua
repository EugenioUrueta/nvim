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

-- Al guardar, cada herramienta solo actúa si el proyecto la usa, para no reescribir archivos
-- enteros en repos ajenos a ella. El formato manual (<leader>cf, gq) no se filtra.

-- Archivos con esos nombres en `dir` y en las carpetas superiores
local function find_up(dir, names)
  return vim.fs.find(names, { path = dir, upward = true, type = "file", limit = math.huge })
end

-- ¿Alguno de ellos tiene un contenido que cumpla `test`?
local function any_up(dir, names, test)
  return vim.iter(find_up(dir, names)):any(function(path)
    local ok, lines = pcall(vim.fn.readfile, path)
    return ok and test(table.concat(lines, "\n"))
  end)
end

local function has_file(...)
  local names = { ... }
  return function(dir)
    return #find_up(dir, names) > 0
  end
end

local has_editorconfig = has_file(".editorconfig")

local prettier_configs = { ".prettierrc" }
for _, ext in ipairs({ "json", "json5", "yaml", "yml", "toml", "js", "mjs", "cjs", "ts", "mts", "cts" }) do
  table.insert(prettier_configs, ".prettierrc." .. ext)
end
for _, ext in ipairs({ "js", "mjs", "cjs", "ts", "mts", "cts" }) do
  table.insert(prettier_configs, "prettier.config." .. ext)
end
local has_prettier_config = has_file(unpack(prettier_configs))

-- Clave "prettier" o prettier entre las dependencias
local function prettier_in_package(text)
  local ok, pkg = pcall(vim.json.decode, text)
  if not ok or type(pkg) ~= "table" then
    return false
  end
  local function listed(deps)
    return type(deps) == "table" and deps.prettier ~= nil
  end
  return pkg.prettier ~= nil or listed(pkg.dependencies) or listed(pkg.devDependencies)
end

local has_csharpierrc = has_file(".csharpierrc", ".csharpierrc.json", ".csharpierrc.yaml", ".csharpierrc.yml")

local function is_msbuild_file(name)
  return name:match("%.csproj$") ~= nil or name:match("^Directory%..*%.props$") ~= nil
end

-- Formateadores condicionados al proyecto; los que no están aquí (rustfmt, goimports) actúan siempre
local used_by_project = {
  prettier = function(dir)
    return has_prettier_config(dir) or any_up(dir, { "package.json" }, prettier_in_package)
  end,
  jq = function()
    return false
  end,
  csharpier = function(dir)
    return has_csharpierrc(dir)
      or any_up(dir, { ".config/dotnet-tools.json", "dotnet-tools.json" }, function(text)
        return text:lower():find("csharpier", 1, true) ~= nil
      end)
      or any_up(dir, is_msbuild_file, function(text)
        return text:find("CSharpier.MsBuild", 1, true) ~= nil
      end)
  end,
  ktlint = has_editorconfig,
  stylua = has_file("stylua.toml", ".stylua.toml", ".editorconfig"),
}

local function format_on_save(buf)
  local dir = vim.fs.dirname(vim.api.nvim_buf_get_name(buf))
  local configured = conform.list_formatters_for_buffer(buf)
  local formatters = vim.tbl_filter(function(name)
    local used = used_by_project[name]
    return not used or used(dir)
  end, configured)

  if #formatters > 0 then
    conform.format({ bufnr = buf, formatters = formatters, lsp_format = "never" })
  elseif (#configured == 0 or vim.tbl_contains(configured, "csharpier")) and has_editorconfig(dir) then
    -- El LSP solo si no hay formateador para el filetype (o es C# sin csharpier): así no
    -- reescribe por su cuenta lo que se acaba de decidir no formatear
    conform.format({ bufnr = buf, formatters = {}, lsp_format = "fallback" })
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
    format_on_save(ev.buf)
  end,
})

vim.keymap.set({ "n", "x" }, "<leader>cf", function()
  conform.format()
end, { desc = "Formatear" })
vim.o.formatexpr = "v:lua.require'conform'.formatexpr()"

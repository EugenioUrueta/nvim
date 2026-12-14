-- Deriva de languages.lua las listas que usan mason, treesitter y conform
local M = {}
M.parsers, M.mason, M.formatters_by_ft = {}, {}, {}

for _, lang in pairs(require("config.languages")) do
  -- Los parsers no dependen del ejecutable: resaltan aunque falte la herramienta
  vim.list_extend(M.parsers, lang.parsers or {})
  if not lang.requires or vim.fn.executable(lang.requires) == 1 then
    vim.list_extend(M.mason, lang.mason or {})
    M.formatters_by_ft = vim.tbl_extend("force", M.formatters_by_ft, lang.format or {})
  end
end

---Instala los paquetes de Mason que falten. Llama a `done` al terminar.
function M.install_mason(done)
  local registry = require("mason-registry")
  registry.refresh(vim.schedule_wrap(function()
    local pending = 1
    local function step()
      pending = pending - 1
      if pending == 0 and done then
        done()
      end
    end
    for _, name in ipairs(M.mason) do
      local ok, pkg = pcall(registry.get_package, name)
      if not ok then
        vim.notify("Mason: no existe el paquete " .. name, vim.log.levels.WARN)
      elseif not pkg:is_installed() and not pkg:is_installing() then
        pending = pending + 1
        pkg:install(
          {},
          vim.schedule_wrap(function(success)
            if not success then
              vim.notify("Mason: fallo al instalar " .. name, vim.log.levels.ERROR)
            end
            step()
          end)
        )
      end
    end
    step()
  end))
end

---Instala parsers que falten (necesita tree-sitter-cli, de Mason)
function M.install_parsers()
  return require("nvim-treesitter").install(M.parsers)
end

---Instalación completa y bloqueante: `nvim --headless +ToolsInstall +qa`
function M.install_sync()
  local mason_done = false
  M.install_mason(function()
    mason_done = true
  end)
  assert(
    vim.wait(900000, function()
      return mason_done
    end, 200),
    "Mason: tiempo agotado"
  )
  M.install_parsers():wait(900000)
  local registry = require("mason-registry")
  for _, name in ipairs(M.mason) do
    if not registry.is_installed(name) then
      io.stderr:write("Mason: sin instalar " .. name .. " (ver :MasonLog)\n")
    end
  end

  -- Binario del buscador difuso de blink.cmp
  local blink_done = false
  require("blink.cmp.fuzzy.download").ensure_downloaded(function(err)
    if err then
      vim.notify("blink.cmp: " .. tostring(err), vim.log.levels.ERROR)
    end
    blink_done = true
  end)
  vim.wait(120000, function()
    return blink_done
  end, 100)
end

return M

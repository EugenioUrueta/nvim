-- Pantalla de inicio (snacks.dashboard): la intro nativa (logo y versión) con
-- atajos útiles en lugar de la ayuda

local width = 50

-- En terminales bajas se quitan primero los trucos y después el logo
local function min_lines(lines)
  return function()
    return vim.o.lines >= lines
  end
end

local function centered(text, hl, extra)
  return vim.tbl_extend("force", { align = "center", text = { { text, hl = hl } } }, extra or {})
end

-- Fila accionable: tecla en el inicio, descripción y atajo global
local function key(lhs, desc, global, action)
  return {
    key = lhs,
    action = action,
    text = {
      { lhs, hl = "key", width = 4 },
      { desc, hl = "Normal", width = width - 19 },
      { global or "", hl = "Comment", width = 15, align = "right" },
    },
  }
end

local function tip(keys, desc)
  return {
    enabled = min_lines(26),
    text = {
      { keys, hl = "key", width = 18 },
      { desc, hl = "Comment", width = width - 18 },
    },
  }
end

local function restore_session()
  local persistence = require("persistence")
  local current, fallback = persistence.current(), persistence.current({ branch = false })
  if vim.fn.filereadable(current) == 0 and vim.fn.filereadable(fallback) == 0 then
    return vim.notify("No hay ninguna sesión guardada para esta carpeta")
  end
  persistence.load()
end

local version = vim.version()

return {
  width = width,
  sections = {
    {
      enabled = min_lines(18),
      align = "center",
      padding = 1,
      text = {
        { "│", hl = "Function" },
        { " ╲ ││\n", hl = "String" },
        { "││", hl = "Function" },
        { "╲╲││\n", hl = "String" },
        { "││", hl = "Function" },
        { " ╲ │", hl = "String" },
      },
    },
    centered(("NVIM v%d.%d.%d"):format(version.major, version.minor, version.patch), "String"),
    centered(("─"):rep(width), "NonText", { padding = 1 }),
    {
      padding = 1,
      key("f", "Buscar archivos", "espacio espacio", function()
        Snacks.picker.files()
      end),
      key("g", "Buscar texto", "espacio s g", function()
        Snacks.picker.grep()
      end),
      key("r", "Archivos recientes", "espacio f r", function()
        Snacks.picker.recent()
      end),
      key("e", "Árbol de archivos", "espacio e", function()
        Snacks.explorer()
      end),
      key("l", "Lazygit", "espacio g g", function()
        Snacks.lazygit()
      end),
      key("s", "Restaurar sesión", "espacio q s", restore_session),
      key("t", "Cambiar tema", "espacio u C", function()
        Snacks.picker.colorschemes()
      end),
      key("n", "Archivo nuevo", nil, ":enew | startinsert"),
      key("q", "Salir", "espacio q q", ":qa"),
    },
    centered("Trucos", "title", { enabled = min_lines(26) }),
    tip("gd / gr", "definición / referencias"),
    tip("za / zM / zR", "plegar aquí / todo / abrir todo"),
    tip("yib", "copiar lo de dentro de () [] {}"),
    tip("gsa / gsd / gsr", "rodeo: poner / quitar / cambiar"),
    tip("Q", "multicursor: poner o quitar"),
    tip("espacio s k", "ver todos los atajos"),
  },
}

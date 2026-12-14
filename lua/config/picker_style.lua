-- Aspecto de snacks.picker: selectores "planos" (zonas por color de fondo, sin
-- líneas) y árbol limpio (sin caja de búsqueda, guías ni contador). El resto de
-- ventanas flotantes toma aquí los mismos colores
local M = {}

-- Colores: se derivan del tema activo mezclando su fondo con su texto
local function highlights()
  local function get(name)
    return vim.api.nvim_get_hl(0, { name = name, link = false })
  end
  local normal = get("Normal")
  local bg, fg = normal.bg or get("NormalFloat").bg, normal.fg
  if not (bg and fg) then
    return
  end
  local function mix(amount)
    local ret = 0
    for _, shift in ipairs({ 16, 8, 0 }) do
      local a = bit.band(bit.rshift(bg, shift), 0xff)
      local b = bit.band(bit.rshift(fg, shift), 0xff)
      ret = ret + bit.lshift(math.floor(a + (b - a) * amount + 0.5), shift)
    end
    return ret
  end
  local function set(name, hl)
    vim.api.nvim_set_hl(0, "SnacksPicker" .. name, hl)
  end

  local zones = { Preview = mix(0.02), List = mix(0.07), Input = mix(0.13) }
  for name, color in pairs(zones) do
    set(name, { fg = fg, bg = color })
    set(name .. "Border", { fg = color, bg = color })
  end
  set("", { fg = fg, bg = zones.List })
  set("Box", { fg = fg, bg = zones.List })
  set("Border", { fg = zones.List, bg = zones.List })
  set("BoxBorder", { fg = zones.List, bg = zones.List })
  set("ListCursorLine", { bg = mix(0.18) })
  set("Gutter", { fg = get("NonText").fg })
  set("InputTitle", { fg = bg, bg = get("Function").fg or fg, bold = true })
  set("PreviewTitle", { fg = bg, bg = get("String").fg or fg, bold = true })
  set("ListTitle", { fg = get("Title").fg or fg, bg = zones.List, bold = true })
  -- El resto de flotantes (hover, diagnósticos, which-key, Mason, blink...), igual: zona
  -- plana, borde "solid" del color del fondo y el título como etiqueta
  local hl = vim.api.nvim_set_hl
  hl(0, "NormalFloat", { fg = fg, bg = zones.List })
  hl(0, "FloatBorder", { fg = zones.List, bg = zones.List })
  hl(0, "FloatTitle", { fg = bg, bg = get("Function").fg or fg, bold = true })
  hl(0, "FloatFooter", { fg = get("NonText").fg, bg = zones.List })
  -- Grupos propios de plugins que algunos temas definen aparte
  for group, link in pairs({
    WhichKeyNormal = "NormalFloat",
    WhichKeyBorder = "FloatBorder",
    WhichKeyTitle = "FloatTitle",
    BlinkCmpMenuBorder = "FloatBorder",
    BlinkCmpDoc = "NormalFloat",
    BlinkCmpDocBorder = "FloatBorder",
    BlinkCmpSignatureHelp = "NormalFloat",
    BlinkCmpSignatureHelpBorder = "FloatBorder",
    MasonNormal = "NormalFloat",
    NeotestBorder = "FloatBorder",
    DapUIFloatNormal = "NormalFloat",
    DapUIFloatBorder = "FloatBorder",
  }) do
    hl(0, group, { link = link })
  end
  hl(0, "BlinkCmpDocSeparator", { fg = get("NonText").fg, bg = zones.List })
  -- El menú de autocompletado, como la lista de resultados
  vim.api.nvim_set_hl(0, "BlinkCmpMenu", { fg = fg, bg = zones.List })
  vim.api.nvim_set_hl(0, "BlinkCmpMenuSelection", { bg = mix(0.18), bold = true })
  -- Avisos flotantes: zona plana, y el título como etiqueta del color de su nivel
  for level, group in pairs({
    Error = "DiagnosticError",
    Warn = "DiagnosticWarn",
    Info = "DiagnosticInfo",
    Debug = "NonText",
    Trace = "NonText",
  }) do
    local color = get(group).fg or fg
    vim.api.nvim_set_hl(0, "SnacksNotifier" .. level, { fg = fg, bg = zones.List })
    vim.api.nvim_set_hl(0, "SnacksNotifierBorder" .. level, { fg = zones.List, bg = zones.List })
    vim.api.nvim_set_hl(0, "SnacksNotifierFooter" .. level, { fg = color, bg = zones.List })
    vim.api.nvim_set_hl(0, "UserNotifyTitle" .. level, { fg = bg, bg = color, bold = true })
  end
  -- Título del árbol (va en la caja, no en una ventana)
  set("Title", { fg = get("Title").fg or fg, bg = zones.List, bold = true })
  -- El árbol, del mismo fondo que los archivos abiertos
  hl(0, "UserTree", { fg = fg, bg = bg })
  hl(0, "UserTreeBorder", { fg = bg, bg = bg })
  hl(0, "UserTreeTitle", { fg = get("Title").fg or fg, bg = bg, bold = true })
end

function M.apply_highlights()
  -- El margen (números, signos) toma el fondo de su zona: kanagawa le pone uno propio
  local winhl = Snacks.picker.highlight.winhl
  Snacks.picker.highlight.winhl = function(...)
    local gutter = "SnacksPickerGutter"
    return winhl(...) .. (",LineNr:%s,SignColumn:%s,CursorLineSign:%s"):format(gutter, gutter, gutter)
  end
  vim.api.nvim_create_autocmd("ColorScheme", {
    group = vim.api.nvim_create_augroup("user_picker_style", { clear = true }),
    callback = highlights,
  })
  highlights()
end

-- Sustituyen a los presets de snacks. Ojo: `layout` reemplaza al original
-- entero (no se mezcla), así que aquí va todo lo que necesita.
local input = { win = "input", height = 1, border = "solid", title = "{title} {live} {flags}", title_pos = "center" }
local list = { win = "list", border = "solid", title = " Resultados ", title_pos = "center" }
local function preview(opts)
  return vim.tbl_extend("force", { win = "preview", title = "{preview}", border = "solid", title_pos = "center" }, opts)
end
-- Disposición en columna (entrada, lista y vista previa)
local function column(opts, preview_height)
  return {
    layout = vim.tbl_extend("force", { box = "vertical", border = "none", backdrop = false }, opts, {
      input,
      list,
      preview({ height = preview_height }),
    }),
  }
end

M.layouts = {
  -- Terminal ancho: entrada y lista a la izquierda, vista previa a la derecha
  default = {
    layout = {
      box = "horizontal",
      width = 0.85,
      height = 0.85,
      border = "none",
      { box = "vertical", border = "none", input, list },
      preview({ width = 0.55 }),
    },
  },
  -- Terminal estrecho (menos de 120 columnas) y selector de temas
  vertical = column({ width = 0.9, min_width = 60, height = 0.9 }, 0.45),
  vscode = column({ row = 1, width = 0.4, min_width = 80, height = 0.4 }, 0.4),
  -- vim.ui.select: la altura de la lista la calcula snacks
  select = column({ width = 0.5, min_width = 60, max_width = 100, height = 0.4, min_height = 2 }, 0.4),
  -- Búsqueda en el buffer, abajo
  ivy = {
    layout = {
      box = "vertical",
      border = "none",
      backdrop = false,
      row = -1,
      width = 0,
      height = 0.4,
      input,
      {
        box = "horizontal",
        { win = "list", border = "none" },
        preview({ width = 0.6 }),
      },
    },
  },
}
M.layouts.select.layout[2] = { win = "list", border = "solid" }

-- Ventanas sueltas de snacks (historial de avisos, cuadro de entrada), igual que los selectores
local function flat(zone)
  local winhl = "Normal:SnacksPicker%s,NormalFloat:SnacksPicker%s,FloatBorder:SnacksPicker%sBorder"
  return winhl:format(zone, zone, zone) .. ",FloatTitle:SnacksPickerInputTitle,CursorLine:SnacksPickerListCursorLine"
end
-- Como el estilo "compact" de snacks, pero con la etiqueta de arriba
function M.notification(buf, notif, ctx)
  local title = vim.trim(notif.icon .. " " .. (notif.title or ""))
  if title ~= "" then
    local level = notif.level:sub(1, 1):upper() .. notif.level:sub(2)
    ctx.opts.title = { { " " .. title .. " ", "UserNotifyTitle" .. level } }
    ctx.opts.title_pos = "center"
  end
  -- El margen izquierdo, del mismo fondo que el resto
  ctx.opts.wo.winhighlight = ctx.opts.wo.winhighlight .. (",LineNr:%s,SignColumn:%s"):format(ctx.hl.msg, ctx.hl.msg)
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, vim.split(notif.msg, "\n"))
end

M.styles = {
  notification = { border = "solid", wo = { winblend = 0 } },
  notification_history = {
    border = "solid",
    title = " Historial de avisos ",
    minimal = true,
    wo = { winhighlight = flat("List") },
  },
  input = { border = "solid", wo = { winhighlight = flat("Input") } },
}

local tree_winhl = "Normal:UserTree,NormalFloat:UserTree,FloatBorder:UserTreeBorder"
-- La lista necesita además lo que snacks pone por defecto: esto lo sustituye entero
local tree_list_winhl = tree_winhl
  .. ",CursorLine:SnacksPickerListCursorLine"
  .. ",LineNr:SnacksPickerGutter,SignColumn:SnacksPickerGutter,CursorLineSign:SnacksPickerGutter"

-- El árbol usa como título el nombre de la carpeta del proyecto
local function folder_title(picker)
  local name = vim.fs.basename(picker:cwd())
  if picker.title ~= name then
    picker.title = name
    picker:update_titles()
  end
end

M.explorer = {
  -- Sin líneas de guía: solo sangría (la carpeta abierta/cerrada la marca el icono)
  icons = { tree = { vertical = "  ", middle = "  ", last = "  " } },
  layout = {
    preview = false,
    hidden = { "input" }, -- aparece con `/` o `i`
    layout = {
      backdrop = false,
      width = 40,
      min_width = 40,
      height = 0,
      position = "left",
      box = "vertical",
      -- Borde solo arriba y en blanco: sitio para el título
      border = { "", " ", "", "", "", "", "", "" },
      title = "{title}",
      title_pos = "center",
      wo = { winhighlight = tree_winhl .. ",FloatTitle:UserTreeTitle" },
      { win = "input", height = 1, border = "none" },
      { win = "list", border = "none", wo = { winhighlight = tree_list_winhl } },
      { win = "preview", title = "{preview}", height = 0.4, border = "top" },
    },
  },
  on_change = folder_title,
  on_show = function(picker)
    picker.input.update = function() end -- sin contador de resultados
    folder_title(picker)
    -- Ocultar la caja de búsqueda al salir de ella
    picker.input.win:on("WinLeave", function()
      vim.schedule(function()
        if not picker.closed then
          picker:toggle("input", { enable = false })
        end
      end)
    end, { buf = true })
  end,
}

return M

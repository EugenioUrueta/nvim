-- Línea de comandos flotante y centrada, montada sobre ui2 (sin noice).
-- Solo para ":" y "="; las búsquedas (/ ?), input() y confirm() siguen abajo.
-- ui2 es experimental: si cambia su API, la línea de comandos vuelve a salir abajo.
local ok, ui = pcall(require, "vim._core.ui2")
local ok_cmd, cmdline = pcall(require, "vim._core.ui2.cmdline")
if not (ok and ok_cmd and cmdline.cmdline_show and cmdline.cmdline_hide) then
  return
end

local api = vim.api
local floating -- { win, winhighlight, title, col, width } mientras la caja está en el centro

-- Devuelve la ventana de ui2 a la línea de abajo, donde también salen los mensajes
local function dock()
  local state = floating
  floating, vim.g.ui_cmdline_pos = nil, nil
  if state and api.nvim_win_is_valid(state.win) then
    vim.wo[state.win][0].winhighlight = state.winhighlight
    local height = math.max(ui.cmdheight, 1)
    local cfg = { relative = "laststatus", row = 1, col = 0, width = 10000, height = height, border = "none" }
    api.nvim_win_set_config(state.win, cfg)
  end
end

local function float(title)
  local win = ui.wins.cmd
  if not floating or floating.win ~= win then
    floating = { win = win, winhighlight = vim.wo[win].winhighlight }
    -- Mismo aspecto que la caja de búsqueda de los selectores (ver picker_style.lua)
    local hl = floating.winhighlight:gsub("Normal:MsgArea", "Normal:SnacksPickerInput")
    vim.wo[win][0].winhighlight = hl .. ",FloatBorder:SnacksPickerInputBorder,FloatTitle:SnacksPickerInputTitle"
  end
  floating.title = title

  local width = math.max(1, math.min(math.max(60, math.floor(vim.o.columns * 0.4)), vim.o.columns - 4))
  -- Una fila por encima del centro: así queda más sitio debajo y el menú de blink no tapa la caja
  local row = math.max(0, math.floor((vim.o.lines - 5) / 2))
  local col = math.max(0, math.floor((vim.o.columns - width - 2) / 2))
  local cfg = { relative = "editor", row = row, col = col, width = width }
  cfg.border, cfg.title, cfg.title_pos = "solid", title, "center"
  api.nvim_win_set_config(win, cfg)
  local height = api.nvim_win_text_height(win, {}).all
  api.nvim_win_set_config(win, { height = height })

  -- blink.cmp coloca su menú con esto: fila (desde 1) del borde inferior y columna del texto
  vim.g.ui_cmdline_pos = { row + height + 2, col + 1 }
  floating.col, floating.width = col, width + 2 -- +2: el borde de la caja
end

local show, hide = cmdline.cmdline_show, cmdline.cmdline_hide

cmdline.cmdline_show = function(content, pos, firstc, prompt, ...)
  show(content, pos, firstc, prompt, ...)
  local done = pcall(function()
    -- srow > 0: bloque de varias líneas (p. ej. :function), se queda abajo
    if (firstc ~= ":" and firstc ~= "=") or cmdline.srow > 0 then
      return dock()
    end
    local text = ""
    for _, chunk in ipairs(content) do
      text = text .. chunk[2]
    end
    local lua = firstc == ":" and (text:match("^lua%f[%A]") or text:match("^="))
    float(firstc == "=" and " Expresión " or lua and " Lua " or " Comando ")
  end)
  if not done then
    pcall(dock)
  end
end

cmdline.cmdline_hide = function(level, ...)
  -- Con level > 1 se vuelve a la línea de comandos anterior (p. ej. tras <C-r>=)
  if level <= (vim.fn.getcmdwintype() == "" and 1 or 2) then
    pcall(dock)
  end
  return hide(level, ...)
end

local group = api.nvim_create_augroup("user_cmdline", { clear = true })

-- La lista de blink, con el mismo ancho que la caja y justo debajo de ella
api.nvim_create_autocmd("User", {
  group = group,
  pattern = "BlinkCmpMenuPositionUpdate",
  callback = function()
    if not (floating and floating.col) then
      return
    end
    pcall(function()
      local menu = require("blink.cmp.completion.windows.menu")
      local win = menu.win:get_win()
      local row = api.nvim_win_get_config(win).row
      -- El ancho no incluye el borde del menú
      local width = floating.width - menu.win:get_border_size().horizontal
      api.nvim_win_set_config(win, { relative = "editor", row = row, col = floating.col, width = width })
      if menu.win.scrollbar then
        menu.win.scrollbar:update(win)
      end
    end)
  end,
})

api.nvim_create_autocmd("VimResized", {
  group = group,
  callback = function()
    if floating and api.nvim_win_is_valid(floating.win) then
      -- Programado: ui2 recoloca antes sus propias ventanas
      vim.schedule(function()
        if floating and pcall(float, floating.title) then
          -- blink no recoloca su menú solo al cambiar el tamaño
          pcall(function()
            require("blink.cmp.completion.windows.menu").update_position()
          end)
          api.nvim__redraw({ flush = true, cursor = true, win = floating.win })
        end
      end)
    end
  end,
})

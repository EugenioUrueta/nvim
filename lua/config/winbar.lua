-- Con la pantalla dividida (2 o más ventanas de archivo) el nombre va encima de cada
-- panel (winbar) y se oculta la barra de buffers; con una sola, todo como siempre.
-- bufferline se configura con `auto_toggle_bufferline = false`: `showtabline` se decide aquí.
local WINBAR = "%{%v:lua.require'config.winbar'.render()%}"

local M = {}

local function is_file_win(win)
  local bt = vim.bo[vim.api.nvim_win_get_buf(win)].buftype
  return vim.api.nvim_win_get_config(win).relative == "" and (bt == "" or bt == "help")
end

local function file_wins()
  return vim.tbl_filter(is_file_win, vim.api.nvim_tabpage_list_wins(0))
end

-- Las carpetas justas para distinguirlo de otros archivos abiertos con el mismo nombre
local function folder(buf)
  local name = vim.api.nvim_buf_get_name(buf)
  local tail = vim.fs.basename(name)
  local twins = {}
  for _, win in ipairs(file_wins()) do
    local other = vim.api.nvim_buf_get_name(vim.api.nvim_win_get_buf(win))
    if other ~= name and vim.fs.basename(other) == tail then
      table.insert(twins, other)
    end
  end
  if #twins == 0 then
    return ""
  end
  local parts = vim.split(vim.fs.dirname(name), "/", { trimempty = true })
  local dir = ""
  for i = #parts, 1, -1 do
    dir = dir == "" and parts[i] or parts[i] .. "/" .. dir
    local suffix = "/" .. dir .. "/" .. tail
    if not vim.iter(twins):any(function(other)
      return vim.endswith(other, suffix)
    end) then
      break
    end
  end
  return dir
end

-- Se evalúa dentro de cada ventana: la actual es la que se está dibujando
function M.render()
  local buf = vim.api.nvim_get_current_buf()
  local focused = vim.api.nvim_get_current_win() == tonumber(vim.g.actual_curwin)
  local name = vim.fs.basename(vim.api.nvim_buf_get_name(buf))
  name = name ~= "" and name or "[Sin nombre]"
  local icon, icon_hl = MiniIcons.get("file", name)
  local function esc(text)
    return (text:gsub("%%", "%%%%"))
  end

  local out = focused and ("%#UserWinbarMark#▎%#" .. icon_hl .. "#") or " %#UserWinbarNC#"
  out = out .. icon .. " " .. (focused and "%#UserWinbar#" or "%#UserWinbarNC#") .. esc(name)
  if vim.bo[buf].modified then
    out = out .. " %#UserWinbarModified#●"
  end
  local dir = folder(buf)
  if dir ~= "" then
    out = out .. " %<%#UserWinbarDir#" .. esc(dir)
  end
  return out .. "%*"
end

local function update()
  local split = #file_wins() >= 2
  local dashboard = false
  for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    local want = split and is_file_win(win) and WINBAR or ""
    local current = vim.wo[win].winbar
    -- Las winbar de otros plugins (dap-ui, terminales...) no se tocan
    if current ~= want and (current == "" or current == WINBAR) then
      -- pcall: en ventanas diminutas da E36 (no hay sitio)
      pcall(vim.api.nvim_set_option_value, "winbar", want, { scope = "local", win = win })
    end
    dashboard = dashboard or vim.bo[vim.api.nvim_win_get_buf(win)].filetype == "snacks_dashboard"
  end

  local tabs = #vim.api.nvim_list_tabpages()
  if split and tabs == 1 then
    vim.o.showtabline = 0
    -- bufferline solo actualiza su lista al dibujarse, y S-h / S-l la necesitan
    if _G.nvim_bufferline then
      pcall(_G.nvim_bufferline)
    end
  elseif not dashboard then -- la pantalla de inicio la oculta ella misma
    local show = tabs > 1 or #vim.fn.getbufinfo({ buflisted = 1 }) > 1
    vim.o.showtabline = show and 2 or 0
  end
  vim.cmd("redrawstatus!")
end

-- Diferido: al dispararse el evento la ventana o el buffer aún pueden estar a medias
local pending = false
local function schedule()
  if not pending then
    pending = true
    vim.schedule(function()
      pending = false
      update()
    end)
  end
end

local group = vim.api.nvim_create_augroup("user_winbar", { clear = true })
local autocmd = vim.api.nvim_create_autocmd

autocmd({
  "VimEnter",
  "WinNew",
  "WinClosed",
  "WinEnter",
  "BufWinEnter",
  "BufEnter",
  "BufAdd",
  "BufDelete",
  "BufWipeout",
  "TabEnter",
  "TabClosed",
  "TermOpen",
  "FileType",
  "SessionLoadPost",
}, { group = group, callback = schedule })
autocmd("OptionSet", { group = group, pattern = { "buftype", "buflisted" }, callback = schedule })

-- Enlaces a grupos del tema, para que cambien con él
local function highlights()
  for name, link in pairs({
    UserWinbar = "Title",
    UserWinbarNC = "Comment",
    UserWinbarDir = "NonText",
    UserWinbarMark = "Function",
    UserWinbarModified = "DiagnosticWarn",
  }) do
    vim.api.nvim_set_hl(0, name, { link = link, default = true })
  end
end
highlights()
autocmd("ColorScheme", { group = group, callback = highlights })

return M

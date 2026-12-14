-- snacks.nvim: pantalla de inicio, búsqueda, árbol de archivos, lazygit y ficheros grandes
require("config.pack").add({ "folke/snacks.nvim" })
local style = require("config.picker_style")

-- `p` del árbol: snacks solo pega archivos sueltos; aquí también carpetas.
-- Lee el registro (portapapeles), así funciona entre dos instancias de nvim.
local function paste(picker)
  local reg = vim.v.register
  local dir = vim.fs.normalize(picker:dir())
  local pasted = 0
  local found = false
  for _, line in ipairs(vim.split(vim.fn.getreg(reg), "\n", { plain = true, trimempty = true })) do
    local from = vim.fs.normalize(line)
    local stat = line:sub(1, 1) == "/" and vim.uv.fs_stat(from)
    if stat then
      found = true
      local to = vim.fs.joinpath(dir, vim.fs.basename(from))
      if vim.uv.fs_lstat(to) then
        Snacks.notify.warn("Ya existe: " .. to)
      elseif stat.type == "directory" and vim.fs.relpath(from, dir) then
        Snacks.notify.warn("No se puede copiar una carpeta dentro de sí misma: " .. from)
      else
        Snacks.picker.util.copy_path(from, to)
        pasted = pasted + 1
      end
    end
  end
  if not found then
    return Snacks.notify.warn(("El registro `%s` no contiene archivos"):format(reg))
  end
  if pasted > 0 then
    local Tree = require("snacks.explorer.tree")
    Tree:refresh(dir)
    Tree:open(dir)
    require("snacks.explorer.actions").update(picker, { target = dir })
  end
end

require("snacks").setup({
  bigfile = { line_length = 500000 }, -- JSON minificado en una sola línea
  dashboard = require("config.dashboard"),
  explorer = { replace_netrw = true },
  input = {},
  -- Sus paneles inactivos usan FloatBorder, que aquí es del color del fondo
  lazygit = { theme = { inactiveBorderColor = { fg = "NonText" } } },
  notifier = { style = style.notification },
  styles = style.styles,
  quickfile = {},
  picker = {
    layouts = style.layouts,
    sources = {
      files = { hidden = true },
      grep = { hidden = true },
      grep_word = { hidden = true },
      explorer = vim.tbl_extend("error", style.explorer, {
        hidden = true,
        ignored = false,
        actions = { explorer_paste = paste },
      }),
      colorschemes = {
        confirm = function(picker, item)
          picker:close()
          if item then
            picker.preview.state.colorscheme = nil
            vim.schedule(function()
              vim.cmd.Theme(item.text)
            end)
          end
        end,
      },
    },
  },
})

style.apply_highlights()

local function map(lhs, fn, desc, mode)
  vim.keymap.set(mode or "n", lhs, fn, { desc = desc })
end
local picker = Snacks.picker

map("<leader><space>", function()
  picker.files()
end, "Buscar archivos")
map("<leader>ff", function()
  picker.files()
end, "Buscar archivos")
map("<leader>fc", function()
  picker.files({ cwd = vim.fn.stdpath("config") })
end, "Archivos de la config")
map("<leader>fr", function()
  picker.recent()
end, "Archivos recientes")
map("<leader>fp", function()
  picker.projects()
end, "Proyectos")
map("<leader>,", function()
  picker.buffers()
end, "Buffers abiertos")
map("<leader>fb", function()
  picker.buffers()
end, "Buffers abiertos")
map("<leader>e", function()
  Snacks.explorer()
end, "Árbol de archivos")

map("<leader>/", function()
  picker.grep()
end, "Buscar texto")
map("<leader>sg", function()
  picker.grep()
end, "Buscar texto")
map("<leader>sw", function()
  picker.grep_word()
end, "Buscar palabra", { "n", "x" })
map("<leader>sb", function()
  picker.lines()
end, "Buscar en el buffer")
map("<leader>sd", function()
  picker.diagnostics()
end, "Diagnósticos")
map("<leader>ss", function()
  picker.lsp_symbols()
end, "Símbolos del archivo")
map("<leader>sS", function()
  picker.lsp_workspace_symbols()
end, "Símbolos del proyecto")
map("<leader>sk", function()
  picker.keymaps()
end, "Atajos")
map("<leader>sh", function()
  picker.help()
end, "Ayuda")
map("<leader>sR", function()
  picker.resume()
end, "Repetir última búsqueda")
map("<leader>uC", function()
  picker.colorschemes()
end, "Cambiar tema")
map("<leader>n", function()
  Snacks.notifier.show_history()
end, "Historial de avisos")

map("<leader>gg", function()
  Snacks.lazygit()
end, "Lazygit")
-- Blame con el mismo diseño que el resto: los commits que tocaron la línea
map("<leader>gb", function()
  picker.git_log_line()
end, "Blame de la línea")
map("<leader>gf", function()
  picker.git_log_file()
end, "Historial del archivo")
map("<leader>gL", function()
  picker.git_log_line()
end, "Historial de la línea")
map("<leader>gl", function()
  picker.git_log()
end, "Historial del repositorio")
map("<leader>gs", function()
  picker.git_status()
end, "Archivos modificados")
map("<leader>gd", function()
  picker.git_diff()
end, "Diff (hunks)")

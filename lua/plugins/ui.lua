-- Temas, iconos, barras, which-key y detalles visuales
require("config.pack").add({
  "rebelot/kanagawa.nvim",
  "folke/tokyonight.nvim",
  { src = "catppuccin/nvim", name = "catppuccin" },
  "nvim-mini/mini.icons",
  "nvim-lualine/lualine.nvim",
  "akinsho/bufferline.nvim",
  "folke/which-key.nvim",
  "brenoprata10/nvim-highlight-colors",
  "sphamba/smear-cursor.nvim",
})

require("kanagawa").setup({
  compile = false,
  undercurl = true,
  commentStyle = { italic = true },
  keywordStyle = { italic = true },
  statementStyle = { bold = true },
  transparent = false,
  dimInactive = false,
  terminalColors = true,
  theme = "wave", -- "wave", "dragon" o "lotus"
  background = { dark = "wave", light = "lotus" },
})
require("tokyonight").setup({ style = "night" })

-- Tema elegido con <leader>uC: se recuerda en stdpath("state")/colorscheme
local state = vim.fn.stdpath("state") .. "/colorscheme"
local ok, saved = pcall(vim.fn.readfile, state)
if not (ok and saved[1] and pcall(vim.cmd.colorscheme, saved[1])) then
  vim.cmd.colorscheme("kanagawa")
end

local function save_theme(name)
  vim.cmd.colorscheme(name)
  vim.fn.mkdir(vim.fn.stdpath("state"), "p")
  vim.fn.writefile({ name }, state)
end
vim.g.user_theme_state = state
vim.api.nvim_create_user_command("Theme", function(cmd)
  save_theme(cmd.args)
end, { nargs = 1, complete = "color", desc = "Cambiar tema y recordarlo" })

require("mini.icons").setup()
MiniIcons.mock_nvim_web_devicons()

require("which-key").setup({
  -- El preset "classic" va sin borde; con él, como el resto de flotantes y con título
  win = { border = "solid", padding = { 0, 1 }, title = true, title_pos = "center" },
  spec = {
    { "<leader>b", group = "buffer" },
    { "<leader>c", group = "código" },
    { "<leader>d", group = "depurar" },
    { "<leader>f", group = "archivos" },
    { "<leader>g", group = "git" },
    { "<leader>gh", group = "hunks" },
    { "<leader>m", group = "multicursor" },
    { "<leader>q", group = "sesión / salir" },
    { "<leader>s", group = "buscar" },
    { "<leader>t", group = "tests" },
    { "<leader>u", group = "interfaz" },
    { "<leader>w", group = "ventana" },
    { "<leader>x", group = "diagnósticos / listas" },
    { "gs", group = "rodear (surround)" },
  },
})

require("lualine").setup({
  options = { theme = "auto", globalstatus = true },
  sections = {
    lualine_a = { "mode" },
    lualine_b = { "branch" },
    lualine_c = { { "filename", path = 1 }, "diagnostics" },
    lualine_x = { "diff", "filetype" },
    lualine_y = { "progress" },
    lualine_z = { "location" },
  },
})

require("bufferline").setup({
  options = {
    diagnostics = "nvim_lsp",
    always_show_bufferline = false,
    auto_toggle_bufferline = false, -- lo decide config.winbar
    close_command = function(buf)
      Snacks.bufdelete(buf)
    end,
    offsets = { { filetype = "snacks_layout_box" } },
  },
})
require("config.winbar") -- con la pantalla dividida, el nombre va sobre cada panel
local map = vim.keymap.set
map("n", "<S-h>", "<Cmd>BufferLineCyclePrev<CR>", { desc = "Buffer anterior" })
map("n", "<S-l>", "<Cmd>BufferLineCycleNext<CR>", { desc = "Buffer siguiente" })
map("n", "<leader>bd", function()
  Snacks.bufdelete()
end, { desc = "Cerrar buffer" })
map("n", "<leader>bo", function()
  Snacks.bufdelete.other()
end, { desc = "Cerrar los demás buffers" })

require("nvim-highlight-colors").setup({
  render = "background",
  enable_named_colors = true,
  enable_tailwind = true,
})

require("smear_cursor").setup({
  -- En la consola de depuración el efecto provoca errores (E565)
  filetypes_disabled = { "dapui_console" },
})

-- Tests con neotest (.NET, Jest, Vitest, Rust). Se carga al usar el primer atajo.
require("config.pack").add({
  "nvim-lua/plenary.nvim",
  "nvim-neotest/nvim-nio",
  "nvim-neotest/neotest",
  "nsidorenco/neotest-vstest",
  "nvim-neotest/neotest-jest",
  "marilari88/neotest-vitest",
})

local loaded = false
local function neotest()
  if not loaded then
    vim.g.neotest_vstest = { dap_settings = { type = "netcoredbg" } }
    require("neotest").setup({
      adapters = {
        require("neotest-vstest"),
        require("neotest-jest")({}),
        require("neotest-vitest"),
        require("rustaceanvim.neotest"),
      },
    })
    loaded = true
  end
  return require("neotest")
end

local function map(lhs, fn, desc)
  vim.keymap.set("n", lhs, fn, { desc = desc })
end
map("<leader>tr", function()
  neotest().run.run()
end, "Ejecutar el test cercano")
map("<leader>tt", function()
  neotest().run.run(vim.fn.expand("%"))
end, "Ejecutar el archivo")
map("<leader>tT", function()
  neotest().run.run(vim.uv.cwd())
end, "Ejecutar todos")
map("<leader>tl", function()
  neotest().run.run_last()
end, "Repetir el último")
map("<leader>td", function()
  neotest().run.run({ strategy = "dap" })
end, "Depurar el test cercano")
map("<leader>ts", function()
  neotest().summary.toggle()
end, "Resumen")
map("<leader>to", function()
  neotest().output.open({ enter = true, auto_close = true })
end, "Salida del test")
map("<leader>tO", function()
  neotest().output_panel.toggle()
end, "Panel de salida")
map("<leader>tS", function()
  neotest().run.stop()
end, "Parar")
map("<leader>tw", function()
  neotest().watch.toggle(vim.fn.expand("%"))
end, "Vigilar el archivo")

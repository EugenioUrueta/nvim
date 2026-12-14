-- Depuración: .NET (netcoredbg), Rust (codelldb), Node/TS y navegador (js-debug)
require("config.pack").add({
  "mfussenegger/nvim-dap",
  "nvim-neotest/nvim-nio",
  "rcarriga/nvim-dap-ui",
  "theHamsta/nvim-dap-virtual-text",
})

local dap, dapui = require("dap"), require("dapui")
dapui.setup({ floating = { border = "solid" } }) -- por defecto, "single"
require("nvim-dap-virtual-text").setup({})

local mason = vim.fn.stdpath("data") .. "/mason/bin/"

-- .NET: "coreclr" lo usa roslyn.nvim y "netcoredbg" lo usa neotest-vstest
dap.adapters.coreclr = { type = "executable", command = mason .. "netcoredbg", args = { "--interpreter=vscode" } }
dap.adapters.netcoredbg = dap.adapters.coreclr

dap.adapters.codelldb = {
  type = "server",
  port = "${port}",
  executable = { command = mason .. "codelldb", args = { "--port", "${port}" } },
}

for _, name in ipairs({ "pwa-node", "pwa-chrome" }) do
  dap.adapters[name] = {
    type = "server",
    host = "localhost",
    port = "${port}",
    executable = { command = mason .. "js-debug-adapter", args = { "${port}" } },
  }
end

-- Elegir un fichero de una lista (dentro de la corrutina de dap)
local function pick(prompt, files)
  if #files == 0 then
    vim.notify("No hay nada que depurar: compila primero", vim.log.levels.WARN)
    return dap.ABORT
  end
  local co = assert(coroutine.running())
  vim.schedule(function()
    vim.ui.select(files, {
      prompt = prompt,
      format_item = function(f)
        return vim.fn.fnamemodify(f, ":.")
      end,
    }, function(choice)
      coroutine.resume(co, choice or dap.ABORT)
    end)
  end)
  return coroutine.yield()
end

dap.configurations.cs = {
  {
    type = "coreclr",
    name = "Lanzar dll",
    request = "launch",
    program = function()
      -- Solo las dll de proyectos propios (tienen un .runtimeconfig.json al lado)
      local configs = vim.fn.globpath(vim.fn.getcwd(), "**/bin/Debug/**/*.runtimeconfig.json", false, true)
      return pick(
        "DLL a depurar",
        vim.tbl_map(function(f)
          return (f:gsub("%.runtimeconfig%.json$", ".dll"))
        end, configs)
      )
    end,
    cwd = "${workspaceFolder}",
  },
  { type = "coreclr", name = "Adjuntar a proceso", request = "attach", processId = require("dap.utils").pick_process },
}

dap.configurations.rust = {
  {
    type = "codelldb",
    name = "Lanzar ejecutable",
    request = "launch",
    program = function()
      local files = vim.tbl_filter(function(f)
        return vim.fn.executable(f) == 1 and vim.fn.isdirectory(f) == 0
      end, vim.fn.globpath(vim.fn.getcwd() .. "/target/debug", "*", false, true))
      return pick("Ejecutable", files)
    end,
    cwd = "${workspaceFolder}",
  },
}

for _, ft in ipairs({ "javascript", "typescript", "javascriptreact", "typescriptreact" }) do
  dap.configurations[ft] = {
    {
      type = "pwa-node",
      name = "Lanzar archivo con Node",
      request = "launch",
      program = "${file}",
      cwd = "${workspaceFolder}",
      sourceMaps = true,
      skipFiles = { "<node_internals>/**" },
    },
    {
      type = "pwa-node",
      name = "Adjuntar a proceso Node",
      request = "attach",
      processId = require("dap.utils").pick_process,
      cwd = "${workspaceFolder}",
    },
    {
      type = "pwa-chrome",
      name = "Abrir Chrome (URL)",
      request = "launch",
      url = function()
        return vim.fn.input("URL: ", "http://localhost:4200")
      end,
      webRoot = "${workspaceFolder}",
      sourceMaps = true,
    },
  }
end

dap.listeners.after.event_initialized.dapui = function()
  dapui.open()
end
dap.listeners.before.event_terminated.dapui = function()
  dapui.close()
end
dap.listeners.before.event_exited.dapui = function()
  dapui.close()
end

vim.fn.sign_define("DapBreakpoint", { text = "●", texthl = "DiagnosticError" })
vim.fn.sign_define("DapStopped", { text = "▶", texthl = "DiagnosticWarn", linehl = "Visual" })

local function map(lhs, fn, desc, mode)
  vim.keymap.set(mode or "n", lhs, fn, { desc = desc })
end
map("<leader>db", dap.toggle_breakpoint, "Punto de interrupción")
map("<leader>dB", function()
  dap.set_breakpoint(vim.fn.input("Condición: "))
end, "Punto condicional")
map("<leader>dc", dap.continue, "Iniciar / continuar")
map("<leader>di", dap.step_into, "Entrar")
map("<leader>do", dap.step_out, "Salir de la función")
map("<leader>dO", dap.step_over, "Siguiente línea")
map("<leader>dC", dap.run_to_cursor, "Hasta el cursor")
map("<leader>dl", dap.run_last, "Repetir última")
map("<leader>dt", dap.terminate, "Terminar")
map("<leader>dr", dap.repl.toggle, "Consola REPL")
map("<leader>du", dapui.toggle, "Interfaz de depuración")
map("<leader>de", dapui.eval, "Evaluar", { "n", "x" })

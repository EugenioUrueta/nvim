-- Mason + LSP nativo. Los servidores instalados con :Mason se activan solos.
require("config.pack").add({
  "neovim/nvim-lspconfig",
  "mason-org/mason.nvim",
  "mason-org/mason-lspconfig.nvim",
  "b0o/SchemaStore.nvim",
  "seblyng/roslyn.nvim",
  { src = "mrcjkb/rustaceanvim", version = vim.version.range("^9") },
})

-- Rust lo gestiona rustaceanvim (se configura antes de abrir un .rs)
vim.g.rustaceanvim = {
  server = {
    default_settings = {
      ["rust-analyzer"] = { check = { command = "clippy" }, cargo = { allFeatures = true } },
    },
  },
}

local ts_settings = {
  updateImportsOnFileMove = { enabled = "always" },
  suggest = { completeFunctionCalls = true },
  -- vtsls no manda pistas si no se piden; se ven al activarlas con <leader>uh
  inlayHints = {
    parameterNames = { enabled = "literals" },
    parameterTypes = { enabled = true },
    variableTypes = { enabled = true },
    propertyDeclarationTypes = { enabled = true },
    functionLikeReturnTypes = { enabled = true },
    enumMemberValues = { enabled = true },
  },
}
vim.lsp.config("vtsls", {
  settings = {
    typescript = ts_settings,
    javascript = ts_settings,
    vtsls = { autoUseWorkspaceTsdk = true, enableMoveToFileCodeAction = true },
  },
})

vim.lsp.config("angularls", {
  workspace_required = true, -- solo en proyectos con angular.json / nx.json
  on_attach = function(client)
    client.server_capabilities.renameProvider = false -- renombra vtsls
  end,
})

-- El servidor HTML valida el CSS embebido (<style> y style="") con `css.lint` y, si le
-- llega nulo, falla con "Cannot read properties of null (reading 'validProperties')"
vim.lsp.config("html", {
  settings = { css = { lint = { validProperties = {} } } },
})

-- Tailwind no pinta nada en Markdown (su config por defecto se conecta ahí)
vim.lsp.config("tailwindcss", {
  filetypes = vim.tbl_filter(function(ft)
    return ft ~= "markdown" and ft ~= "mdx"
  end, vim.lsp.config.tailwindcss.filetypes),
})

vim.lsp.config("jsonls", {
  settings = { json = { schemas = require("schemastore").json.schemas(), validate = { enable = true } } },
})

vim.lsp.config("roslyn", {
  -- Como el cmd de roslyn.nvim pero sin `--daemon-mode`: con el servidor compartido,
  -- la segunda sesión de nvim se queda sin formato HTML en los .razor
  cmd = {
    "roslyn-language-server",
    "--stdio",
    "--clientProcessId",
    tostring(vim.uv.os_getpid()),
    "--extensionLogDirectory",
    vim.fs.joinpath(vim.fn.stdpath("log"), "roslyn"),
  },
  settings = {
    ["csharp|formatting"] = { dotnet_organize_imports_on_format = true },
    ["csharp|code_lens"] = { dotnet_enable_references_code_lens = true },
    ["csharp|inlay_hints"] = {
      csharp_enable_inlay_hints_for_types = true,
      dotnet_enable_inlay_hints_for_parameters = true,
    },
  },
})

require("mason").setup({ registries = { "lua:registry", "github:mason-org/mason-registry" } })
require("mason-lspconfig").setup({
  automatic_enable = {
    -- rustaceanvim y roslyn.nvim arrancan los suyos; OmniSharp nunca; stylua solo formatea
    exclude = { "rust_analyzer", "roslyn_ls", "omnisharp", "omnisharp_mono", "csharp_ls", "stylua" },
  },
})
require("roslyn").setup({})

vim.lsp.codelens.enable(true)

vim.api.nvim_create_autocmd("LspAttach", {
  group = vim.api.nvim_create_augroup("user_lsp_keys", { clear = true }),
  callback = function(ev)
    local function map(lhs, rhs, desc, mode)
      vim.keymap.set(mode or "n", lhs, rhs, { buf = ev.buf, desc = desc, nowait = true })
    end
    map("gd", function()
      Snacks.picker.lsp_definitions()
    end, "Ir a la definición")
    map("gr", function()
      Snacks.picker.lsp_references()
    end, "Referencias")
    map("gI", function()
      Snacks.picker.lsp_implementations()
    end, "Implementación")
    map("gy", function()
      Snacks.picker.lsp_type_definitions()
    end, "Definición del tipo")
    map("gD", vim.lsp.buf.declaration, "Declaración")
    map("K", vim.lsp.buf.hover, "Ayuda")
    map("<leader>ca", vim.lsp.buf.code_action, "Acciones de código", { "n", "x" })
    map("<leader>cr", vim.lsp.buf.rename, "Renombrar")
    map("<leader>cc", vim.lsp.codelens.run, "Ejecutar CodeLens")
    map("<leader>co", function()
      vim.lsp.buf.code_action({
        apply = true,
        context = { only = { "source.organizeImports" }, diagnostics = {} },
      })
    end, "Organizar imports")
  end,
})

-- Instalación automática de lo que falte (solo con interfaz; en headless: +ToolsInstall)
local tools = require("config.tools")
vim.api.nvim_create_user_command("ToolsInstall", tools.install_sync, { desc = "Instalar herramientas y parsers" })
vim.api.nvim_create_autocmd("UIEnter", {
  once = true,
  callback = function()
    tools.install_mason(tools.install_parsers)
  end,
})

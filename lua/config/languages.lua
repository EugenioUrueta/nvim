-- TABLA ÚNICA DE LENGUAJES. Para añadir uno basta una línea (o ampliar una).
--   parsers  = parsers de treesitter
--   mason    = paquetes de Mason (servidores LSP, formateadores, depuradores)
--   format   = filetype -> formateadores de conform
--   requires = ejecutable necesario; si no existe no se instala ni se formatea
local prettier = { "prettier" }
local json = { "prettier", "jq", stop_after_first = true }

-- stylua: ignore
return {
  base     = { parsers = { "bash", "regex", "diff", "yaml", "toml", "xml", "gitcommit", "git_config", "gitignore", "dockerfile", "sql" }, mason = { "tree-sitter-cli" } },
  lua      = { parsers = { "lua", "luadoc", "vim", "vimdoc", "query" }, mason = { "stylua" }, format = { lua = { "stylua" } } },
  web      = { parsers = { "typescript", "tsx", "javascript", "jsdoc", "html", "css", "scss" }, mason = { "vtsls", "eslint-lsp", "tailwindcss-language-server", "html-lsp", "css-lsp", "prettier", "js-debug-adapter" }, format = { javascript = prettier, javascriptreact = prettier, typescript = prettier, typescriptreact = prettier, html = prettier, css = prettier, scss = prettier, yaml = prettier } },
  angular  = { parsers = { "angular" }, mason = { "angular-language-server" }, format = { htmlangular = prettier } },
  json     = { parsers = { "json" }, mason = { "json-lsp", "jq" }, format = { json = json, jsonc = json } },
  markdown = { parsers = { "markdown", "markdown_inline" }, format = { markdown = prettier, ["markdown.mdx"] = prettier } },
  csharp   = { parsers = { "c_sharp", "razor" }, mason = { "roslyn-language-server", "csharpier", "netcoredbg" }, format = { cs = { "csharpier" } } },
  rust     = { parsers = { "rust", "ron" }, mason = { "codelldb" }, format = { rust = { "rustfmt" } } }, -- rust-analyzer: `rustup component add rust-analyzer`
  kotlin   = { parsers = { "kotlin" }, mason = { "kotlin-lsp", "ktlint" }, format = { kotlin = { "ktlint" } } },
  go       = { requires = "go", parsers = { "go", "gomod", "gosum", "gowork" }, mason = { "gopls", "goimports" }, format = { go = { "goimports" } } },
}

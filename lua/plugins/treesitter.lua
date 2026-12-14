-- Resaltado e indentación con treesitter (rama main)
require("config.pack").add({
  { src = "nvim-treesitter/nvim-treesitter", version = "main" },
  "windwp/nvim-ts-autotag",
})

require("nvim-treesitter").setup({})
require("nvim-ts-autotag").setup({})

vim.api.nvim_create_autocmd("FileType", {
  group = vim.api.nvim_create_augroup("user_treesitter", { clear = true }),
  callback = function(ev)
    -- bigfile no debe activar treesitter
    local lang = vim.treesitter.language.get_lang(ev.match)
    if ev.match == "bigfile" or not lang or not vim.treesitter.language.add(lang) then
      return
    end
    vim.treesitter.start(ev.buf, lang)
    if vim.treesitter.query.get(lang, "indents") then
      vim.bo[ev.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
    end
  end,
})

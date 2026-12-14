-- Signos, hunks y blame en el margen
require("config.pack").add({ "lewis6991/gitsigns.nvim" })

require("gitsigns").setup({
  on_attach = function(buf)
    local gs = require("gitsigns")
    local function map(mode, lhs, rhs, desc)
      vim.keymap.set(mode, lhs, rhs, { buf = buf, desc = desc })
    end
    local function nav(direction, key)
      return function()
        if vim.wo.diff then
          vim.cmd.normal({ key, bang = true })
        else
          gs.nav_hunk(direction)
        end
      end
    end
    map("n", "]h", nav("next", "]c"), "Hunk siguiente")
    map("n", "[h", nav("prev", "[c"), "Hunk anterior")
    map("n", "<leader>ghs", gs.stage_hunk, "Preparar / despreparar hunk")
    map("n", "<leader>ghr", gs.reset_hunk, "Descartar hunk")
    map("x", "<leader>ghs", function()
      gs.stage_hunk({ vim.fn.line("."), vim.fn.line("v") })
    end, "Preparar selección")
    map("x", "<leader>ghr", function()
      gs.reset_hunk({ vim.fn.line("."), vim.fn.line("v") })
    end, "Descartar selección")
    map("n", "<leader>ghp", gs.preview_hunk_inline, "Ver hunk")
    map("n", "<leader>ghb", function()
      gs.blame_line({ full = true })
    end, "Blame completo")
    map("n", "<leader>ghB", gs.blame, "Blame del archivo")
    map("n", "<leader>ghd", gs.diffthis, "Diff del archivo")
  end,
})

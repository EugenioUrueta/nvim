-- Gestor de plugins nativo (vim.pack). Aquí van los pasos de compilación.
vim.api.nvim_create_autocmd("PackChanged", {
  group = vim.api.nvim_create_augroup("user_pack_build", { clear = true }),
  callback = function(ev)
    local name, kind, path = ev.data.spec.name, ev.data.kind, ev.data.path
    if kind == "delete" then
      return
    end

    if name == "markdown-preview.nvim" then
      -- Descarga el binario precompilado que corresponde a la versión del plugin
      local pkg = vim.json.decode(table.concat(vim.fn.readfile(path .. "/package.json"), "\n"))
      local res = vim.system({ "bash", "install.sh", "v" .. pkg.version }, { cwd = path .. "/app" }):wait()
      if res.code ~= 0 then
        vim.notify("markdown-preview: fallo al compilar\n" .. (res.stderr or ""), vim.log.levels.ERROR)
      end
    elseif name == "nvim-treesitter" and kind == "update" then
      -- Los parsers deben actualizarse junto con el plugin
      if not ev.data.active then
        vim.cmd.packadd(name)
      end
      package.loaded["nvim-treesitter.parsers"] = nil
      require("nvim-treesitter").update():wait(300000)
    end
    -- blink.cmp: al fijarse a una etiqueta, descarga él mismo su binario
  end,
})

-- Atajo: añade plugins de GitHub sin preguntar en la primera instalación
return {
  add = function(specs)
    vim.pack.add(
      vim.tbl_map(function(spec)
        if type(spec) == "string" then
          spec = { src = spec }
        end
        spec.src = "https://github.com/" .. spec.src
        return spec
      end, specs),
      { confirm = false }
    )
  end,
}

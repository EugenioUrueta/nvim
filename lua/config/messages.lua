-- El resultado de los comandos escritos con ":" (p. ej. `:colorscheme`, `:set tabstop?`, `:echo`) y los
-- errores de `:lua` salen como avisos de snacks, así que quedan en el historial (`space n`).
-- Lo largo (más de MAX_LINES líneas: `:ls`, `:map`...) sigue yendo al paginador de ui2 (`g<`).
-- Montado sobre ui2 (experimental): si cambia su API, los mensajes vuelven a salir abajo.
local ok, messages = pcall(require, "vim._core.ui2.messages")
if not (ok and type(messages.msg_show) == "function") then
  return
end

local MAX_LINES = 12
local levels = { emsg = "ERROR", echoerr = "ERROR", lua_error = "ERROR", rpc_error = "ERROR", wmsg = "WARN" }
-- Mensajes que no son resultados: la búsqueda, las preguntas, el progreso y la salida de `:!cmd`
local skip = {
  search_cmd = true,
  search_count = true,
  empty = true,
  confirm = true,
  confirm_sub = true,
  return_prompt = true,
  wildlist = true,
  completion = true,
  progress = true,
  shell_cmd = true,
  shell_err = true,
  shell_out = true,
  shell_ret = true,
}

local msg_show = messages.msg_show
messages.msg_show = function(kind, content, ...)
  local history, trigger = select(2, ...), select(5, ...)
  local routed = (trigger == "typed_cmd" and not skip[kind]) or kind == "lua_error" or kind == "rpc_error"
  -- `:w` emite antes el `"archivo"` suelto (sin historial): solo cuenta el mensaje final
  if routed and kind == "bufwrite" and not history then
    return
  end
  if routed then
    local parts = {}
    for _, chunk in ipairs(content) do
      parts[#parts + 1] = chunk[2]
    end
    local text = vim.trim(table.concat(parts))
    if text ~= "" and select(2, text:gsub("\n", "")) < MAX_LINES then
      local level = vim.log.levels[levels[kind] or "INFO"]
      vim.schedule(function()
        vim.notify(text, level)
      end)
      return
    end
  end
  return msg_show(kind, content, ...)
end

-- Depuración de .NET: compilar, localizar la dll y sacar entorno/argumentos de launchSettings.json
local M = {}

local EXCLUIDOS = { bin = true, obj = true, node_modules = true, [".git"] = true }

-- Elecciones recordadas durante la sesión
local proyecto_por_cwd = {} -- cwd -> .csproj
local perfil_por_proyecto = {} -- .csproj -> nombre del perfil de launchSettings

local function leer(ruta)
  local f = io.open(ruta, "r")
  if not f then
    return nil
  end
  local texto = f:read("*a")
  f:close()
  return texto
end

-- Ejecuta un comando sin bloquear la UI: cede la corrutina de dap y la reanuda al terminar
local function ejecutar(cmd, opts)
  local co = assert(coroutine.running())
  vim.system(cmd, vim.tbl_extend("force", { text = true }, opts or {}), function(res)
    vim.schedule(function()
      coroutine.resume(co, res)
    end)
  end)
  return coroutine.yield()
end

local function aviso(msg, nivel)
  vim.notify(msg, nivel or vim.log.levels.INFO, { title = ".NET" })
end

-- Ejecutable = OutputType Exe/WinExe, o SDK Web/Worker (lectura simple del XML, sin dependencias)
local function es_ejecutable(csproj)
  local xml = leer(csproj)
  if not xml then
    return false
  end
  xml = xml:gsub("<!%-%-.-%-%->", "")
  local salida = xml:match("<OutputType>%s*(%a+)%s*</OutputType>")
  if salida and (salida:lower() == "exe" or salida:lower() == "winexe") then
    return true
  end
  local sdk = xml:match('<Project[^>]-Sdk%s*=%s*"([^"]+)"') or xml:match('<Sdk[^>]-Name%s*=%s*"([^"]+)"') or ""
  return sdk:find("^Microsoft%.NET%.Sdk%.Web") ~= nil or sdk:find("^Microsoft%.NET%.Sdk%.Worker") ~= nil
end

local function es_web(csproj)
  local xml = leer(csproj) or ""
  return xml:find('Sdk%s*=%s*"Microsoft%.NET%.Sdk%.Web') ~= nil
end

-- .csproj más cercano hacia arriba desde el buffer actual
local function proyecto_del_buffer()
  local nombre = vim.api.nvim_buf_get_name(0)
  local inicio = nombre ~= "" and vim.fs.dirname(nombre) or vim.fn.getcwd()
  local found = vim.fs.find(function(n)
    return n:match("%.csproj$") ~= nil
  end, { upward = true, path = inicio, type = "file", limit = 1 })
  return found[1]
end

-- .csproj ejecutables bajo el directorio de trabajo (sin bin, obj, node_modules ni .git)
local function proyectos_ejecutables()
  local cwd = vim.fn.getcwd()
  local lista = {}
  local iter = vim.fs.dir(cwd, {
    depth = 6,
    skip = function(dir)
      return not EXCLUIDOS[dir]
    end,
  })
  for ruta, tipo in iter do
    if tipo == "file" and ruta:match("%.csproj$") then
      local abs = vim.fs.joinpath(cwd, ruta)
      if es_ejecutable(abs) then
        table.insert(lista, abs)
      end
    end
  end
  table.sort(lista)
  return lista
end

-- Orden de preferencia: csproj del buffer (si es ejecutable) > recordado > elegir de la lista
local function elegir_proyecto(pick)
  local cwd = vim.fn.getcwd()
  local cercano = proyecto_del_buffer()
  if cercano and es_ejecutable(cercano) then
    proyecto_por_cwd[cwd] = cercano
    return cercano
  end
  local recordado = proyecto_por_cwd[cwd]
  if recordado and vim.uv.fs_stat(recordado) then
    return recordado
  end
  local lista = proyectos_ejecutables()
  if #lista == 0 then
    aviso("No hay ningún proyecto .NET ejecutable bajo " .. cwd, vim.log.levels.WARN)
    return nil
  end
  local elegido = #lista == 1 and lista[1] or pick("Proyecto a depurar", lista)
  if type(elegido) ~= "string" then
    return nil
  end
  proyecto_por_cwd[cwd] = elegido
  return elegido
end

local function version_tfm(tfm)
  local mayor, menor = tfm:match("^net(%d+)%.(%d+)")
  return mayor and (tonumber(mayor) * 100 + tonumber(menor)) or -1
end

-- Con varios TargetFramework se usa el mayor netX.Y (sin preguntar cada vez);
-- si ninguno es netX.Y se deja elegir al usuario.
local function elegir_tfm(csproj, pick)
  local res = ejecutar({
    "dotnet",
    "msbuild",
    csproj,
    "-nologo",
    "-getProperty:TargetFramework",
    "-getProperty:TargetFrameworks",
  })
  if res.code ~= 0 then
    return nil -- que lo diga la compilación
  end
  local ok, json = pcall(vim.json.decode, res.stdout)
  local props = ok and json.Properties or {}
  local unico = props.TargetFramework
  if unico and unico ~= "" then
    return nil -- un solo TFM: no hace falta -f
  end
  local lista = vim.split(props.TargetFrameworks or "", ";", { trimempty = true })
  if #lista <= 1 then
    return lista[1]
  end
  table.sort(lista, function(a, b)
    return version_tfm(a) > version_tfm(b)
  end)
  if version_tfm(lista[1]) >= 0 then
    return lista[1]
  end
  local elegido = pick("TargetFramework", lista)
  return type(elegido) == "string" and elegido or false
end

-- Compila y devuelve la ruta de la dll (o nil si falla, tras avisar)
local function compilar(csproj, pick)
  local dir = vim.fs.dirname(csproj)
  local nombre = vim.fn.fnamemodify(csproj, ":t")
  local tfm = elegir_tfm(csproj, pick)
  if tfm == false then
    return nil
  end
  local extra = tfm and { "-f", tfm } or {}
  aviso("Compilando " .. nombre .. (tfm and (" (" .. tfm .. ")") or "") .. "...")
  local cmd = vim.list_extend({ "dotnet", "build", csproj, "-c", "Debug", "-nologo", "-v:q" }, extra)
  local res = ejecutar(cmd, { cwd = dir })
  if res.code ~= 0 then
    local errores, vistos = {}, {}
    for linea in ((res.stdout or "") .. "\n" .. (res.stderr or "")):gmatch("[^\r\n]+") do
      if linea:find(": error ", 1, true) or linea:find("^error ") then
        linea = linea:gsub("%s*%[[^%]]*%.csproj%]%s*$", "") -- quita el sufijo [proyecto.csproj]
        linea = linea:gsub("^" .. vim.pesc(dir .. "/"), "")
        if not vistos[linea] then
          vistos[linea] = true
          table.insert(errores, linea)
        end
      end
    end
    if #errores == 0 then
      errores = vim.split(vim.trim((res.stdout or "") .. (res.stderr or "")), "\n")
    end
    local total = #errores
    errores = vim.list_slice(errores, 1, 15)
    if total > 15 then
      table.insert(errores, ("... y %d más"):format(total - 15))
    end
    aviso("Falló la compilación de " .. nombre .. ":\n" .. table.concat(errores, "\n"), vim.log.levels.ERROR)
    return nil
  end
  local prop = ejecutar(
    vim.list_extend({
      "dotnet",
      "msbuild",
      csproj,
      "-nologo",
      "-p:Configuration=Debug",
      "-getProperty:TargetPath",
      "-getProperty:TargetFramework",
    }, {
      tfm and ("-p:TargetFramework=" .. tfm) or nil,
    }),
    { cwd = dir }
  )
  local ok, json = pcall(vim.json.decode, prop.stdout or "")
  local dll = ok and json.Properties and json.Properties.TargetPath or nil
  if not dll or dll == "" or not vim.uv.fs_stat(dll) then
    aviso("Compilado, pero no encuentro la dll de " .. nombre, vim.log.levels.ERROR)
    return nil
  end
  aviso("Compilado " .. nombre)
  return dll
end

-- Quita comentarios // y /* */ (fuera de cadenas) y comas finales, que launchSettings.json admite
local function limpiar_json(texto)
  local out, i, n = {}, 1, #texto
  while i <= n do
    local c, d = texto:sub(i, i), texto:sub(i, i + 1)
    if c == '"' then
      local j = i + 1
      while j <= n do
        local cj = texto:sub(j, j)
        if cj == "\\" then
          j = j + 1
        elseif cj == '"' then
          break
        end
        j = j + 1
      end
      table.insert(out, texto:sub(i, j))
      i = j + 1
    elseif d == "//" then
      i = (texto:find("\n", i, true) or n + 1)
    elseif d == "/*" then
      local fin = texto:find("*/", i + 2, true)
      i = fin and fin + 2 or n + 1
    else
      table.insert(out, c)
      i = i + 1
    end
  end
  return (table.concat(out):gsub(",(%s*[}%]])", "%1"))
end

-- Parte una línea de argumentos respetando comillas simples y dobles
local function partir_argumentos(linea)
  local args, actual, comilla, hay = {}, {}, nil, false
  for c in linea:gmatch(".") do
    if comilla then
      if c == comilla then
        comilla = nil
      else
        table.insert(actual, c)
      end
    elseif c == "'" or c == '"' then
      comilla, hay = c, true
    elseif c:match("%s") then
      if hay or #actual > 0 then
        table.insert(args, table.concat(actual))
        actual, hay = {}, false
      end
    else
      table.insert(actual, c)
    end
  end
  if hay or #actual > 0 then
    table.insert(args, table.concat(actual))
  end
  return args
end

-- Entorno y argumentos del perfil "Project" de Properties/launchSettings.json
local function launch_settings(csproj, pick)
  local env, args = {}, {}
  local texto = leer(vim.fs.joinpath(vim.fs.dirname(csproj), "Properties", "launchSettings.json"))
  if not texto then
    if es_web(csproj) then
      env.ASPNETCORE_ENVIRONMENT = "Development"
    end
    return env, args
  end
  local ok, json = pcall(vim.json.decode, limpiar_json(texto))
  if not ok or type(json) ~= "table" or type(json.profiles) ~= "table" then
    aviso("No se pudo leer launchSettings.json: se ignora", vim.log.levels.WARN)
    return env, args
  end
  local nombres = {}
  for nombre, perfil in pairs(json.profiles) do
    if type(perfil) == "table" and perfil.commandName == "Project" then
      table.insert(nombres, nombre)
    end
  end
  table.sort(nombres)
  if #nombres == 0 then
    if es_web(csproj) then
      env.ASPNETCORE_ENVIRONMENT = "Development"
    end
    return env, args
  end
  local nombre = perfil_por_proyecto[csproj]
  if not (nombre and json.profiles[nombre]) then
    nombre = #nombres == 1 and nombres[1] or pick("Perfil de launchSettings", nombres, tostring)
    if type(nombre) ~= "string" then
      return nil
    end
    perfil_por_proyecto[csproj] = nombre
  end
  local perfil = json.profiles[nombre]
  for k, v in pairs(perfil.environmentVariables or {}) do
    env[k] = tostring(v)
  end
  if perfil.applicationUrl and not env.ASPNETCORE_URLS then
    env.ASPNETCORE_URLS = perfil.applicationUrl
  end
  if type(perfil.commandLineArgs) == "string" then
    args = partir_argumentos(perfil.commandLineArgs)
  end
  return env, args
end

-- Configuración de dap con tabla "invocable": dap la resuelve (dentro de su corrutina) en cada
-- ejecución, también con run_last, así que siempre recompila y relee launchSettings.json.
function M.lanzar_proyecto(dap, pick)
  local function abortar()
    return { type = "coreclr", request = "launch", name = "Lanzar proyecto (compila antes)", program = dap.ABORT }
  end
  return setmetatable({
    type = "coreclr",
    request = "launch",
    name = "Lanzar proyecto (compila antes)",
  }, {
    __call = function(base)
      local csproj = elegir_proyecto(pick)
      if not csproj then
        return abortar()
      end
      local dll = compilar(csproj, pick)
      if not dll then
        return abortar()
      end
      local env, args = launch_settings(csproj, pick)
      if not env then
        return abortar()
      end
      return vim.tbl_extend("force", base, {
        program = dll,
        args = args,
        env = env,
        cwd = vim.fs.dirname(csproj),
        stopAtEntry = false,
        justMyCode = true,
      })
    end,
  })
end

-- Dll ya compiladas (sin compilar): las de proyectos propios tienen un .runtimeconfig.json al lado
function M.dlls_existentes()
  local cwd = vim.fn.getcwd()
  local dlls = {}
  local iter = vim.fs.dir(cwd, {
    depth = 8,
    skip = function(dir)
      return dir == "bin" or not EXCLUIDOS[dir] -- aquí sí hay que entrar en bin
    end,
  })
  for ruta, tipo in iter do
    if tipo == "file" and ruta:match("/bin/Debug/.*%.runtimeconfig%.json$") then
      table.insert(dlls, (vim.fs.joinpath(cwd, ruta):gsub("%.runtimeconfig%.json$", ".dll")))
    end
  end
  table.sort(dlls)
  return dlls
end

-- Lanzar una dll ya compilada, con cwd = carpeta de la dll
function M.lanzar_dll(dap, pick)
  local nombre = "Lanzar dll existente (sin compilar)"
  return setmetatable({ type = "coreclr", request = "launch", name = nombre }, {
    __call = function(base)
      local dll = pick("DLL a depurar", M.dlls_existentes())
      if type(dll) ~= "string" then
        return { type = "coreclr", request = "launch", name = nombre, program = dap.ABORT }
      end
      return vim.tbl_extend("force", base, { program = dll, cwd = vim.fs.dirname(dll) })
    end,
  })
end

return M

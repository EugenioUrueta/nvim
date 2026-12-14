-- Registro local de Mason: correcciones a paquetes del registro oficial.
-- Borra una entrada cuando el oficial ya la tenga arreglada.
local packages = {
  -- roslyn.nvim necesita >= 5.12.0-1.26453 (para Razor); el oficial va por detrás
  ["roslyn-language-server"] = "registry.roslyn",
}
-- netcoredbg: el oficial pide en macOS la versión osx-amd64, que ya no se publica
if vim.fn.has("mac") == 1 and vim.uv.os_uname().machine == "arm64" then
  packages.netcoredbg = "registry.netcoredbg"
end
return packages

return {
  schema = "registry+v1",
  name = "roslyn-language-server",
  description = "Servidor de C# y Razor (paquete oficial de nuget.org).",
  homepage = "https://github.com/dotnet/roslyn",
  licenses = { "MIT" },
  languages = { "C#" },
  categories = { "LSP" },
  source = { id = "pkg:nuget/roslyn-language-server@5.12.0-1.26475.2" },
  bin = { ["roslyn-language-server"] = "nuget:roslyn-language-server" },
}

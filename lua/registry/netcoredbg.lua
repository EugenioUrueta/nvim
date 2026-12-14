return {
  schema = "registry+v1",
  name = "netcoredbg",
  description = "Depurador de .NET (binario arm64 para macOS).",
  homepage = "https://github.com/Samsung/netcoredbg",
  licenses = { "MIT" },
  languages = { ".NET", "C#" },
  categories = { "DAP" },
  source = {
    id = "pkg:github/Samsung/netcoredbg@3.2.0-1092",
    asset = {
      {
        target = "darwin_arm64",
        file = "netcoredbg-osx-arm64.zip:libexec/",
        bin = "exec:libexec/netcoredbg/netcoredbg",
      },
    },
  },
  bin = { netcoredbg = "{{source.asset.bin}}" },
}

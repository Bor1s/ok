return {
  {
    "neovim/nvim-lspconfig",
    opts = {
      servers = {
        ruby_lsp = {
          mason = false,
          cmd = { os.getenv("HOME") .. "/.local/share/mise/shims/ruby-lsp" },
          init_options = {
            formatter = "rubocop",
          },
        },
      },
    },
  },
}

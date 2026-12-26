local M = {
  "nvim-treesitter/nvim-treesitter",
  build = ":TSUpdate",
  event = { "BufReadPost", "BufNewFile" },
  cmd = { "TSInstall", "TSUpdate", "TSUpdateSync" },
  opts = {
    ensure_installed = {
      "css",
      "javascript",
      "html",
      "typescript",
      "tsx",
      "markdown",
      "markdown_inline",
      "regex",
      "bash",
      "lua",
      "json",
      "yaml",
    },
    auto_install = true,
    highlight = { enable = true },
    indent = { enable = true },
    sync_install = false,
    ignore_install = {},
  },
  config = function(_, opts)
    if vim.fn.has("nvim-0.13") == 1 then
      require("treesitter_compat").setup()
    end
    require("nvim-treesitter.configs").setup(opts)
  end,
}

return M

return {
  "nvim-treesitter/nvim-treesitter",
  branch = "main",
  lazy = false,
  build = ":TSUpdate",
  init = function()
    -- Prefer Homebrew's CLI over the older Yarn binary for parser builds.
    local cli = "/opt/homebrew/opt/tree-sitter-cli/bin"
    if vim.fn.executable(cli .. "/tree-sitter") == 1 then
      vim.env.PATH = cli .. ":" .. vim.env.PATH
    end
  end,
  config = function()
    local ts = require("nvim-treesitter")
    local languages = {
      "astro", "bash", "css", "html", "javascript", "json", "lua",
      "markdown", "markdown_inline", "regex", "svelte", "tsx", "typescript", "yaml",
    }
    local pending = {}
    local function install(langs)
      local task = ts.install(langs)
      for _, lang in ipairs(langs) do
        pending[lang] = task
      end
      task:await(function()
        for _, lang in ipairs(langs) do
          pending[lang] = nil
        end
      end)
      return task
    end

    local installed = ts.get_installed()
    local missing = vim.tbl_filter(function(lang)
      return not vim.list_contains(installed, lang)
    end, languages)
    if #missing > 0 then
      install(missing)
    end

    local function attach(buf, lang)
      if vim.treesitter.query.get(lang, "highlights") then
        vim.treesitter.start(buf, lang)
      end
      if vim.treesitter.query.get(lang, "indents") then
        vim.bo[buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
      end
    end

    vim.api.nvim_create_autocmd("FileType", {
      group = vim.api.nvim_create_augroup("TreesitterSetup", { clear = true }),
      callback = function(event)
        local buf, ft = event.buf, event.match
        local lang = vim.treesitter.language.get_lang(ft)
        if not lang then
          return
        end
        if vim.treesitter.language.add(lang) then
          attach(buf, lang)
        elseif vim.bo[buf].buftype == "" and vim.list_contains(ts.get_available(), lang) then
          local task = pending[lang] or install({ lang })
          task:await(vim.schedule_wrap(function()
            if not vim.api.nvim_buf_is_loaded(buf) or vim.bo[buf].filetype ~= ft then
              return
            end
            if vim.treesitter.language.add(lang) then
              attach(buf, lang)
            end
          end))
        end
      end,
    })
  end,
}

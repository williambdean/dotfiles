local vim = vim

--- Temporary reduction of warnings
vim.g.deprecation_warnings = false

-- Bootstrap lazy.nvim
local lazypath = vim.fn.stdpath "data" .. "/lazy/lazy.nvim"
if not (vim.uv or vim.loop).fs_stat(lazypath) then
  local lazyrepo = "https://github.com/folke/lazy.nvim.git"
  local out = vim.fn.system {
    "git",
    "clone",
    "--filter=blob:none",
    "--branch=stable",
    lazyrepo,
    lazypath,
  }
  if vim.v.shell_error ~= 0 then
    vim.api.nvim_echo({
      { "Failed to clone lazy.nvim:\n", "ErrorMsg" },
      { out, "WarningMsg" },
      { "\nPress any key to exit..." },
    }, true, {})
    vim.fn.getchar()
    os.exit(1)
  end
end
vim.opt.rtp:prepend(lazypath)

vim.g.mapleader = " "
vim.g.maplocalleader = "\\"

-- Enable project-local configuration files (.nvim.lua, .nvimrc, .exrc)
vim.o.exrc = true

local opt = vim.opt

opt.termguicolors = true
opt.showmode = false
opt.splitright = true

require("lazy").setup {
  spec = {
    { import = "plugins" },
    { "tjdevries/sPoNGe-BoB.NvIm" },
    {
      "sindrets/diffview.nvim",
      cmd = {
        "DiffviewOpen",
        "DiffviewClose",
        "DiffviewFileHistory",
        "DiffviewToggleFiles",
      },
    },
    -- {
    -- "polarmutex/git-worktree.nvim",
    --
    -- ref ="
    -- opts = {},
    -- },
    -- {
    --   "dimtion/guttermarks.nvim",
    --   event = { "BufReadPost", "BufNewFile", "BufWritePre" },
    -- },
    { "lark-parser/vim-lark-syntax", ft = { "lark" } },
    {
      "L3MON4D3/LuaSnip",
      -- follow latest release.
      version = "v2.*", -- Replace <CurrentMajor> by the latest released major (first number of latest release)
      -- install jsregexp (optional!).
      build = "make install_jsregexp",
      event = "InsertEnter",
      dependencies = { "rafamadriz/friendly-snippets" }, -- optional
      config = function()
        require("luasnip.loaders.from_vscode").lazy_load()
      end,
    },
    {
      dir = "~/github/neovim-plugins/ruff-rules.nvim",
      cmd = { "RuffRules" },
      dependencies = {
        "nvim-lua/plenary.nvim",
        "nvim-telescope/telescope.nvim",
      },
      opts = { picker = "telescope" },
    },
    -- {
    --   dir = "~/github/neovim-plugins/bible-verse.nvim",
    --   -- Lazy load on plugin commands
    --   cmd = { "BibleVerse", "BibleVerseQuery", "BibleVerseInsert" },
    --   dependencies = {
    --     "MunifTanjim/nui.nvim",
    --   },
    --   opts = {
    --     diatheke = {
    --       -- (MANDATORY)
    --       -- Corresponds to the diatheke module; diatheke's -b flag.
    --       -- In this example, we are using KJV module.
    --       translation = "KJV",
    --     },
    --   },
    --   -- plugin is not set up by default
    --   config = true,
    -- },
    -- {
    --   "mluders/comfy-line-numbers.nvim",
    --   opts = {
    --     hidden_file_types = { "undotree", "octo" },
    --   },
    -- },
    {
      "chomosuke/typst-preview.nvim",
      ft = "typst",
      version = "1.*",
      opts = {},
    },
    {
      "iamcco/markdown-preview.nvim",
      cmd = {
        "MarkdownPreviewToggle",
        "MarkdownPreview",
        "MarkdownPreviewStop",
      },
      build = "cd app && npm install",
      init = function()
        vim.g.mkdp_filetypes = { "markdown" }
      end,
      ft = { "markdown" },
    },
    {
      "stevearc/conform.nvim",
      event = { "BufWritePre" },
      opts = {
        formatters_by_ft = {
          python = { "ruff_format", "ruff_organize_imports" },
        },
        format_on_save = {
          -- These options will be passed to conform.format()
          timeout_ms = 500,
        },
      },
    },
    {
      "Eandrju/cellular-automaton.nvim",
      cmd = { "CellularAutomaton" },
      config = function()
        vim.keymap.set(
          "n",
          "<leader>fml",
          "<cmd>CellularAutomaton make_it_rain<CR>"
        )
      end,
    },
    {
      "marcussimonsen/let-it-snow.nvim",
      cmd = "LetItSnow", -- Wait with loading until command is run
      opts = {},
    },
    {
      dir = "~/github/neovim-plugins/toggl.nvim",
      cmd = {
        "Toggl",
        "TogglInit",
        "TogglList",
        "TogglConfig",
        "TogglCurrent",
        "TogglStop",
        "TogglProjects",
      },
      opts = {},
    },
    {
      dir = "~/github/neovim-plugins/go-to.nvim",
      cmd = { "ShowCommands", "EditCommands", "AddCommand", "DeleteCommand" },
      opts = {
        display_only = false,
      },
    },
    {
      "ThePrimeagen/refactoring.nvim",
      dependencies = {
        "nvim-lua/plenary.nvim",
        "nvim-treesitter/nvim-treesitter",
      },
      keys = {
        {
          "<leader>re",
          ":Refactor extract ",
          mode = "x",
          desc = "Extract to function",
        },
        {
          "<leader>rf",
          ":Refactor extract_to_file ",
          mode = "x",
          desc = "Extract to file",
        },
        {
          "<leader>rv",
          ":Refactor extract_var ",
          mode = "x",
          desc = "Extract to variable",
        },
        {
          "<leader>ri",
          ":Refactor inline_var",
          mode = { "n", "x" },
          desc = "Inline variable",
        },
        {
          "<leader>rI",
          ":Refactor inline_func",
          mode = "n",
          desc = "Inline function",
        },
        {
          "<leader>rb",
          ":Refactor extract_block",
          mode = "n",
          desc = "Extract block",
        },
        {
          "<leader>rbf",
          ":Refactor extract_block_to_file",
          mode = "n",
          desc = "Extract block to file",
        },
      },
      opts = {},
    },
    { "dstein64/vim-startuptime", cmd = "StartupTime" },
    {
      "folke/snacks.nvim",
      ---@type snacks.Config
      opts = {
        input = { enabled = false },
        picker = { enabled = true },
        image = {
          enabled = true,
          doc = {
            inline = true,
            float = true,
          },
        },
      },
    },
    {
      "folke/which-key.nvim",
      event = "VeryLazy",
      opts = {
        -- Your configuration comes here
        -- or leave it empty to use the default settings
        -- refer to the configuration section below
      },
      keys = {
        {
          "<leader>?",
          function()
            require("which-key").show { global = false }
          end,
          desc = "Buffer Local Keymaps (which-key)",
        },
      },
    },
  },
  ui = {
    backdrop = 50,
  },
}

-- Enable syntax highlighting
opt.syntax = "on"
-- Set spellchecking
opt.spelllang = "en_us"
opt.spell = true

vim.api.nvim_create_user_command("SpellDirectory", function()
  local spell_directory = "~/.local/share/nvim/site/spell"
  vim.cmd.edit(spell_directory)
end, {})

-- Disable error bells
opt.errorbells = false

-- Set tab settings
opt.tabstop = 4
opt.softtabstop = 4
opt.shiftwidth = 4
opt.expandtab = true

-- Show whitespace characters
opt.list = true
opt.listchars = "space:·,tab:>·"

-- Enable smart indentation
opt.smartindent = true

-- Show line numbers
opt.number = true

-- Disable line wrapping
opt.wrap = false
opt.textwidth = 88
opt.linebreak = true

-- Enable smart case sensitivity in searches
opt.smartcase = true

-- Disable swap and backup files
opt.swapfile = false
opt.backup = false

-- Configure undo
-- opt.undodir = '~/.vim/undodir'
-- opt.undofile = true

-- Enable incremental search
opt.incsearch = true

-- Set scroll offset
opt.scrolloff = 15

-- Set relative line numbers
opt.relativenumber = true
-- Highlight line numbers
-- vim.cmd("highlight LineNr guifg=#5eacd3")       -- Change the color code as per your preference
vim.cmd "highlight CursorLineNr guifg=#fabd2f" -- Change the color code as per your preference
opt.cursorline = true
-- Turn off the line across the screen
opt.cursorlineopt = "number"

-- Set encoding
opt.encoding = "utf-8"

-- Configure backspace behavior
opt.backspace:remove "indent"
opt.backspace:append { "indent", "eol", "start" }

-- Copy and paste to system clipboard
vim.cmd "set clipboard+=unnamedplus"
-- vim.api.nvim_set_keymap("v", "<leader>y", '"*y', { noremap = true })
--

-- opt.clipboard = "unnamedplus"

-- vim.g.clipboard = {
--     name = "WslClipboard",
--     -- copy = {
--     --     ["+"] = "clip",
--     --     ["*"] = "clip",
--     -- },
--     -- paste = {
--     --     ["+"] = 'powershell.exe -c Get-Clipboard',
--     --     ["*"] = 'powershell.exe -c Get-Clipboard',
--     -- },
--     -- paste = {
--     --     ["+"] = 'powershell.exe -c [Console]::Out.Write($(Get-Clipboard -Raw).tostring().replace("`r", ""))',
--     --     ["*"] = 'powershell.exe -c [Console]::Out.Write($(Get-Clipboard -Raw).tostring().replace("`r", ""))',
--     -- },
--     cache_enabled = 0,
-- }

vim.keymap.set("v", "<leader>y", '"+y', { noremap = true })

opt.signcolumn = "yes"

-- Set color column
opt.colorcolumn = "88"
vim.cmd "highlight ColorColumn ctermbg=0 guibg=grey"
vim.cmd [[
    autocmd FileType octo setlocal colorcolumn=0
]]
vim.cmd [[
    autocmd FileType copilot-chat setlocal colorcolumn=0
]]

-- Terminal mode escape key
vim.keymap.set("t", "<Esc>", "<C-\\><C-n>", { noremap = true, silent = true })

vim.g.markdown_fenced_languages =
  { "python", "bash=sh", "yaml", "json", "vim", "lua" }

vim.cmd [[ autocmd FileType rst setlocal syntax=off ]]

-- Go up and down with center screen
vim.keymap.set("n", "<C-d>", "<C-d>zz", { noremap = true })
vim.keymap.set("n", "<C-u>", "<C-u>zz", { noremap = true })

-- Search is in the center of the screen
vim.keymap.set("n", "n", "nzz", { noremap = true })
vim.keymap.set("n", "N", "Nzz", { noremap = true })

local function json_prettify(query)
  query = query or "."
  vim.cmd("%!jq '" .. query .. "'")
end

-- Create the command that calls the function
vim.api.nvim_create_user_command("Jq", function(opts)
  json_prettify(opts.args)
end, { nargs = "?" })

vim.api.nvim_create_user_command("JsonPrettify", json_prettify, { nargs = "?" })

local group = vim.api.nvim_create_augroup("InitGroup", { clear = true })
vim.api.nvim_create_autocmd({ "TermOpen", "TextYankPost" }, {
  group = group,
  pattern = "*",
  callback = function(ev)
    if ev.event == "TermOpen" then
      vim.cmd "startinsert | set winfixheight"
      vim.opt_local.number = false
      vim.opt_local.relativenumber = false
    else
      -- hl_op only exists on newer (nightly) Neovim; on_yank is the stable API
      local highlight = vim.hl.hl_op or vim.hl.on_yank
      highlight { timeout = 250 }
    end
  end,
})

vim.cmd [[
    command! Note execute 'edit ' .. expand('%:p:h') .. '/note.md'
]]

local function is_url(text)
  return text:match "^https?://" ~= nil
end

-- Function to open URL under cursor
local function open_url()
  local cursor_word = vim.fn.expand "<cfile>"
  if is_url(cursor_word) then
    vim.fn.system(string.format('wslview "%s"', cursor_word))
  end
end

-- Map gx to open URLs
vim.keymap.set("n", "gx", open_url, { noremap = true, silent = true })
vim.g.netrw_browsex_viewer = "wslview"

vim.o.background = "dark"
vim.cmd [[colorscheme gruvbox]]
--
-- vim.cmd "colorscheme github_dark_dimmed"

-- Define transparency function
local function enable_transparency()
  -- General background
  vim.api.nvim_set_hl(0, "Normal", { bg = "NONE", ctermbg = "NONE" })
  vim.api.nvim_set_hl(0, "NormalFloat", { bg = "NONE", ctermbg = "NONE" })
  vim.api.nvim_set_hl(0, "NonText", { bg = "NONE", ctermbg = "NONE" })
  vim.api.nvim_set_hl(0, "LineNr", { bg = "NONE", ctermbg = "NONE" })
  vim.api.nvim_set_hl(0, "SignColumn", { bg = "NONE", ctermbg = "NONE" })
  vim.api.nvim_set_hl(0, "EndOfBuffer", { bg = "NONE", ctermbg = "NONE" })

  -- Additional elements that might need transparency
  vim.api.nvim_set_hl(0, "VertSplit", { bg = "NONE", ctermbg = "NONE" })
  vim.api.nvim_set_hl(0, "Folded", { bg = "NONE", ctermbg = "NONE" })

  -- Floating windows and menus
  vim.opt.winblend = 15
  vim.opt.pumblend = 15
end
-- vim.cmd "highlight Normal guibg=NONE guifg=NONE ctermbg=NONE ctermfg=NONE"

-- -- Create autocmd to ensure transparency persists
-- vim.api.nvim_create_autocmd("ColorScheme", {
--   pattern = "*",
--   callback = enable_transparency
-- })
-- --
-- -- Enable transparency initially
-- enable_transparency()

-- Fix paste with Kitty Keyboard Protocol (KKP).
-- Ghostty KKP-encodes newlines (\n) as \e[106;5u (Ctrl+J) in paste content.
-- vim.paste splits input on \n, but none exist, so the entire paste arrives
-- as one line with embedded KKP sequences. We intercept vim.paste, replace
-- the sequences with real newlines, and re-split before passing through.
do
  local orig_paste = vim.paste
  ---@diagnostic disable-next-line: duplicate-set-field
  vim.paste = function(lines, phase)
    local text = table.concat(lines, "\n")
    -- \e[106;5u = KKP encoding of Ctrl+J (newline)
    -- \e[13;2u  = KKP encoding of Shift+Enter (also used as newline)
    text = text:gsub("\27%[106;5u", "\n")
    text = text:gsub("\27%[13;2u", "\n")
    lines = vim.split(text, "\n", { plain = true })
    return orig_paste(lines, phase)
  end
end

-- Trying to speed up the motions
vim.o.timeoutlen = 300
vim.o.ttimeoutlen = 0

-- Make sure key movements are fast and responsive
vim.o.ttyfast = true

-- Set updatetime for faster completion
vim.o.updatetime = 100

require "config.terminal"
-- require "config.issues_prs"
require "config.quick_files"
require "config.hash"
require "config.zoom"
require "config.command-helper"
require "config.register"
require "config.dump"
-- require "config.repos"
require "config.code-block"
-- require "config.worktrees"

-- Defer modules that pull in heavy dependencies (octo, luasnip, telescope) until after startup
vim.api.nvim_create_autocmd("User", {
  pattern = "VeryLazy",
  once = true,
  callback = function()
    require "config.github_queries"
    require "config.latest_prs"
    require "config.gist-comments"
    require "config.gist"
    require "config.copy-code"
    require "config.snippets"
    require "config.link"
    require "config.gitignore"
    require "config.github-browse"
    require("config.github").setup()
  end,
})

local sphinx = require "config.sphinx"

-- Function for command completion
local function complete_doc_url(arg_lead, cmd_line, cursor_pos)
  local args = vim.split(cmd_line, " ")
  local num_args = #args

  -- If the cursor is at the end of the command or after the first argument
  if num_args == 2 then -- Completing the action (e.g., :DocUrl <cursor>)
    local actions = { "open", "copy" }
    local completions = {}
    for _, action in ipairs(actions) do
      if action:find(arg_lead, 1, true) then
        table.insert(completions, action)
      end
    end
    return completions
  elseif num_args == 3 then -- Completing the version (e.g., :DocUrl open <cursor>)
    local versions = { "latest", "stable" } -- Add more versions as needed
    local completions = {}
    for _, version in ipairs(versions) do
      if version:find(arg_lead, 1, true) then
        table.insert(completions, version)
      end
    end
    return completions
  end
  return {}
end

vim.api.nvim_create_user_command("DocUrl", sphinx.handle_doc_url, {
  nargs = "*", -- Allow 0, 1, or 1 arguments
  complete = complete_doc_url,
})

local test_files = require "config.test_files"

vim.api.nvim_create_user_command("Rc", function()
  vim.cmd [[ edit ~/.zshrc ]]
end, {})

vim.api.nvim_create_user_command("GetBufInfo", function()
  vim.print(vim.inspect(test_files.buffer_info()))
end, {})

vim.keymap.set("t", "<C-n>", "<Down>", { noremap = true, silent = true })
vim.keymap.set("t", "<C-p>", "<Up>", { noremap = true, silent = true })

vim.cmd "set completeopt+=noselect"

vim.api.nvim_create_autocmd("FileType", {
  pattern = { "lua", "python", "markdown", "toml" },
  desc = "Git Blame",
  callback = function()
    local toggled = false
    vim.keymap.set("n", "<leader>B", function()
      if not toggled then
        vim.cmd "Git blame"
        toggled = true
        -- Add autocmd for when the blame buffer is closed
        vim.api.nvim_create_autocmd("BufWinLeave", {
          group = group,
          pattern = "*",
          callback = function(opts)
            if vim.bo[opts.buf].filetype == "fugitiveblame" then
              toggled = false
            end
          end,
        })
      else
        --- Find the buffer that is of file type fugitiveblame and close it
        for _, buf in ipairs(vim.api.nvim_list_bufs()) do
          if
            vim.api.nvim_buf_get_option(buf, "filetype") == "fugitiveblame"
          then
            vim.api.nvim_buf_delete(buf, { force = true })
            toggled = false
            return
          end
        end
      end
    end)
  end,
})

--- Easily make sections like
--- Parameters
--- ----------
--- or
--- Examples
--- --------
local create_underlined_section = function()
  local line = vim.api.nvim_get_current_line()
  local indent = line:match "^%s*" or "" -- capture leading whitespace
  local content = line:gsub("^%s*", "") -- remove leading whitespace
  local len = vim.fn.strwidth(content) -- get width of content without indent
  local underline = indent .. string.rep("-", len)

  -- Insert the underline below the current line
  local row = vim.api.nvim_win_get_cursor(0)[1]
  vim.api.nvim_buf_set_lines(0, row, row, false, { underline })
end

vim.keymap.set("n", "<leader>u", create_underlined_section)

vim.cmd [[ set path +=,** ]]
vim.opt.wildignore:append {
  "*/node_modules/*",
  "*/.git/*",
  "*/data/*",
  "*/.venv/*",
  "*/mlruns/*",
  "*/__pycache__/*",
  "*/cache/*",
}

vim.keymap.set("n", "]t", ":tabnext<CR>", { noremap = true, silent = true })
vim.keymap.set("n", "[t", ":tabprevious<CR>", { noremap = true, silent = true })

vim.api.nvim_create_user_command("CopyPath", function(opts)
  local path
  if opts.args == "relative" then
    path = vim.fn.expand "%"
  elseif opts.args == "name" then
    path = vim.fn.expand "%:t"
  elseif opts.args == "absolute" then
    path = vim.fn.expand "%:p"
  else
    path = vim.fn.expand "%"
  end

  if path == "" then
    vim.notify("No file path to copy", vim.log.levels.WARN)
    return
  end

  vim.fn.setreg("+", path)
  vim.notify("Copied: " .. path)
end, {
  nargs = "?",
  complete = function(argLead, cmdLine)
    return { "absolute", "relative", "name" }
  end,
})

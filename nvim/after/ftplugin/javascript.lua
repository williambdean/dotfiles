local set = vim.opt_local

set.expandtab = true
set.shiftwidth = 2
set.softtabstop = 2
set.tabstop = 2

local terminal = require "config.terminal"

local opts = {
  noremap = true,
  silent = true,
  buffer = true,
}
vim.keymap.set("n", "<leader>x", function()
  local filename = vim.fn.expand "%:p"
  terminal.open_terminal { right = true }
  terminal.send_command("node " .. filename)
end, opts)

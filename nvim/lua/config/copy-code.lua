--- Copy fenced code blocks from a markdown file to the system clipboard
--- Usage: :CopyCode             (uses ./README.md)
---        :CopyCode <file>      (any markdown file)

local conf = require("telescope.config").values
local finders = require "telescope.finders"
local pickers = require "telescope.pickers"
local previewers = require "telescope.previewers"
local actions = require "telescope.actions"
local action_state = require "telescope.actions.state"
local themes = require "telescope.themes"

local lang_map = {
  bash = "sh",
  console = "sh",
  shell = "sh",
  terminal = "sh",
  yml = "yaml",
  py = "python",
}

local function normalize_lang(lang)
  if not lang or lang == "" then
    return "text"
  end
  return lang_map[lang] or lang
end

local M = {}

---Extract fenced code blocks (``` or ~~~) from a list of lines.
---@param lines string[]
---@return table[] list of { lang = string, lines = string[] }
function M.parse_code_blocks(lines)
  local blocks = {}
  local fence_char = nil
  local fence_len = 0
  local lang = "text"
  local content = {}

  for _, line in ipairs(lines) do
    if fence_char == nil then
      local marker, info = line:match "^(%`+)(.*)$"
      if not marker then
        marker, info = line:match "^(~+)(.*)$"
      end
      if marker and #marker >= 3 then
        fence_char = marker:sub(1, 1)
        fence_len = #marker
        lang = info:match "%s*(%S+)" or "text"
        lang = lang:gsub("^{%.", ""):gsub("}$", "")
        content = {}
      end
    else
      local close = line:match("^(" .. fence_char .. "+)%s*$")
      if close and #close >= fence_len then
        table.insert(blocks, { lang = lang, lines = content })
        fence_char = nil
        fence_len = 0
        lang = "text"
        content = {}
      else
        table.insert(content, line)
      end
    end
  end

  if fence_char ~= nil and #content > 0 then
    table.insert(blocks, { lang = lang, lines = content })
  end

  return blocks
end

---Build a searchable one-line display for a code block.
---@param block table
---@return string
function M.block_display(block)
  local lang = block.lang ~= "" and block.lang or "text"
  local first_line = ""
  for _, line in ipairs(block.lines) do
    if line:match "%S" then
      first_line = vim.trim(line)
      break
    end
  end
  if first_line == "" then
    return lang
  end
  if #first_line > 60 then
    first_line = first_line:sub(1, 57) .. "..."
  end
  return lang .. "  " .. first_line
end

---Resolve the markdown file to read. Defaults to README.md in the cwd.
---@param arg string|nil
---@return string|nil
local function resolve_file(arg)
  local path
  if arg and arg ~= "" then
    path = vim.fn.fnamemodify(arg, ":p")
  else
    path = vim.fn.getcwd() .. "/README.md"
  end
  if vim.fn.filereadable(path) == 0 then
    vim.notify("File not found: " .. path, vim.log.levels.ERROR)
    return nil
  end
  return path
end

---Copy the selected blocks to the system clipboard.
---@param blocks table[]
function M.copy_blocks(blocks)
  local parts = {}
  local langs = {}
  for _, block in ipairs(blocks) do
    table.insert(parts, table.concat(block.lines, "\n"))
    table.insert(langs, normalize_lang(block.lang))
  end
  local text = table.concat(parts, "\n\n") .. "\n"
  vim.fn.setreg("+", text)
  vim.notify(
    string.format(
      "Copied %d code block(s) (%s)",
      #blocks,
      table.concat(langs, ", ")
    )
  )
end

local dropdown_opts = themes.get_dropdown {
  layout_config = {
    width = 0.6,
    height = 0.6,
  },
  prompt_title = "Code blocks",
}

local function open_picker(blocks, on_select)
  local opts = vim.deepcopy(dropdown_opts)
  pickers
    .new(opts, {
      finder = finders.new_table {
        results = blocks,
        entry_maker = function(block)
          return {
            value = block,
            display = block.display,
            ordinal = block.display,
          }
        end,
      },
      sorter = conf.generic_sorter(opts),
      previewer = previewers.new_buffer_previewer {
        title = "Code block",
        define_preview = function(self, entry)
          local block = entry.value
          local lines = block.lines
          if #lines == 0 then
            lines = { "" }
          end
          if vim.api.nvim_buf_line_count(self.state.bufnr) ~= #lines then
            vim.api.nvim_buf_set_lines(self.state.bufnr, 0, -1, false, lines)
          end
          vim.api.nvim_set_option_value(
            "filetype",
            normalize_lang(block.lang),
            {
              scope = "local",
              buf = self.state.bufnr,
            }
          )
        end,
      },
      attach_mappings = function(prompt_bufnr)
        actions.select_default:replace(function()
          local picker = action_state.get_current_picker(prompt_bufnr)
          local selections = picker:get_multi_selection()
          local selection = action_state.get_selected_entry()
          actions.close(prompt_bufnr)
          if selection == nil then
            return
          end
          local blocks
          if #selections > 0 then
            blocks = vim.tbl_map(function(entry)
              return entry.value
            end, selections)
          else
            blocks = { selection.value }
          end
          on_select(blocks)
        end)
        return true
      end,
    })
    :find()
end

vim.api.nvim_create_user_command("CopyCode", function(opts)
  local path = resolve_file(opts.args)
  if not path then
    return
  end

  local blocks = M.parse_code_blocks(vim.fn.readfile(path))
  if #blocks == 0 then
    vim.notify("No code blocks found in " .. path, vim.log.levels.ERROR)
    return
  end

  for _, block in ipairs(blocks) do
    block.display = M.block_display(block)
  end

  open_picker(blocks, M.copy_blocks)
end, {
  nargs = "?",
  complete = "file",
  desc = "Copy fenced code blocks from a markdown file to the clipboard",
})

return M

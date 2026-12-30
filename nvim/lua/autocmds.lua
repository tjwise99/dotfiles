local autocmd = vim.api.nvim_create_autocmd
local group = vim.api.nvim_create_augroup("explorer", { clear = true })

local piped = false
autocmd("StdinReadPre", {
  group = group,
  callback = function()
    piped = true
  end,
})

-- Open the file tree on launch. A bare launch puts the cursor in the tree; a
-- launch with a file keeps it in the file. A directory argument opens in oil.
autocmd("VimEnter", {
  group = group,
  callback = function()
    local ft = vim.bo.filetype
    if piped or vim.wo.diff or ft == "gitcommit" or ft == "gitrebase" or ft == "oil" or vim.bo.buftype ~= "" then
      return
    end
    if vim.fn.argc() > 0 and vim.fn.isdirectory(vim.fn.argv(0)) == 1 then
      return
    end
    require("nvim-tree.api").tree.toggle { focus = vim.fn.argc() == 0, find_file = vim.fn.argc() > 0 }
  end,
})

local function is_blank(buf)
  return vim.api.nvim_buf_get_name(buf) == "" and vim.bo[buf].buftype == "" and not vim.bo[buf].modified
end

---Close every given window, so that quitting the tree exits, when all of them are blank.
local function close_blank(windows)
  local all_blank = vim.iter(windows):all(function(win)
    return is_blank(vim.api.nvim_win_get_buf(win))
  end)
  if all_blank then
    for _, win in ipairs(windows) do
      vim.api.nvim_win_close(win, false)
    end
  end
end

---Close the tree, so that quitting the last file exits, and reopen it if the quit is refused.
local function close_tree(file_window)
  local tree = require("nvim-tree.api").tree
  tree.close()
  vim.schedule(function()
    if vim.api.nvim_win_is_valid(file_window) then
      tree.toggle { focus = false, find_file = true }
    end
  end)
end

-- One :q exits when only the tree and one file, or the tree and blank buffers, are open.
autocmd("QuitPre", {
  group = group,
  callback = function()
    local current = vim.api.nvim_get_current_win()
    local others = vim.tbl_filter(function(win)
      return win ~= current and vim.api.nvim_win_get_config(win).relative == ""
    end, vim.api.nvim_tabpage_list_wins(0))

    if vim.bo.filetype == "NvimTree" then
      close_blank(others)
    elseif #others == 1 and vim.bo[vim.api.nvim_win_get_buf(others[1])].filetype == "NvimTree" then
      close_tree(current)
    end
  end,
})

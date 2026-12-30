-- The shortcuts worth knowing, in a floating window. Written by hand: a changed mapping is changed here too.
local M = {}

local sections = {
  {
    "Find and open",
    { "Space f f", "open a file by name" },
    { "Space f w", "search text in the project" },
    { "Space f o", "recently opened files" },
    { "Ctrl-n", "show or hide the file tree" },
    { "Tab / Shift-Tab", "next / previous open file" },
    { "Space x", "close this file" },
    { "Ctrl-h / Ctrl-l", "move to the window on the left / right" },
  },
  {
    "Read and change code",
    { "gd, then Ctrl-o", "go to the definition, then back" },
    { "K", "show docs and type" },
    { "grr", "find everywhere it is used" },
    { "Space r a", "rename it everywhere" },
    { "Space c a", "offer fixes for this problem" },
    { "]d / [d", "next / previous problem" },
    { "Space /", "comment or uncomment" },
  },
  {
    "Terminal",
    { "Alt-h", "open or hide it, below the file" },
    { "Ctrl-x", "go back to the file, leaving it open" },
  },
  {
    "Run tests",
    { "Space n t t", "run the test under the cursor" },
    { "Space n t f", "run every test in this file" },
    { "Space n t o", "show the test's output" },
  },
  {
    "Debug",
    { "Space d b", "set or clear a breakpoint" },
    { "Space d p r", "debug this Python test" },
    { "Space d g t", "debug this Go test" },
    { "Space d r", "start or continue" },
    { "Space d o / d i", "step over / into" },
    { "Space d t", "stop" },
  },
}

function M.open()
  local lines, headings = {}, {}
  for _, section in ipairs(sections) do
    table.insert(lines, "")
    table.insert(lines, "  " .. section[1])
    table.insert(headings, #lines)
    for i = 2, #section do
      table.insert(lines, ("    %-18s %s  "):format(section[i][1], section[i][2]))
    end
  end
  table.insert(lines, "")

  local buf = vim.api.nvim_create_buf(false, true)
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  for _, line in ipairs(headings) do
    vim.api.nvim_buf_set_extmark(
      buf,
      vim.api.nvim_create_namespace "cheatsheet",
      line - 1,
      0,
      { line_hl_group = "Title" }
    )
  end
  vim.bo[buf].modifiable = false
  vim.bo[buf].bufhidden = "wipe"

  local width = 0
  for _, line in ipairs(lines) do
    width = math.max(width, #line)
  end
  local height = math.min(#lines, vim.o.lines - 4)
  vim.api.nvim_open_win(buf, true, {
    relative = "editor",
    style = "minimal",
    border = "rounded",
    title = " Shortcuts (q to close) ",
    title_pos = "center",
    width = width,
    height = height,
    row = math.floor((vim.o.lines - height) / 2) - 1,
    col = math.floor((vim.o.columns - width) / 2),
  })
  for _, key in ipairs { "q", "<Esc>" } do
    vim.keymap.set("n", key, "<cmd>close<cr>", { buffer = buf })
  end
end

return M

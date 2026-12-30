-- The shortcuts worth knowing, in a floating window. Written by hand: a changed mapping is changed here too.
local M = {}

local columns = {
  {
    {
      "Panels (Alt, even while typing)",
      { "Alt-h j k l", "move left, down, up, right" },
      { "Alt-n", "show or hide the file tree" },
      { "Alt-t", "show or hide the terminal" },
      { "Alt-s", "save" },
    },
    {
      "In the file tree",
      { "Enter", "open the file" },
      { "a", "new file (end with / for a folder)" },
      { "r", "rename" },
      { "d", "delete, after asking" },
      { "c / x, then p", "copy / cut, then paste" },
    },
    {
      "In a file",
      { "i, then Esc", "start typing, then stop" },
      { "u / Ctrl-r", "undo / redo" },
      { "yy / dd", "copy / cut the line" },
      { "V, then y or d", "select lines, then copy or cut" },
      { "p", "paste" },
      { "/text, then n / N", "search, then next / previous" },
      { "gg / G", "top / bottom of the file" },
      { "Space /", "comment or uncomment" },
    },
  },
  {
    {
      "Find and open",
      { "Space f f", "open a file by name" },
      { "Space f w", "search text in the project" },
      { "Space f o", "recently opened files" },
      { "Tab / Shift-Tab", "next / previous open file" },
      { "Space x", "close this file" },
    },
    {
      "Understand and fix code",
      { "gd, then Ctrl-o", "go to the definition, then back" },
      { "K", "show docs and type" },
      { "grr", "find everywhere it is used" },
      { "Space r a", "rename it everywhere" },
      { "Space c a", "offer fixes for this problem" },
      { "]d / [d", "next / previous problem" },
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
  },
}

---The lines of a column's sections, and which of them are headings.
local function render(sections)
  local lines, headings = {}, {}
  for _, section in ipairs(sections) do
    table.insert(lines, "")
    table.insert(lines, "  " .. section[1])
    headings[#lines] = true
    for i = 2, #section do
      table.insert(lines, ("    %-18s %s"):format(section[i][1], section[i][2]))
    end
  end
  return lines, headings
end

---The width of the widest line.
local function width_of(lines)
  local width = 0
  for _, line in ipairs(lines) do
    width = math.max(width, #line)
  end
  return width
end

function M.open()
  local left, left_headings = render(columns[1])
  local right, right_headings = render(columns[2])
  local left_width = width_of(left)
  local lines, marks = {}, {}

  if left_width + width_of(right) + 6 <= vim.o.columns then
    for i = 1, math.max(#left, #right) do
      lines[i] = ("%-" .. left_width .. "s%s"):format(left[i] or "", right[i] or "")
      if left_headings[i] then
        table.insert(marks, { i - 1, 0, left_width })
      end
      if right_headings[i] then
        table.insert(marks, { i - 1, left_width, #lines[i] })
      end
    end
  else
    local headings
    lines, headings = render(vim.list_extend(vim.list_slice(columns[1]), columns[2]))
    for line in pairs(headings) do
      table.insert(marks, { line - 1, 0, #lines[line] })
    end
  end
  table.insert(lines, "")

  local buf = vim.api.nvim_create_buf(false, true)
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  local namespace = vim.api.nvim_create_namespace "cheatsheet"
  for _, mark in ipairs(marks) do
    vim.api.nvim_buf_set_extmark(buf, namespace, mark[1], mark[2], { end_col = mark[3], hl_group = "Title" })
  end
  vim.bo[buf].modifiable = false
  vim.bo[buf].bufhidden = "wipe"

  local width = width_of(lines) + 2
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

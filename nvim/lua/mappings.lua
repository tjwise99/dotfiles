require "nvchad.mappings"

-- add yours here

local map = vim.keymap.set

map("n", ";", ":", { desc = "CMD enter command mode" })
map("i", "jk", "<ESC>")
-- Alt-? under each name a terminal may report it by; the extended key protocol keeps Shift separate.
for _, key in ipairs { "<A-?>", "<A-S-/>", "<A-S-?>" } do
  map({ "n", "i", "t" }, key, function()
    vim.cmd.stopinsert()
    require("cheatsheet").open()
  end, { desc = "Shortcut cheatsheet" })
end

-- NvChad mappings that duplicate another or the cheatsheet, hide line numbers, or copy the whole file.
for _, key in ipairs { "<leader>h", "<leader>v", "<leader>e", "<leader>n", "<leader>rn", "<leader>ch", "<C-c>" } do
  vim.keymap.del("n", key)
end
vim.keymap.del({ "n", "t" }, "<A-v>")

-- Panels: Alt, from normal, insert and terminal mode alike. NvChad's Ctrl versions go, since the
-- shell in a terminal panel needs those keys.
for _, key in ipairs { "h", "j", "k", "l" } do
  vim.keymap.del("n", "<C-" .. key .. ">")
end
vim.keymap.del("n", "<C-n>")
vim.keymap.del("n", "<C-s>")
vim.keymap.del({ "n", "t" }, "<A-h>")
vim.keymap.del({ "n", "t" }, "<A-i>")

for key, side in pairs { h = "left", j = "below", k = "above", l = "right" } do
  map({ "n", "i", "t" }, "<A-" .. key .. ">", function()
    vim.cmd.stopinsert()
    vim.cmd.wincmd(key)
    if vim.bo.buftype == "terminal" then
      vim.cmd.startinsert()
    end
  end, { desc = "Panel " .. side })
end
map({ "n", "i", "t" }, "<A-n>", "<cmd>NvimTreeToggle<cr>", { desc = "Panel file tree" })
map({ "n", "i", "t" }, "<A-t>", function()
  require("nvchad.term").toggle { pos = "sp", id = "htoggleTerm" }
end, { desc = "Panel terminal" })
map({ "n", "i" }, "<A-s>", "<cmd>write<cr>", { desc = "Save" })

-- LSP
map("n", "<leader>ca", "<cmd> lua vim.lsp.buf.code_action() <cr>", { desc = "Code action" })

-- Refactoring
map("x", "<leader>re", ":Refactor extract ")
map("x", "<leader>rf", ":Refactor extract_to_file ")
map("x", "<leader>rv", ":Refactor extract_var ")
map({ "n", "x" }, "<leader>ri", ":Refactor inline_var")
map("n", "<leader>rI", ":Refactor inline_func")
map("n", "<leader>rb", ":Refactor extract_block")
map("n", "<leader>rbf", ":Refactor extract_block_to_file")

-- DAP
map("n", "<leader>db", "<cmd> DapToggleBreakpoint <cr>", { desc = "Toggle breakpoint" })
map("n", "<leader>dr", "<cmd> DapContinue <cr>", { desc = "Start/continue debugger" })
map("n", "<leader>do", "<cmd> DapStepOver <cr>", { desc = "Step over" })
map("n", "<leader>di", "<cmd> DapStepInto <cr>", { desc = "Step into" })
map("n", "<leader>dO", "<cmd> DapStepOut <cr>", { desc = "Step out" })
map("n", "<leader>dt", "<cmd> DapTerminate <cr>", { desc = "Terminate session" })
map("n", "<leader>dc", function()
  require("dap").run_to_cursor()
end, { desc = "Run to cursor" })
map("n", "<leader>dK", function()
  require("dap.ui.widgets").hover()
end, { desc = "Evaluate under cursor" })
map("n", "<leader>dus", function()
  local widgets = require "dap.ui.widgets"
  local sidebar = widgets.sidebar(widgets.scopes)
  sidebar.open()
end, { desc = "Open debugging sidebar" })
map("n", "<leader>dui", function()
  require("dapui").toggle()
end, { desc = "Open debugger view" })

-- DAP Go
map({ "n" }, "<leader>dgt", function()
  require("dap-go").debug_test()
end, { desc = "Debug go test" })
map({ "n" }, "<leader>dgl", function()
  require("dap-go").debug_last()
end, { desc = "Debug last go test" })

-- Gopher
map({ "n" }, "<leader>gsj", "<cmd> GoTagAdd json <CR>", { desc = "Add JSON struct tags" })
map({ "n" }, "<leader>gsy", "<cmd> GoTagAdd yaml <CR>", { desc = "Add YAML struct tags" })
map({ "n" }, "<leader>gcm", "<cmd> GoCmt <CR>", { desc = "Add doc comment" })
map({ "n" }, "<leader>ger", "<cmd> GoIfErr <CR>", { desc = "Add error handling boilerplate" })
map({ "n" }, "<leader>gim", "<cmd> GoImpl <CR>", { desc = "Add interface implementation" })

-- DAP Python
map({ "n" }, "<leader>dpr", function()
  require("dap-python").test_method()
end, { desc = "Debug Python test" })

-- neotest
map({ "n" }, "<leader>ntt", "<cmd> Neotest run <cr>", { desc = "Run test at cursor" })
map({ "n" }, "<leader>ntf", "<cmd> Neotest run file <cr>", { desc = "Run tests in file" })
map({ "n" }, "<leader>nts", "<cmd> Neotest summary <cr>", { desc = "Open the summary panel" })
map({ "n" }, "<leader>nto", "<cmd> Neotest output <cr>", { desc = "Open the output" })
map({ "n" }, "<leader>ntw", function()
  require("neotest").watch.toggle(vim.fn.expand "%")
end, { desc = "Open the output" })

-- map({ "n", "i", "v" }, "<C-s>", "<cmd> w <cr>")

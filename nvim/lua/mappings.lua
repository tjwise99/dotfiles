require "nvchad.mappings"

-- add yours here

local map = vim.keymap.set

map("n", ";", ":", { desc = "CMD enter command mode" })
map("i", "jk", "<ESC>")
map("n", "<leader>ch", function()
  require("cheatsheet").open()
end, { desc = "Shortcut cheatsheet" })

-- Terminal
vim.keymap.del({ "n", "t" }, "<A-i>") -- NvChad's floating terminal
map("t", "<C-x>", "<C-\\><C-n><C-w>p", { desc = "Go back to the file from the terminal" })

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

-- The shared formatter settings and compile databases of a repository checked by wise-ci.
local M = {}

---The root of the wise-ci repository holding a file, or nil.
function M.root(path)
  return vim.fs.root(path, "wise-ci.toml")
end

---A settings file of the wise-ci version the repository has installed, or nil.
function M.config(path, name)
  local root = M.root(path)
  if not root then
    return nil
  end
  -- wise-ci installs itself editable, so its own settings are in its source tree.
  local found = vim.fn.glob(root .. "/.venv/lib/python*/site-packages/wise_ci/" .. name, true, true)[1]
    or root .. "/wise_ci/" .. name
  return vim.uv.fs_stat(found) and found or nil
end

---The directory of the first built compile database wise-ci.toml names, or nil. Reads only
---`compile-commands`, an array of strings under `[cpp]`; it is not a TOML parser.
function M.compile_commands_dir(root)
  local file = io.open(root .. "/wise-ci.toml")
  if not file then
    return nil
  end
  local text = ("\n" .. file:read "*a" .. "\n["):gsub("#[^\n]*", "")
  file:close()
  local cpp = text:match "\n%[cpp%](.-)\n%[" or ""
  local list = cpp:match "\n%s*compile%-commands%s*=%s*(%b[])" or ""
  for _, entry in list:gmatch "([\"'])(.-)%1" do
    local database = root .. "/" .. entry
    if vim.uv.fs_stat(database) then
      return vim.fs.dirname(database)
    end
  end
end

---The newest Node tools wise-ci has cached, which hold Prettier and its Svelte plugin, or nil.
function M.node_modules()
  local newest, newest_time
  for _, dir in ipairs(vim.fn.glob("~/.cache/wise-ci/typescript/*/node_modules", true, true)) do
    local plugin = vim.uv.fs_stat(dir .. "/prettier-plugin-svelte/plugin.js")
    local stat = vim.uv.fs_stat(dir)
    if plugin and stat and (not newest_time or stat.mtime.sec > newest_time) then
      newest, newest_time = dir, stat.mtime.sec
    end
  end
  return newest
end

return M

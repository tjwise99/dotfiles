local wise_ci = require "wise_ci"

---A formatter that runs with a wise-ci settings file, and only where that file is installed.
---Its `args` is called with the settings file's path, then conform's context.
local function with_config(name, formatter)
  local args = formatter.args
  formatter.args = function(_, ctx)
    return args(wise_ci.config(ctx.filename, name), ctx)
  end
  formatter.condition = function(_, ctx)
    return wise_ci.config(ctx.filename, name) ~= nil
  end
  return formatter
end

local prettier = with_config("typescript/prettier.json", {
  command = function()
    local modules = wise_ci.node_modules()
    return modules and modules .. "/.bin/prettier" or "prettier"
  end,
  args = function(config, ctx)
    local args = { "--no-editorconfig", "--ignore-path", "/dev/null", "--config", config }
    local modules = wise_ci.node_modules()
    if modules then
      vim.list_extend(args, { "--plugin", modules .. "/prettier-plugin-svelte/plugin.js" })
    end
    return vim.list_extend(args, { "--stdin-filepath", ctx.filename })
  end,
})

-- Mason's Prettier has no Svelte plugin, so without wise-ci's cached one a Svelte file is skipped.
local has_settings = prettier.condition
prettier.condition = function(self, ctx)
  return has_settings(self, ctx) and (vim.bo[ctx.buf].filetype ~= "svelte" or wise_ci.node_modules() ~= nil)
end

return {
  formatters_by_ft = {
    c = { "wise_clang_format" },
    cpp = { "wise_clang_format" },
    go = { "wise_golangci" },
    javascript = { "wise_prettier" },
    lua = { "stylua" },
    python = { "wise_ruff" },
    sh = { "wise_shfmt" },
    svelte = { "wise_prettier" },
    typescript = { "wise_prettier" },
  },

  formatters = {
    wise_clang_format = with_config("cpp/clang-format.yml", {
      command = "clang-format",
      args = function(config, ctx)
        return { "--style=file:" .. config, "--assume-filename", ctx.filename }
      end,
    }),
    wise_golangci = with_config("go/golangci.yml", {
      command = "golangci-lint",
      args = function(config)
        return { "fmt", "--stdin", "--config", config }
      end,
    }),
    wise_prettier = prettier,
    wise_ruff = with_config("python/ruff.toml", {
      command = "ruff",
      args = function(config, ctx)
        return { "format", "--config", config, "--stdin-filename", ctx.filename, "-" }
      end,
    }),
    -- wise-ci passes shfmt its style as arguments, not as a settings file.
    wise_shfmt = {
      command = "shfmt",
      args = { "-i", "2", "-ci", "-bn", "-filename", "$FILENAME" },
      condition = function(_, ctx)
        return wise_ci.root(ctx.filename) ~= nil
      end,
    },
  },

  -- Saving formats only in a repository whose format wise-ci checks.
  format_on_save = function(buf)
    if wise_ci.root(vim.api.nvim_buf_get_name(buf)) then
      return { timeout_ms = 5000, lsp_format = "never" }
    end
  end,
}

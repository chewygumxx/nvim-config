#!/bin/false
-- vim:set expandtab shiftwidth=4 filetype=lua:
-- SPDX-License-Identifier: GPL-3.0-only

--
--
-- ~chewygumxx/nvim-config.git
-- ::: :/lua/spec/conform_nvim/formatters.lua
--
--

--
-- `opts.formatters` for `lua/spec/conform.nvim.lua`: overrides of
-- conform.nvim's built-in formatter definitions, and the definitions of
-- formatters it does not bundle.
--

---@module "conform"

---@type table<string, conform.FormatterConfigOverride>
local M = {}

-- Unlike prettier's "json" parser, "jsonc" honors `trailingComma` and
-- defaults to "all".
M.prettier_jsonc = {
    inherit = "prettier",
    append_args = { "--trailing-comma", "none" },
}

-- sqlfluff refuses to run without a dialect, and conform's built-in
-- definition sets require_cwd = true against markers (.sqlfluff,
-- pyproject.toml, etc.) that a fresh SQL file won't have yet; default to
-- sqlite and always run, so a project's own .sqlfluff can still override
-- the dialect later.
M.sqlfluff = {
    append_args = { "--dialect", "sqlite" },
    require_cwd = false,
}

-- Not bundled with conform.nvim. --dialect is forced rather than relying
-- on shuck's own auto-detection, same rationale as sqlfluff's --dialect
-- above: deterministic regardless of shebang or file extension.
M.shuck = {
    command = "shuck",
    stdin   = true,
    cwd     = function(_, ctx)
        return vim.fs.root(ctx.dirname, { ".shuck.toml", "shuck.toml" })
    end,
    args    = function(_, ctx)
        local ret     = {
            "format",
            "-",
            "--stdin-filename",
            ctx.filename,
            "--dialect",
            "zsh",
        }
        local default = {
            "--indent-style",
            "space",
            "--indent-width",
            "4",
            "--space-redirects",
            "--keep-padding",
            "--switch-case-indent",
        }

        if not vim.fs.root(ctx.dirname, { ".shuck.toml", "shuck.toml" }) then
            vim.list_extend(ret, default)
        end

        return ret
    end,
}

-- Not bundled with conform.nvim
M.luafmt = {
    command = "luafmt",
    args    = { "--stdin" },
    stdin   = true,
    cwd     = function(_, ctx)
        return vim.fs.root(ctx.dirname, { ".luafmt.toml", "luafmt.toml" })
    end,
}

return M

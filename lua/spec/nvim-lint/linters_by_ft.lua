#!/bin/false
-- vim:set expandtab shiftwidth=4 filetype=lua:
-- SPDX-License-Identifier: GPL-3.0-only

--
--
-- ~chewygumxx/nvim-config.git
-- ::: :/lua/spec/nvim-lint/linters_by_ft.lua
--
--

--
-- `linters_by_ft` for `lua/spec/nvim-lint.lua`: which linters run after a
-- write, per filetype. Required inside the spec's `config`, so it loads
-- when nvim-lint does.
--

local lua_checker = require("util.lua_checker")

---@type table<string, string[]>
local M = {
    -- Switchable via XXLuaChecker; see util.lua_checker.
    lua    = lua_checker.linters(),
    python = { "ruff" },
    sh     = { "shellcheck" },
    sql    = { "sqlfluff" },
    -- shellcheck explicitly doesn't support zsh; shuck is the one
    -- linter here that understands zsh-specific syntax.
    zsh      = { "shuck" },
    yaml     = { "yamllint" },
    markdown = { "markdownlint-cli2" },
    -- jsonlint rejects comments, so only plain "json" is linted;
    -- "jsonc" (tsconfig.json, VSCode settings, etc.) relies on
    -- jsonls's own diagnostics instead.
    json = { "jsonlint" },
}

return M

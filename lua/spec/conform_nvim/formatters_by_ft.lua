#!/bin/false
-- vim:set expandtab shiftwidth=4 filetype=lua:
-- SPDX-License-Identifier: GPL-3.0-only

--
--
-- ~chewygumxx/nvim-config.git
-- ::: :/lua/spec/conform_nvim/formatters_by_ft.lua
--
--

--
-- `opts.formatters_by_ft` for `lua/spec/conform.nvim.lua`: which
-- formatters run on save, per filetype.
--

---@module "conform"

---@type table<string, conform.FiletypeFormatter>
local M = {
    yaml = { "prettier" },
    -- Explicit, so format_on_save never falls back to remark_ls: its
    -- formatter forces "*" bullets and mangles YAML frontmatter it
    -- doesn't recognize.
    markdown = { "prettier" },
    toml     = { "tombi" },
    python   = { "ruff_format" },
    sh       = { "shfmt" },
    sql      = { "sqlfluff" },
    -- shfmt has no zsh dialect; shuck is the one formatter here that
    -- understands zsh-specific syntax.
    zsh = { "shuck" },
}

M.lua = function(bufnr)
    if vim.fs.root(bufnr, { ".luafmt.toml", "luafmt.toml" }) then
        return { "luafmt" }
    end
    if vim.fs.root(bufnr, { ".stylua.toml", "stylua.toml" }) then
        return { "stylua" }
    end
    return { "luafmt" }
end

-- Biome or prettier, by the same rule `lsp/biome.lua` starts the server
-- by, so the formatter never disagrees with the diagnostics.
---@type table<string, string>
local prettier_for = {
    javascript      = "prettier",
    javascriptreact = "prettier",
    typescript      = "prettier",
    typescriptreact = "prettier",
    json            = "prettier",
    jsonc           = "prettier_jsonc",
}

for ft, prettier in pairs(prettier_for) do
    ---@param bufnr integer
    ---@return string[]
    M[ft] = function(bufnr)
        if require("util.biome").enabled(bufnr) then
            return { "biome" }
        end
        return { prettier }
    end
end

return M

#!/bin/false
-- vim:set expandtab shiftwidth=4 filetype=lua:
-- SPDX-License-Identifier: GPL-3.0-only

--
--
-- ~chewygumxx/nvim-config.git
-- ::: :/lua/spec/nvim-lint.lua
--
--

--
-- Lints the buffer on write, using per-filetype linters resolved through
-- mason-tool-installer.
-- https://github.com/mfussenegger/nvim-lint
--

---@module "lazy"

---@type LazyPluginSpec
local M = {
    "mfussenegger/nvim-lint",
    event = "VeryLazy",
}

M.config = function()
    ---@type lint
    local lint         = require("lint")
    local yamllint     = require("util.yamllint")
    lint.linters_by_ft = require("spec.nvim-lint.linters_by_ft")

    require("spec.nvim-lint.linters")(lint)

    ---@type integer
    local augroup = vim.api.nvim_create_augroup("XXLint", { clear = true })
    vim.api.nvim_create_autocmd("BufWritePost", {
        group = augroup,
        callback = function(args)
            ---@type string
            local ft = vim.bo[args.buf].filetype
            -- nvim-lint runs a compound filetype's every component, so
            -- "yaml.gitlab" reaches yamllint too.
            if vim.split(ft, ".", { plain = true })[1] == "yaml" then
                lint.try_lint(nil, { cwd = yamllint.cwd(args.buf) })
                return
            end
            if ft ~= "lua" then
                lint.try_lint()
                return
            end

            -- The bundled `selene` linter has no `cwd` of its own and
            -- falls back to Neovim's process cwd, so `selene.toml` (and
            -- the std files it references) only resolve when Neovim
            -- happens to have been started from the repo root; resolve
            -- it per-buffer instead.
            lint.try_lint(nil, {
                cwd = vim.fs.root(args.buf, "selene.toml"),
            })
        end,
    })
end

return M

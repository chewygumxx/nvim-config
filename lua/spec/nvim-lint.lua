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
    lint.linters_by_ft = require("spec.nvim-lint.linters_by_ft")

    require("spec.nvim-lint.linters")(lint)
    require("spec.nvim-lint.autocmd")(lint)
end

return M

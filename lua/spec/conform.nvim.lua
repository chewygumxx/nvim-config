#!/bin/false
-- vim:set expandtab shiftwidth=4 filetype=lua:
-- SPDX-License-Identifier: GPL-3.0-only

--
--
-- ~chewygumxx/nvim-config.git
-- ::: :/lua/spec/conform.nvim.lua
--
--

--
-- Formats the buffer on save, using per-filetype formatters resolved
-- through mason-tool-installer.
-- https://github.com/stevearc/conform.nvim
--

---@module "lazy"
---@module "conform"

---@type LazyPluginSpec
local M = {
    "stevearc/conform.nvim",
    lazy = false,

    ---@type conform.setupOpts
    opts = {},
}

M.opts.format_on_save = {
    timeout_ms = 500,
    lsp_format = "fallback",
}

M.opts.formatters_by_ft = require("spec.conform_nvim.formatters_by_ft")

M.opts.formatters = require("spec.conform_nvim.formatters")

return M

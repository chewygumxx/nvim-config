#!/bin/false
-- vim:set expandtab shiftwidth=4 filetype=lua:
-- SPDX-License-Identifier: GPL-3.0-only

--
--
-- ~chewygumxx/nvim-config.git
-- ::: :/lua/spec/nvim-treesitter.lua
--
--

--
-- Neovim treesitter parser manager and query collection. Also includes
-- staged features for potential future Neovim-native implementation.
--

---@module "lazy"

---@type LazyPluginSpec
local M = {
    url    = "https://github.com/nvim-treesitter/nvim-treesitter.git",
    branch = "main",
    lazy   = false,
    build  = ":TSUpdate",
}

-- Register predicates before plugins can load queries during startup.
M.init = function()
    require("util.treesitter").setup()
end

-- Ripped from:
-- https://www.reddit.com/r/neovim/comments/1pndf9e/my_new_nvimtreesitter_configuration_for_the_main/
M.config = function()
    -- Termux ships its compiler under `$PREFIX/bin`, not a system path.
    -- Without an explicit CC/CXX, `tree-sitter build`'s underlying Rust `cc`
    -- crate misdetects the host toolchain as a cross-compiler and looks for
    -- a nonexistent `aarch64-linux-android-gcc` instead.
    if vim.env.TERMUX_VERSION then
        ---@type string
        local prefix = vim.env.PREFIX
        vim.env.CC   = vim.env.CC or prefix .. "/bin/clang"
        vim.env.CXX  = vim.env.CXX or prefix .. "/bin/clang++"
    end

    vim.treesitter.language.register("ini", "conf")
    vim.treesitter.language.register("gotmpl", "template")

    ---@type nvim-treesitter
    local ts               = require("nvim-treesitter")
    local ensure_installed = require("spec.nvim-treesitter.ensure_installed")
    local ignore_filetypes = require("spec.nvim-treesitter.ignore_filetypes")
    -- Install core parsers after lazy.nvim finishes loading all plugins
    vim.api.nvim_create_autocmd("User", {
        pattern  = "LazyDone",
        once     = true,
        callback = function()
            ts.install(ensure_installed, { max_jobs = 8 })
        end,
    })

    require("spec.nvim-treesitter.attach")(ts, ignore_filetypes)
end

return M

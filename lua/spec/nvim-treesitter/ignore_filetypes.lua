#!/bin/false
-- vim:set expandtab shiftwidth=4 filetype=lua:
-- SPDX-License-Identifier: GPL-3.0-only

--
--
-- ~chewygumxx/nvim-config.git
-- ::: :/lua/spec/nvim-treesitter/ignore_filetypes.lua
--
--

--
-- The filetypes `lua/spec/nvim-treesitter.lua` never starts a parser for.
--

-- Chrome/UI buffers from installed plugins that were never meant to have a
-- parser: cross-referenced against `require("nvim-treesitter.parsers")`'s
-- actual registry (not guessed), so this only lists names confirmed absent
-- from it.
---@type string[]
local M = {
    "notify",
    "noice",
    "fidget",
    "checkhealth",
    "lazy",
    "lazy_backdrop",
    "man",
    "mason",
    "mason_backdrop",
    "qf",  -- QuickFix
    "git", -- fzf-lua's/lazy.nvim's diff previewers, not tree-sitter-diff

    "snacks_dashboard",
    "snacks_input",
    "snacks_layout_box",
    "snacks_notif",
    "snacks_notif_history",
    "snacks_picker_input",
    "snacks_picker_list",
    "snacks_picker_preview",
    "snacks_terminal",
    "snacks_win",
    "snacks_win_backdrop",
    "snacks_win_help",

    "TelescopePrompt",
    "TelescopeResults",

    "blink-cmp-documentation",
    "blink-cmp-dot-repeat",
    "blink-cmp-menu",
    "blink-cmp-signature",

    "conform-info",
    "fzf",
    "fzflua_backdrop",
    "minifiles",
    "minifiles-help",
    "yazi",

    "text",
}

return M

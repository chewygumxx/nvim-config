#!/bin/false
-- vim:set expandtab shiftwidth=4 filetype=lua:
-- SPDX-License-Identifier: GPL-3.0-only

--
--
-- ~chewygumxx/nvim-config.git
-- ::: :/lua/spec/snacks_nvim/explorer.lua
--
--

--
-- `opts.explorer` for `lua/spec/snacks.nvim.lua`, moved as it was. Its
-- fields are picker-source options, which snacks.nvim reads from
-- `opts.picker.sources.explorer` rather than from here; `opts.explorer`
-- itself takes only `replace_netrw` and `trash`.
--

---@type table
local M = {
    tree  = true,
    watch = true, -- File changes

    git_status      = true,
    git_untracked   = true,
    git_status_open = true, -- Recursive for open directories

    diagnostics      = true,
    diagnostics_open = false, -- Recursive for open directories

    -- Glob patterns
    exclude = {},
    include = {},             -- Precedence over `exclude`, `ignored` and `hidden`

    finder        = "explorer",
    sort          = { fields = { "sort" } },
    supports_live = true,
    follow_file   = true,
    focus         = "list",
    auto_close    = false,
    jump          = { close = false },

    -- to show the explorer to the right, add the below to
    -- your config under `opts.picker.sources.explorer`
    -- layout = { layout = { position = "right" } },
    layout = { preset = "sidebar", preview = false },

    formatters = {
        file = { filename_only = true },
        severity = { pos = "right" },
    },

    matcher = { sort_empty = false, fuzzy = false },
    config = function(opts)
        return require("snacks.picker.source.explorer").setup(opts)
    end,

    win = {
        list = {
            keys = {
                ["<BS>"]      = "explorer_up",
                ["l"]         = "confirm",
                ["h"]         = "explorer_close", -- close directory
                ["a"]         = "explorer_add",
                ["d"]         = "explorer_del",
                ["r"]         = "explorer_rename",
                ["c"]         = "explorer_copy",
                ["m"]         = "explorer_move",
                ["o"]         = "explorer_open", -- open with system application
                ["P"]         = "toggle_preview",
                ["y"]         = { "explorer_yank", mode = { "n", "x" } },
                ["p"]         = "explorer_paste",
                ["u"]         = "explorer_update",
                ["<c-c>"]     = "tcd",
                ["<leader>/"] = "picker_grep",
                ["<c-t>"]     = "terminal",
                ["."]         = "explorer_focus",
                ["I"]         = "toggle_ignored",
                ["H"]         = "toggle_hidden",
                ["Z"]         = "explorer_close_all",
                ["]g"]        = "explorer_git_next",
                ["[g"]        = "explorer_git_prev",
                ["]d"]        = "explorer_diagnostic_next",
                ["[d"]        = "explorer_diagnostic_prev",
                ["]w"]        = "explorer_warn_next",
                ["[w"]        = "explorer_warn_prev",
                ["]e"]        = "explorer_error_next",
                ["[e"]        = "explorer_error_prev",
            },
        },
    },
}

return M

#!/bin/false
-- vim:set expandtab shiftwidth=4 filetype=lua:
-- SPDX-License-Identifier: GPL-3.0-only

--
--
-- ~chewygumxx/nvim-config.git
-- ::: :/lua/spec/snacks.nvim.lua
--
--

--
-- https://github.com/folke/snacks.nvim
-- `:h snacks-<module>`
--

---@module "lazy"
---@module "snacks"

---@type LazyPluginSpec
local M = {
    "folke/snacks.nvim",
    lazy = false,
    priority = 1000, -- Referenced by other plugins and specs
}

---@type snacks.Config
M.opts = {
    animate      = {
        duration = 20, -- ms per step
        easing = "inOutExpo",
        fps = 120,
    },
    indent       = { enabled = false },
    input        = { enabled = false },
    notifier     = { enabled = false },
    quickfile    = { enabled = false },
    scope        = { enabled = false },
    scroll       = { enabled = false },
    statuscolumn = { enabled = false },
    words        = { enabled = false },
}

M.opts.bigfile = require("spec.snacks_nvim.bigfile")
-- Enabled only for `util.nex`'s tag multi-select, which needs a picker
-- that can return several items; `fzf-lua` stays this config's finder.
-- `ui_select` is off for the same reason: taking over `vim.ui.select`
-- globally is a side effect nothing here asked for.
M.opts.picker = {
    enabled   = true,
    ui_select = false,
}
--
-- Quick-access scratch buffers that survive a restart.
--
-- `filekey` is the whole feature: the file a keymap opens is hashed over
-- the name, the filetype, `v:count1`, the working directory and the git
-- branch, so one binding yields a different buffer per project and per
-- branch, and `3<leader>.` is a third one. Nothing here has to name a file.
--
-- `root` is stated rather than left implicit because it is the one decision
-- worth being explicit about in this repository: a scratch file is machine
-- state and belongs under `stdpath("data")`, unlike `lazy-lock.json`, which
-- is deliberately tracked inside `stdpath("config")`.
--
M.opts.scratch   = {
    root      = vim.fs.joinpath(vim.fn.stdpath("data"), "scratch"),
    autowrite = true,
    filekey   = { cwd = true, branch = true, count = true },
}
M.opts.dashboard = require("spec.snacks_nvim.dashboard")
M.opts.explorer  = {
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

--
-- `lazy = false` above, so these are documentation as much as bindings:
-- `which-key` reads a spec's `keys` for its labels, and a `<leader>.` with
-- no description would show as an unlabelled key.
--
M.keys = {
    {
        "<leader>.",
        function()
            require("snacks").scratch()
        end,
        desc = "Scratch buffer (count selects which)",
    },
    {
        "<leader>S",
        function()
            require("snacks")
                .scratch
                .select()
        end,
        desc = "Select a scratch buffer",
    },
}

return M

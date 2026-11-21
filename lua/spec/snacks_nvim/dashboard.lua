#!/bin/false
-- vim:set expandtab shiftwidth=4 filetype=lua:
-- SPDX-License-Identifier: GPL-3.0-only

--
--
-- ~chewygumxx/nvim-config.git
-- ::: :/lua/spec/snacks_nvim/dashboard.lua
--
--

--
-- `opts.dashboard` for `lua/spec/snacks.nvim.lua`: the start screen's
-- layout, header, keys and item formatters.
--

---@module "snacks"

---@type table
local M = {
    -- Dashboard Position, nil for center
    row = nil,
    col = nil,

    width    = 60,
    pane_gap = 4, -- empty columns between vertical panes

    autokeys = "1234567890abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ",

    sections = {
        { section = "header" },
        { section = "keys", gap = 1, padding = 1 },
        { section = "startup" },
    },

    -- These settings are used by some built-in sections
    preset = {
        -- Defaults to a picker that supports `fzf-lua`, `telescope.nvim` and `mini.pick`
        ---@type fun(cmd:string, opts:table)|nil
        pick = nil,

        -- Used by the `header` section
        header = [[
███╗   ██╗███████╗ ██████╗ ██╗   ██╗██╗███╗   ███╗
████╗  ██║██╔════╝██╔═══██╗██║   ██║██║████╗ ████║
██╔██╗ ██║█████╗  ██║   ██║██║   ██║██║██╔████╔██║
██║╚██╗██║██╔══╝  ██║   ██║╚██╗ ██╔╝██║██║╚██╔╝██║
██║ ╚████║███████╗╚██████╔╝ ╚████╔╝ ██║██║ ╚═╝ ██║
╚═╝  ╚═══╝╚══════╝ ╚═════╝   ╚═══╝  ╚═╝╚═╝     ╚═╝]],

        -- Used by the `keys` section to show keymaps.
        -- Set your custom keymaps here.
        -- When using a function, the `items` argument are the default keymaps.
        ---@type snacks.dashboard.Item[]
        keys = {
            {
                icon   = " ",
                key    = "f",
                desc   = "Find File",
                action = ":lua Snacks.dashboard.pick('files')",
            },
            {
                icon   = " ",
                key    = "n",
                desc   = "New File",
                action = ":ene | startinsert",
            },
            {
                icon   = "󰎚 ",
                key    = "N",
                desc   = "New Note",
                action = ":XXNexNote",
            },
            {
                icon   = " ",
                key    = "g",
                desc   = "Find Text",
                action = ":lua Snacks.dashboard.pick('live_grep')",
            },
            {
                icon   = " ",
                key    = "r",
                desc   = "Recent Files",
                action = ":lua Snacks.dashboard.pick('oldfiles')",
            },
            {
                icon   = " ",
                key    = "c",
                desc   = "Config",
                action = ":lua Snacks.dashboard.pick('files', {cwd = vim.fn.stdpath('config')})",
            },
            {
                icon    = " ",
                key     = "s",
                desc    = "Restore Session",
                section = "session",
            },
            {
                icon    = "󰒲 ",
                key     = "L",
                desc    = "Lazy",
                action  = ":Lazy",
                enabled = package.loaded.lazy ~= nil,
            },
            { icon = " ", key = "q", desc = "Quit", action = ":qa" },
        },
    },

    -- item field formatters
    formats = {
        icon = function(item)
            if item.file and (item.icon == "file" or item.icon == "directory") then
                return require("snacks")
                    .dashboard
                    .icon(item.file, item.icon)
            end
            return { item.icon, width = 2, hl = "icon" }
        end,
        footer = { "%s", align = "center" },
        header = { "%s", align = "center" },
        ---@param item snacks.dashboard.Item
        ---@param ctx  snacks.dashboard.Format.ctx
        ---@return { [1]: string, hl: string } []
        file = function(item, ctx)
            -- `snacks.dashboard.Item` has a `[string]: any` catch-all
            -- alongside its own `file?: string` field, so `item.file`
            -- itself resolves loosely; narrow it here rather than at
            -- every `fnamemodify()` call below.
            ---@type string
            local fname = vim.fn.fnamemodify(item.file, ":~")
            fname       = ctx.width and #fname > ctx.width
                and vim.fn.pathshorten(fname) or fname
            if #fname > ctx.width then
                -- `fname`'s reassignment above doesn't keep the cast on
                -- its first declaration; cast these results instead.
                ---@type string
                local dir = vim.fn.fnamemodify(fname, ":h")
                ---@type string
                local file = vim.fn.fnamemodify(fname, ":t")
                if dir and file then
                    file  = file:sub(-(ctx.width - #dir - 2))
                    fname = dir .. "/…" .. file
                end
            end
            local dir, file = fname:match("^(.*)/(.+)$")
            return dir and { { dir .. "/", hl = "dir" }, { file, hl = "file" } }
                or {
                    {
                        fname,
                        hl = "file",
                    },
                }
        end,
    },
}

return M

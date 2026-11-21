#!/bin/false
-- vim:set expandtab shiftwidth=4 filetype=lua:
-- SPDX-License-Identifier: GPL-3.0-only

--
--
-- ~chewygumxx/nvim-config.git
-- ::: :/lua/spec/snacks_nvim/bigfile.lua
--
--

--
-- `opts.bigfile` for `lua/spec/snacks.nvim.lua`: when a buffer counts as
-- big, and what it gives up when it does.
--

---@type table
local M = {
    notify      = true,
    size        = 1024 * 1024, -- 1MB
    line_length = 1000, -- average line length (minified files)

    -- Enable or disable features when big file detected
    ---@param ctx {buf: number, ft:string}
    setup = function(ctx)
        if vim.fn.exists(":NoMatchParen") ~= 0 then
            vim.cmd([[NoMatchParen]])
        end

        require("snacks").util.wo(0, {
            foldmethod = "manual",
            statuscolumn = "",
            conceallevel = 0,
        })

        vim.b.treesitter             = false
        vim.b.completion             = false
        vim.b.minianimate_disable    = true
        vim.b.minihipatterns_disable = true

        vim.schedule(function()
            if vim.api.nvim_buf_is_valid(ctx.buf) then
                vim.bo[ctx.buf].syntax = ctx.ft
            end
        end)
    end,
}

return M

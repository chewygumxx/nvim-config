#!/bin/false
-- vim:set expandtab shiftwidth=4 filetype=lua:
-- SPDX-License-Identifier: GPL-3.0-only

--
--
-- ~chewygumxx/nvim-config.git
-- ::: :/lua/spec/nvim-treesitter/attach.lua
--
--

--
-- Starts tree-sitter in each buffer for `lua/spec/nvim-treesitter.lua`:
-- the parser state, the decoration provider that starts queued parsers
-- once loaded, and the `TreesitterSetup` augroup's `FileType`
-- autocommand. A setup fragment; the spec's `config` calls it with the
-- `nvim-treesitter` module and the filetypes to leave alone.
--

---@param ts               nvim-treesitter
---@param ignore_filetypes string[]        Filetypes never given a parser
---@return nil
local M = function(ts, ignore_filetypes)
    -- State tracking for async parser loading
    ---@type table<string, boolean>
    local parsers_loaded = {}
    ---@type { buf: integer, lang: string } []
    local parsers_pending = {}
    ---@type table<string, boolean>
    local parsers_failed = {}

    -- Helper to start highlighting and indentation
    local start = function(buf, lang)
        local ok = pcall(vim.treesitter.start, buf, lang)
        if ok then
            if vim.treesitter.query.get(lang, "indents") then
                vim.bo.indentexpr = "v:lua.require('nvim-treesitter').indentexpr()"
            end
            if vim.treesitter.query.get(lang, "folds") then
                vim.wo.foldexpr = "v:lua.vim.treesitter.foldexpr()"
                -- vim.wo.foldmethod = "expr"
            end
        end
        return ok
    end

    -- Decoration provider for async parser loading
    vim.api.nvim_set_decoration_provider(vim.api.nvim_create_namespace(
        "treesitter.async"
    ), {
        on_start = vim.schedule_wrap(function()
            if #parsers_pending == 0 then
                return false
            end

            for _, data in ipairs(parsers_pending) do
                if vim.api.nvim_buf_is_valid(data.buf) then
                    if start(data.buf, data.lang) then
                        parsers_loaded[data.lang] = true
                    else
                        parsers_failed[data.lang] = true
                    end
                end
            end
            parsers_pending = {}
        end),
    })

    -- Auto-install parsers and enable highlighting on FileType
    vim.api.nvim_create_autocmd("FileType", {
        group    = vim.api.nvim_create_augroup(
            "TreesitterSetup",
            { clear = true }
        ),
        desc     = "Enable treesitter functionality",
        callback = function(opts)
            -- Filesize Limit
            local megabyte = 1024 * 1024
            if vim.fn.getfsize(opts.file) > (vim.g.large_filesize or megabyte) then
                vim.notify(
                    "Filesize exceeded treesitter limit: (see \"Filesize Limit\" of lua/spec/nvim-treesitter/attach.lua)",
                    vim.log.levels.INFO
                )
                return
            end

            -- Filetype Ignore
            if vim.tbl_contains(ignore_filetypes, opts.match) then
                return
            end

            local lang = vim.treesitter.language.get_lang(opts.match)
                or opts.match
            local buf  = opts.buf

            if parsers_failed[lang] then
                vim.notify(
                    "Treesitter parser failed for lang: " .. lang,
                    vim.log.levels.WARN
                )
                return
            end

            if parsers_loaded[lang] then
                -- Parser already loaded, start immediately (fast path)
                start(buf, lang)
            else
                -- Queue for async loading
                table.insert(parsers_pending, { buf = buf, lang = lang })
            end

            -- Auto-install missing parsers (async, no-op if already installed)
            ts.install({ lang })
        end,
    })
end

return M

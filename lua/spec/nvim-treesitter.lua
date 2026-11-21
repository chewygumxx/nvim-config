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

-- Chrome/UI buffers from installed plugins that were never meant to have a
-- parser: cross-referenced against `require("nvim-treesitter.parsers")`'s
-- actual registry (not guessed), so this only lists names confirmed absent
-- from it.
local ignore_filetypes = {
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
    -- Install core parsers after lazy.nvim finishes loading all plugins
    vim.api.nvim_create_autocmd("User", {
        pattern  = "LazyDone",
        once     = true,
        callback = function()
            ts.install(ensure_installed, { max_jobs = 8 })
        end,
    })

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
                    "Filesize exceeded treesitter limit: (see \"Filesize Limit\" of spec/nvim-treesitter.lua)",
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

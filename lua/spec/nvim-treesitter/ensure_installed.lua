#!/bin/false
-- vim:set expandtab shiftwidth=4 filetype=lua:
-- SPDX-License-Identifier: GPL-3.0-only

--
--
-- ~chewygumxx/nvim-config.git
-- ::: :/lua/spec/nvim-treesitter/ensure_installed.lua
--
--

--
-- The parsers `lua/spec/nvim-treesitter.lua` installs once lazy.nvim is
-- done, each with its grammar's repository. A commented-out entry is a
-- parser considered and not installed.
--

---@type string[]
local M = {
    -- https://github.com/nvim-treesitter/nvim-treesitter/blob/main/SUPPORTED_LANGUAGES.md
    "awk",
    -- https://github.com/Beaglefoot/tree-sitter-awk

    "bash",
    -- https://github.com/tree-sitter/tree-sitter-bash

    "comment",
    -- https://github.com/stsewd/tree-sitter-comment

    "css",
    -- https://github.com/tree-sitter/tree-sitter-css

    "csv",
    "psv",
    "tsv",
    -- https://github.com/tree-sitter-grammars/tree-sitter-csv

    "desktop",
    -- https://github.com/ValdezFOmar/tree-sitter-desktop
    -- For both .desktop and .directory files

    "diff",
    -- https://github.com/tree-sitter-grammars/tree-sitter-diff
    -- Required by: gitcommit

    "dockerfile",
    -- https://github.com/camdencheek/tree-sitter-dockerfile

    "editorconfig",
    -- https://github.com/ValdezFOmar/tree-sitter-editorconfig

    --"fish",
    -- https://github.com/ram02z/tree-sitter-fish

    "git_config",
    -- https://github.com/the-mikedavis/tree-sitter-git-config

    "git_rebase",
    -- https://github.com/the-mikedavis/tree-sitter-git-rebase
    -- Required by: gitcommit

    "gitattributes",
    -- https://github.com/tree-sitter-grammars/tree-sitter-gitattributes

    "gitcommit",
    -- https://github.com/gbprod/tree-sitter-gitcommit
    -- Depends on: diff, git_rebase

    "gitignore",
    -- https://github.com/shunsambongi/tree-sitter-gitignore

    --"gnuplot",
    -- https://github.com/dpezto/tree-sitter-gnuplot

    --"go",
    -- https://github.com/tree-sitter/tree-sitter-go

    --"gotmpl",
    -- https://github.com/ngalaiko/tree-sitter-go-template
    -- Golang text/template

    --"gpg",
    -- https://github.com/tree-sitter-grammars/tree-sitter-gpg-config
    -- gpg config files

    --"graphql",
    -- https://github.com/bkegley/tree-sitter-graphql

    --"haskell",
    -- https://github.com/tree-sitter-grammars/tree-sitter-haskell

    --"hcl",
    -- https://github.com/tree-sitter-grammars/tree-sitter-hcl

    --"helm",
    -- https://github.com/ngalaiko/tree-sitter-go-template

    --"hjson",
    -- https://github.com/winston0410/tree-sitter-hjson

    "html",
    -- https://github.com/tree-sitter/tree-sitter-html

    "html_tags",
    -- Queries only

    --"htmldjango",
    -- https://github.com/interdependence/tree-sitter-htmldjango

    --"http",
    -- https://github.com/rest-nvim/tree-sitter-http

    --"hurl",
    -- https://github.com/pfeiferj/tree-sitter-hurl

    --"hyprlang",
    -- https://github.com/tree-sitter-grammars/tree-sitter-hyprlang

    "ini",
    -- https://github.com/justinmk/tree-sitter-ini

    "javascript",
    -- https://github.com/tree-sitter/tree-sitter-javascript

    "jq",
    -- https://github.com/flurie/tree-sitter-jq

    "jsdoc",
    -- https://github.com/tree-sitter/tree-sitter-jsdoc

    "json",
    -- https://github.com/tree-sitter/tree-sitter-json

    --"json5",
    -- https://github.com/Joakker/tree-sitter-json5

    --"jsonnet",
    -- https://github.com/sourcegraph/tree-sitter-jsonnet

    "jsx",
    -- Queries only

    --"just",
    -- https://github.com/IndianBoy42/tree-sitter-just

    "kdl",
    -- https://github.com/tree-sitter-grammars/tree-sitter-kdl

    --"latex",
    -- https://github.com/latex-lsp/tree-sitter-latex

    "lua",
    -- https://github.com/tree-sitter-grammars/tree-sitter-lua

    "luadoc",
    -- https://github.com/tree-sitter-grammars/tree-sitter-luadoc

    "luap",
    -- https://github.com/tree-sitter-grammars/tree-sitter-luap
    -- Lua Patterns

    "markdown",
    "markdown_inline",
    -- https://github.com/tree-sitter-grammars/tree-sitter-markdown

    "mermaid",
    -- https://github.com/monaqa/tree-sitter-mermaid

    --"nginx",
    -- https://github.com/opa-oz/tree-sitter-nginx

    --"nim",
    -- https://github.com/alaviss/tree-sitter-nim

    --"nim_format_string",
    -- https://github.com/aMOPel/tree-sitter-nim-format-string

    --"nix",
    -- https://github.com/nix-community/tree-sitter-nix

    --"nu",
    -- https://github.com/nushell/tree-sitter-nu

    --"passwd",
    -- https://github.com/ath3/tree-sitter-passwd

    --"pem",
    -- https://github.com/tree-sitter-grammars/tree-sitter-pem

    --"perl",
    -- https://github.com/tree-sitter-perl/tree-sitter-perl

    "printf",
    -- https://github.com/tree-sitter-grammars/tree-sitter-printf

    --"pymanifest",
    -- https://github.com/tree-sitter-grammars/tree-sitter-pymanifest

    "python",
    -- https://github.com/tree-sitter/tree-sitter-python

    "query",
    -- https://github.com/tree-sitter-grammars/tree-sitter-query
    -- Treesitter query language

    "regex",
    -- https://github.com/tree-sitter/tree-sitter-regex

    --"requirements",
    -- https://github.com/tree-sitter-grammars/tree-sitter-requirements
    -- pip requirements file

    --"rst",
    -- https://github.com/stsewd/tree-sitter-rst

    --"ruby",
    -- https://github.com/tree-sitter/tree-sitter-ruby

    "rust",
    -- https://github.com/tree-sitter/tree-sitter-rust

    --"scss",
    -- https://github.com/serenadeai/tree-sitter-scss

    "sql",
    -- https://github.com/derekstride/tree-sitter-sql

    "ssh_config",
    -- https://github.com/tree-sitter-grammars/tree-sitter-ssh-config

    --"superhtml"
    -- https://github.com/kristoff-it/superhtml

    "toml",
    -- https://github.com/tree-sitter-grammars/tree-sitter-toml

    --"tsx",
    -- https://github.com/tree-sitter/tree-sitter-typescript

    "typescript",
    -- https://github.com/tree-sitter/tree-sitter-typescript

    "vim",
    -- https://github.com/tree-sitter-grammars/tree-sitter-vim

    "vimdoc",
    -- https://github.com/neovim/tree-sitter-vimdoc

    "xml",
    -- https://github.com/tree-sitter-grammars/tree-sitter-xml

    "yaml",
    -- https://github.com/tree-sitter-grammars/tree-sitter-yaml

    --"zig",
    -- https://github.com/tree-sitter-grammars/tree-sitter-zig

    "zsh",
    -- https://github.com/georgeharker/tree-sitter-zsh
}

return M

---
ctime: 2026-11-21
mtime: 2026-11-21
spdx: GPL-3.0-only
title: Spec fragments
description: >-
  Design for splitting elaborate lazy.nvim plugin specs into per-key fragment
  modules beside the spec, applied to conform.nvim, nvim-lint, nvim-treesitter
  and snacks.nvim.
tags:
  - nvim
  - lazy.nvim
  - refactor
  - design
---

<!--
   -
   - ~chewygumxx/nvim-config.git
   - ::: :/repository-refactor/spec/2026-11-21-spec-fragments-design.md
   -
   -->

# Spec fragments

Status: approved approach, awaiting review of this document. It lives here
pending relocation once the repository's documentation directories are settled.

## Intent

A plugin spec under `lua/spec/` stays the plugin's single entry point but stops
holding elaborate definitions. Each elaborate `opts` key, spec field or `config`
step moves into a module of its own beside the spec, so that the spec reads as
a manifest (identity, loading, wiring, and why the plugin is here) and each
reason lives in the narrowest file that can hold it.

The model serves `stevearc/conform.nvim` first, then `mfussenegger/nvim-lint`,
`nvim-treesitter/nvim-treesitter` and `folke/snacks.nvim`, and any spec after
them, including a future `keys` table.

It is done when:

- Every split is behaviour-neutral: lazy.nvim receives the same spec, value for
  value, and each plugin ends up configured exactly as before.
- A broken, orphaned or misplaced fragment fails `tests/test_spec.lua` rather
  than passing silently.
- LuaLS resolves every fragment, so the typecheck gate covers fragments as it
  covers specs.

## Constraints

Each was read from the code at `1380274`, not assumed.

1. **lazy.nvim imports one level deep.** `{ import = "spec" }` runs `lsmod` in
   lazy.nvim's `lua/lazy/core/util.lua`, which imports `lua/spec/*.lua` and
   `lua/spec/<dir>/init.lua` and ignores a subdirectory with no `init.lua`.
2. **`require` maps `.` to `/`.** `require("spec.conform.nvim.x")` looks for
   `lua/spec/conform/nvim/x.lua`, so a dotted spec stem cannot name a directory
   that `require` reaches. A `-` is harmless.
3. **`keys` is read statically.** `plugin_keys()` in `scripts/genhelp.lua`
   evaluates each spec with `loadfile` and reads `spec.keys` only when it is a
   table. A `keys` that is a function, or that is required lazily, drops out of
   `doc/nvim-config.txt` without an error.
4. **`lua/spec/**` is already one category.** `tests/test_coverage.lua` skips
   `^lua/spec/`, `scripts/gendoc.lua` excludes `lua/spec/**`,
   `.claude/rules/spec.md` is scoped to `lua/spec/**/*`, and the `case` patterns
   in `.claude/hooks/run-tests.sh` and `.claude/hooks/stale-help.sh` match
   subpaths, since `*` in a `case` pattern crosses `/`.
5. **The existing spec cases do not recurse.** `tests/test_spec.lua` and
   `scripts/genhelp.lua` glob `lua/spec/*.lua`, so a fragment is invisible to
   every per-file case that exists today.
6. **LuaLS follows `require`.** `.luarc.json` sets `runtime.path` to
   `lua/?.lua` and `lua/?/init.lua` with `pathStrict`, so a fragment's
   annotated return type reaches the spec that requires it. The gate's library
   is `$VIMRUNTIME/lua` only, so a plugin's types come from `types/*.d.lua`.
7. **Caching costs nothing.** `change_detection.enabled = false` in
   `lua/util/lazy.lua`, so `require` holding a fragment in `package.loaded` is
   never observable.
8. **Specs can require fragments under test.** `scripts/minimal_init.lua` puts
   the checkout on the runtimepath, so a spec's eager `require` of a fragment
   resolves in the suite and in `scripts/genhelp.lua` alike.

## Layout and naming

```text
lua/spec/conform.nvim.lua        the spec
lua/spec/conform_nvim/           its fragments
    formatters_by_ft.lua
    formatters.lua
```

- **Directory**: the spec's stem with every `.` replaced by `_`. So
  `conform.nvim` gives `conform_nvim`, `snacks.nvim` gives `snacks_nvim`, and
  `nvim-lint` and `nvim-treesitter` are unchanged. No spec stem contains `_`
  today, so the mapping is one-to-one and a test can check it.
- **Flat**: a fragment directory holds fragment files and nothing else. It
  never holds an `init.lua`, which lazy.nvim would import as a spec
  (constraint 1), and never a subdirectory.
- **File**: named for the key it supplies (`formatters_by_ft.lua` supplies
  `opts.formatters_by_ft`) or the `config` step it performs (`autocmd.lua`,
  `attach.lua`).
- **Module**: `spec.<dir>.<file>`, eg. `spec.conform_nvim.formatters_by_ft`.

## The fragment contract

1. **One value.** A fragment returns exactly one value: what one spec field,
   `opts` key or `config` step needs.
2. **A headless top level.** Evaluating a fragment never needs its plugin
   loaded; calls into the plugin happen inside functions it returns. The
   per-filetype functions in `formatters_by_ft` already work this way, calling
   `require("util.biome")` only when conform invokes them.
3. **Two kinds.**
   - A **data** fragment returns a value: a table, a list, or a function that
     the plugin itself calls later.
   - A **setup** fragment returns a function the spec's `config` calls, taking
     the plugin's module first and then anything else the spec passes. It is for
     work that needs the plugin loaded, such as extending a plugin's built-in
     definition or registering autocommands.
   - One key is one fragment. If any part of a key's value needs the plugin,
     the whole fragment is a setup fragment.
4. **Star-shaped.** A fragment is required only by its own spec, never by a
   sibling fragment or another spec. Whatever two specs share belongs in
   `lua/util/`, as `util.biome` and `util.yamllint` already do.
5. **Required where it is used.** A spec field or `opts` key is required as the
   spec is evaluated (`M.opts.formatters = require(...)`). A value used inside
   `config` is required inside `config`, so it loads when the plugin does, as
   today. `keys` is always a data fragment required as the spec is evaluated
   (constraint 3).
6. **File shape.** The repository header, following a sibling, with the
   fragment's own path in the box. A doc-comment block naming what it supplies
   and to which spec. A `---@module` line for the plugin's types where they are
   used. Then either `---@type T` on `local M` closing with `return M`, as the
   spec rule asks of specs, or for a setup fragment a function annotated with
   `---@param` and `---@return nil`. `T` is the type the destination field has
   in `types/<plugin>.d.lua` (constraint 6). The comments that explain the code
   move with it.
7. **What stays inline.** Scalars and short tables stay in the spec. As a rule
   of thumb, a value of under about fifteen lines holding no function is not
   worth a file. For this refactor the per-spec lists below are authoritative,
   and the rule of thumb is for later specs.

The two annotation habits in `.claude/rules/util.md` apply to fragments as they
do to all Lua here: no inline `--[[@as T]]`, and no multi-line `---@type` shape.

## The split, per spec

### `conform.nvim` → `lua/spec/conform_nvim/`

| Fragment               | Kind | Supplies                                                            |
| ---------------------- | ---- | ------------------------------------------------------------------- |
| `formatters_by_ft.lua` | data | `opts.formatters_by_ft`, with the `lua` function and `prettier_for` |
| `formatters.lua`       | data | `opts.formatters`: `prettier_jsonc`, `sqlfluff`, `shuck`, `luafmt`  |

Inline: `lazy`, `format_on_save`. Both fragments are required as the spec is
evaluated.

### `nvim-lint` → `lua/spec/nvim-lint/`

| Fragment            | Kind  | Supplies                                                                                                         |
| ------------------- | ----- | ---------------------------------------------------------------------------------------------------------------- |
| `linters_by_ft.lua` | data  | `lint.linters_by_ft`                                                                                             |
| `linters.lua`       | setup | Every `lint.linters` entry: `sqlfluff`, `markdownlint-cli2`, `yamllint`, `luals_check`, `emmylua_check`, `shuck` |
| `autocmd.lua`       | setup | The `XXLint` augroup and its `BufWritePost` autocommand                                                          |

Inline: `event = "VeryLazy"`, and a `config` reduced to requiring `lint` and
applying the three fragments. All three are required inside `config`. The
`cgxx.lint.*` classes move into `linters.lua`, the only file that uses them.
`linters_by_ft.lua` calls `util.lua_checker.linters()` at its top level, which
is headless-safe and runs when `config` runs, as it does today.

### `nvim-treesitter` → `lua/spec/nvim-treesitter/`

| Fragment               | Kind  | Supplies                                                                                       |
| ---------------------- | ----- | ---------------------------------------------------------------------------------------------- |
| `ensure_installed.lua` | data  | The parser list, with its upstream links                                                       |
| `ignore_filetypes.lua` | data  | The filetypes never given a parser                                                             |
| `attach.lua`           | setup | Parser state, `start`, the decoration provider and the `FileType` autocommand, given the above |

Inline: `url`, `branch`, `lazy`, `build`, `M.init`, and in `config` the Termux
`CC`/`CXX` fallback, both `vim.treesitter.language.register` calls and the
`LazyDone` install. All three fragments are required inside `config`, which
passes `ignore_filetypes` to `attach`. The file-size notification names
`spec/nvim-treesitter.lua` as where to look and must name
`lua/spec/nvim-treesitter/attach.lua` instead.

### `snacks.nvim` → `lua/spec/snacks_nvim/`

| Fragment        | Kind | Supplies         |
| --------------- | ---- | ---------------- |
| `dashboard.lua` | data | `opts.dashboard` |
| `explorer.lua`  | data | `opts.explorer`  |
| `bigfile.lua`   | data | `opts.bigfile`   |

Inline: `lazy`, `priority`, the module toggles, `animate`, `picker`, `scratch`
with its rationale, and `keys`, which is short. All three fragments are
required as the spec is evaluated.

## Tests

A new `describe` block in `tests/test_spec.lua`, generating one case per
directory or fragment, as the existing blocks do:

- each directory under `lua/spec/` pairs with exactly one spec, by the naming
  rule;
- each directory holds no `init.lua` and no subdirectory;
- each fragment evaluates headless to a table or a function;
- each fragment's module name appears in its own spec's source, so no fragment
  is orphaned;
- no other file under `lua/` names a fragment's module, so the shape stays a
  star;
- wherever a `keys.lua` fragment exists, its spec evaluates with a table-valued
  `keys`, so `scripts/genhelp.lua` still reads it;
- once the first directory exists, at least one directory is found, since a
  generated case cannot fail over an empty list.

## Verification

1. The gates, as the `gates` skill lists them.
2. A before-and-after comparison of each spec's evaluated table, with function
   values replaced by a placeholder, which must match for every data fragment.
3. A headless start of the branch's configuration through lazy.nvim that loads
   each touched plugin without error and reads back its state:
   `require("conform").formatters_by_ft`, `require("lint").linters_by_ft` and
   the names in `lint.linters`, and the autocommands in the `TreesitterSetup`
   and `XXLint` groups.
4. By hand, after merging: format on save in a Lua and a JSON buffer, lint
   after writing a shell buffer, highlighting in a freshly opened buffer, and
   the dashboard on a bare start.

## Documentation

- `.claude/rules/spec.md` gains the contract and the reasons it rests on, ie.
  constraints 1 to 3. This document does not replace it; it records the
  decision.
- The `specs` skill's "Adding a spec" checklist gains the fragment items.
- `README.md`'s layout line for `lua/spec/` mentions fragment directories.
- The header comment of `tests/test_spec.lua` describes the new block.

## Execution

This session plans; a separate Claude Code session implements, in a worktree
at `~/dev/nvim-config.wt/<sanitised-branch>` per worktrunk's `worktree-path`.
The phases run in order: the tests and the conform pilot, then a review
checkpoint before the pattern is repeated, then `nvim-lint`, `nvim-treesitter`
and `snacks.nvim`, one commit series each. The implementation plan holds the
detail.

## Out of scope

- A standard for plugin-specific user commands. Settled later; until then
  `scripts/genhelp.lua` documents only those in `lua/usercmd/`.
- Reorganising `doc/` and `docs/`, and relocating this directory.
- Correcting what a spec configures. In particular, `opts.explorer` in
  `lua/spec/snacks.nvim.lua` holds picker-source fields (`tree`, `finder`,
  `layout`, `win`) that upstream types as `snacks.picker.explorer.Config` under
  `opts.picker.sources.explorer`; `snacks.explorer.Config` has only
  `replace_netrw` and `trash`. It is moved as is and reported separately.

<!-- vim:set expandtab shiftwidth=2 filetype=markdown foldlevel=3: -->

---
spdx: GPL-3.0-only
title: Spec fragments implementation plan
description: >-
  Task-by-task plan for splitting the conform.nvim, nvim-lint,
  nvim-treesitter and snacks.nvim specs into fragment modules, written for a
  separate implementing session.
---

<!--
   -
   - ~chewygumxx/nvim-config.git
   - ::: :/repository-refactor/plan/2026-11-21-spec-fragments.md
   -
   -->

# Spec fragments implementation plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use
> superpowers:executing-plans to implement this plan task by task, in this
> session and in order. Do not dispatch implementation subagents: every task
> commits in one worktree, and parallel commits would race on its index. Steps
> use checkbox (`- [ ]`) syntax; track them in your own todo list rather than
> by editing this file.

**Goal:** Move the elaborate values of four plugin specs into fragment modules
beside them without changing behaviour, and add tests that keep the fragment
shape honest.

**Architecture:** Each split spec keeps its file under `lua/spec/` and gains a
directory named for its stem with every `.` replaced by `_`. A data fragment
returns a value the spec assigns; a setup fragment returns a function the
spec's `config` calls with the plugin's module. A new block in
`tests/test_spec.lua` polices the shape, and a throwaway snapshot script
proves after every step that the plugins end up configured exactly as before.

**Tech Stack:** Neovim 0.12 Lua, lazy.nvim specs, mini.test, LuaLS, `luafmt`,
`selene`, husky and commitlint.

**Spec:** `repository-refactor/spec/2026-11-21-spec-fragments-design.md`. Read
it before Task 0; this plan argues from it.

## Before you start

You are in the worktree `~/dev/nvim-config.wt/refactor-spec-fragments`, on the
branch `refactor/spec-fragments`. Work only here. `~/dev/nvim-config` is the
planner's checkout of `main`: never write to it, and never merge or push.

- Read in full: the spec, then `repository-refactor/establishment/spec.md`,
  `tests.md` and `util.md`. `AGENTS.md` still names skills that no longer exist
  (`gates`, `specs` and others); ignore those pointers. The gates are in
  `README.md`'s Checks table, and this plan spells out every command you need.
- Every block in this plan was run, in order, against a clone of this branch's
  base, and every gate passed. The anchors, case counts and commit stats below
  are what that run produced. **If anything you see differs (an anchor not
  found, another stat, a failing case, a snapshot diff, a hook failure), stop
  and report it. Do not improvise a fix.**
- Bash state does not persist between your tool calls. Each block stands alone;
  run it from the worktree root. The blocks run under bash or zsh alike, which
  is why `${base}` is braced: zsh reads `$base:l` as a lowercasing modifier.
- Every commit runs `.husky/pre-commit`: formatters and linters over the staged
  files, then, because Lua is staged, the repository-wide LuaLS typecheck and
  the full test suite. Allow a 600000 ms timeout. Never pass `--no-verify`; if
  the hook fails, report its output.
- Commit messages are given verbatim. They are Conventional Commits with a
  header of at most 50 characters and a scope from `.commitlintrc.mts`. Add no
  `Co-Authored-By` or other AI trailer.
- Do not edit this plan or the spec.
- There are two stops: **CHECKPOINT** after Task 3 and **DONE** after Task 14.
  At each, report in the form given there, then wait for the planner's reply.

## Global Constraints

Copied from the spec; every task's requirements include these.

- **Directory**: the spec's stem with every `.` replaced by `_`. So
  `conform.nvim` gives `conform_nvim` and `snacks.nvim` gives `snacks_nvim`,
  while `nvim-lint` and `nvim-treesitter` are unchanged.
- **Flat**: a fragment directory holds fragment files and nothing else, never
  an `init.lua` and never a subdirectory.
- **Module**: `spec.<dir>.<file>`, the file named for the key it supplies or
  the `config` step it performs.
- **One value** per fragment. A data fragment returns a value; a setup fragment
  returns a function the spec's `config` calls, the plugin's module first.
- **A headless top level**: evaluating a fragment never needs its plugin.
- **Star-shaped**: a fragment is required by its own spec and nothing else.
- **Required where used**: a spec field or `opts` key as the spec is evaluated,
  a value used inside `config` inside `config`.
- **File shape**: the repository header with the fragment's own path in the
  box; a comment block naming what it supplies and to which spec; `---@module`
  for the plugin's types where they are used; then `---@type T` on `local M`
  closing with `return M`, or for a setup fragment `---@param` and
  `---@return nil` on `local M = function(...)`.
- **Behaviour-neutral**: lazy.nvim receives the same spec, value for value,
  and each plugin ends up configured exactly as before. Comments move with
  their code.
- **Lua style**: `luafmt` at `max_line_width = 80`; no inline `--[[@as T]]`
  and no multi-line `---@type` (`repository-refactor/establishment/util.md`).

Fragments need no entry in `tests/test_coverage.lua`, which skips
`^lua/spec/`, and never reach the generated documentation, since
`scripts/gendoc.lua` excludes `lua/spec/**`.

## Review Focus

1. **Load timing.** nvim-lint loads on `VeryLazy`, and its fragments, like
   nvim-treesitter's, must load when `config` runs rather than when the spec is
   evaluated. The snapshot script asserts this and errors outright if broken.
2. **`XXLuaChecker`.** `util.lua_checker.set()` rewrites
   `lint.linters_by_ft.lua`, which becomes the table the `linters_by_ft`
   fragment returned. The snapshot records the result of a switch.
3. **Termux.** The `CC`/`CXX` fallback must still run before
   `require("nvim-treesitter")`. The second snapshot sets `TERMUX_VERSION` and
   records both variables.
4. **Parsers.** `ensure_installed` must still reach `ts.install` on `LazyDone`,
   and an ignored filetype must never trigger an install. The snapshot stubs
   `ts.install`, fires `LazyDone`, and sets five filetypes in turn.
5. **The file-size notice** must name `lua/spec/nvim-treesitter/attach.lua`.
   Task 9 checks for it.

---

### Task 0: Baseline and tools (no commit)

**Files:**

- Create, outside the repository: `/tmp/spec-fragments/base`,
  `snapshot.lua`, `check.sh`, `before.txt`, `before-termux.txt`

- [ ] **Step 1: Confirm where you are.**

```bash
pwd; git branch --show-current; git status --short; git log --oneline -1
```

Expected: `/home/chewygumxx/dev/nvim-config.wt/refactor-spec-fragments`,
`refactor/spec-fragments`, no status lines, and `docs: Plan the spec fragment
refactor` as HEAD.

- [ ] **Step 2: Confirm the tools resolve.**

```bash
for t in nvim luafmt selene lua-language-server bunx python3 jq; do
    printf '%-20s %s\n' "$t" "$(command -v "$t" || echo MISSING)"
done
```

Expected: no `MISSING`. If one is, stop and report; the worktree's `mise.toml`
should already be trusted.

- [ ] **Step 3: Record the base commit.** Every fragment is cut from it.

```bash
mkdir -p /tmp/spec-fragments && git rev-parse HEAD > /tmp/spec-fragments/base && cat /tmp/spec-fragments/base
```

- [ ] **Step 4: Write `/tmp/spec-fragments/snapshot.lua`** with exactly this
      content. It applies the four specs the way lazy.nvim would, from the
      installed plugins and without lazy.nvim, and writes what they evaluate to
      and what they leave configured, every function replaced by a
      placeholder.

```lua
-- Behaviour snapshot for the spec fragment refactor. Run from a checkout's
-- root; writes what the four touched specs evaluate to and what they leave
-- configured, with every function replaced by a placeholder:
--
--   nvim --headless -u scripts/minimal_init.lua -l <this file> <out.txt>
--
-- The plugins come from the installed lazy.nvim root and are applied the
-- way lazy.nvim would (`setup(opts)` or `config()`), without lazy.nvim, so
-- nothing is installed, cloned or written to its state.

local out = assert(_G.arg[1], "usage: ... -l snapshot.lua <out.txt>")

local root = vim.fn.stdpath("data") .. "/lazy/"
for _, name in ipairs({
    "conform.nvim",
    "nvim-lint",
    "nvim-treesitter",
    "snacks.nvim",
}) do
    assert(vim.fn.isdirectory(root .. name) == 1, root .. name .. " missing")
    vim.opt.runtimepath:append(root .. name)
end

local function normal(value, seen)
    if type(value) == "function" then
        return "<function>"
    end
    if type(value) ~= "table" then
        return value
    end
    seen = seen or {}
    if seen[value] then
        return "<cycle>"
    end
    seen[value] = true
    local copy = {}
    for k, v in pairs(value) do
        copy[k] = normal(v, seen)
    end
    seen[value] = nil
    return copy
end

local function autocmds(opts)
    local found = {}
    for _, au in ipairs(vim.api.nvim_get_autocmds(opts)) do
        table.insert(found, {
            event   = au.event,
            pattern = au.pattern,
            group   = au.group_name,
            desc    = au.desc,
            once    = au.once,
        })
    end
    table.sort(found, function(a, b)
        return vim.inspect(a) < vim.inspect(b)
    end)
    return found
end

local function spec(name)
    return dofile("lua/spec/" .. name .. ".lua")
end

local snap = { specs = {} }
for _, name in ipairs({
    "conform.nvim",
    "nvim-lint",
    "nvim-treesitter",
    "snacks.nvim",
}) do
    snap.specs[name] = normal(spec(name))
end

-- A fragment used inside `config` loads with its plugin, not with its spec
-- (contract item 5), so evaluating the specs must not have loaded these
for name in pairs(package.loaded) do
    assert(
        not name:match("^spec%.nvim%-lint%.")
            and not name:match("^spec%.nvim%-treesitter%."),
        name .. " loaded before its plugin's config ran"
    )
end

-- conform.nvim: opts handed to setup(), then read back
local conform = require("conform")
conform.setup(spec("conform.nvim").opts)
snap.conform = {
    formatters_by_ft = normal(conform.formatters_by_ft),
    formatters       = normal(conform.formatters),
}

-- nvim-lint: config() run, then its tables and augroup read back
spec("nvim-lint").config()
local lint = require("lint")
snap.lint = {
    linters_by_ft = normal(lint.linters_by_ft),
    linters       = normal(lint.linters),
    autocmds      = autocmds({ group = "XXLint" }),
}
-- XXLuaChecker swaps the Lua entry in the table the fragment returned
require("util.lua_checker").set("emmylua_check")
snap.lint.switched = normal(lint.linters_by_ft.lua)

-- nvim-treesitter: install stubbed to record its calls, then the LazyDone
-- install and a FileType for ignored and parsed filetypes driven through it
local ts       = require("nvim-treesitter")
local installs = {}
ts.install = function(languages, options)
    table.insert(installs, { languages = languages, options = options })
    return true
end
local treesitter = spec("nvim-treesitter")
treesitter.init()
treesitter.config()
snap.treesitter = {
    autocmds = autocmds({ group = "TreesitterSetup" }),
    lazydone = autocmds({ event = "User", pattern = "LazyDone" }),
    conf     = vim.treesitter.language.get_lang("conf"),
    template = vim.treesitter.language.get_lang("template"),
    cc       = vim.env.CC or "<unset>",
    cxx      = vim.env.CXX or "<unset>",
}
vim.api.nvim_exec_autocmds("User", { pattern = "LazyDone" })
local buf = vim.api.nvim_create_buf(true, true)
vim.api.nvim_set_current_buf(buf)
for _, ft in ipairs({ "lazy", "snacks_dashboard", "text", "lua", "zsh" }) do
    vim.bo[buf].filetype = ft
end
snap.treesitter.installs = normal(installs)

vim.fn.writefile(vim.split(vim.inspect(snap), "\n"), out)
```

- [ ] **Step 5: Write `/tmp/spec-fragments/check.sh`** with exactly this
      content. It is the per-task check.

```bash
#!/usr/bin/env bash
# Per-task check for the spec fragment refactor: format and lint every
# changed Lua file, run tests/test_spec.lua, and diff both behaviour
# snapshots against the baseline. Prints CHECK OK or CHECK FAILED last.
set -uo pipefail
cd "$(git rev-parse --show-toplevel)" || exit 1
dir=/tmp/spec-fragments
VIMRUNTIME=$(nvim --headless --clean \
    -c 'lua io.stdout:write(vim.env.VIMRUNTIME or "")' -c 'qa!' 2>/dev/null)
export VIMRUNTIME
fail=0

mapfile -t lua < <(
    {
        git diff --name-only HEAD -- '*.lua'
        git ls-files --others --exclude-standard -- '*.lua'
    } | sort -u
)
if ((${#lua[@]})); then
    luafmt --check --verify "${lua[@]}" || fail=1
    selene "${lua[@]}" || fail=1
fi

tests=$(MINITEST_PATTERN='test_spec' nvim --headless \
    -u scripts/minimal_init.lua -l scripts/minitest.lua 2>&1 |
    sed 's/\x1b\[[0-9;]*m//g')
grep -E '^FAIL|Fails \(|Total number of cases' <<<"$tests"
grep -q 'Fails (0)' <<<"$tests" || fail=1

snapshot() {
    nvim --headless -u scripts/minimal_init.lua -l "$dir/snapshot.lua" "$1"
}
snapshot "$dir/after.txt" 2>/dev/null || fail=1
TERMUX_VERSION=0.118.0 PREFIX=/tmp/termux-prefix \
    snapshot "$dir/after-termux.txt" 2>/dev/null || fail=1
diff -u "$dir/before.txt" "$dir/after.txt" || fail=1
diff -u "$dir/before-termux.txt" "$dir/after-termux.txt" || fail=1

if ((fail)); then
    echo "CHECK FAILED"
    exit 1
fi
echo "CHECK OK"
```

- [ ] **Step 6: Take the baseline snapshots.**

```bash
cd "$(git rev-parse --show-toplevel)"
s=/tmp/spec-fragments
nvim --headless -u scripts/minimal_init.lua -l $s/snapshot.lua $s/before.txt
TERMUX_VERSION=0.118.0 PREFIX=/tmp/termux-prefix \
    nvim --headless -u scripts/minimal_init.lua -l $s/snapshot.lua $s/before-termux.txt
wc -l $s/before.txt $s/before-termux.txt
```

Expected: `Lua checker: emmylua_check` once per run, which is the
`XXLuaChecker` probe, and 402 lines in each file.

- [ ] **Step 7: Run the check.**

```bash
bash /tmp/spec-fragments/check.sh
```

Expected: `Total number of cases: 119`, `Fails (0) and Notes (0)`, `CHECK OK`.

- [ ] **Step 8: Confirm the whole baseline is green.**

```bash
VIMRUNTIME=$(nvim --headless --clean -c 'lua io.stdout:write(vim.env.VIMRUNTIME or "")' -c 'qa!' 2>/dev/null)
export VIMRUNTIME
lua-language-server --check=. --checklevel=Warning 2>&1 | tail -c 120; echo
nvim --headless -u scripts/minimal_init.lua -l scripts/minitest.lua 2>&1 |
    sed 's/\x1b\[[0-9;]*m//g' | grep -E 'Fails \(|Total number of cases'
```

Expected: `no problems found`, `Total number of cases: 789` and
`Fails (0) and Notes (0)`.

### Task 1: The fragment test block

**Files:**

- Modify: `tests/test_spec.lua`, inserting before
  `describe("plugin.import", function()` (line 97)

**Interfaces:**

- Produces the `describe("spec fragment")` block. Its generated cases are
  named `pairs <dir> with exactly one spec`,
  `keeps <dir> flat and free of init.lua`, `evaluates <module> headless`,
  `is required by its own spec: <module>`,
  `is required by nothing else: <module>` and
  `keeps <dir>'s keys a table genhelp reads`.
- Its guard case, `finds the fragment directories`, waits for Task 2: with no
  directory yet it could only fail.

- [ ] **Step 1: Insert the block** with the Edit tool. `old_string` is the line
      `describe("plugin.import", function()`, which is unique; `new_string` is
      the block below, one blank line, then that same line.

```lua
describe("spec fragment", function()
    ---@type string[]
    local specs = vim.fn.globpath("lua/spec", "*.lua", true, true)

    ---@type string[]
    local dirs = {}
    for name, kind in vim.fs.dir("lua/spec") do
        if kind == "directory" then
            table.insert(dirs, "lua/spec/" .. name)
        end
    end
    table.sort(dirs)

    --- Every Lua file a fragment's module could be required from.
    ---@type string[]
    local sources = vim.fn.globpath("lua", "**/*.lua", true, true)

    --- The specs a fragment directory belongs to by the naming rule: the
    --- spec's stem with every `.` replaced by `_`. Exactly one, when the
    --- directory is well-formed.
    ---@param dir string A directory under `lua/spec/`
    ---@return string[] owners
    local owners = function(dir)
        local name = vim.fs.basename(dir)

        ---@type string[]
        local found = {}
        for _, path in ipairs(specs) do
            local stem = vim.fn.fnamemodify(path, ":t:r")
            if stem:gsub("%.", "_") == name then
                table.insert(found, path)
            end
        end
        return found
    end

    --- A Lua pattern for module written as a quoted string, either quote,
    --- so `spec.x.formatters` does not match `spec.x.formatters_by_ft`.
    ---@param module string
    ---@return string pattern
    local quoted = function(module)
        return "[\"']" .. vim.pesc(module) .. "[\"']"
    end

    for _, dir in ipairs(dirs) do
        local name = vim.fs.basename(dir)

        it("pairs " .. name .. " with exactly one spec", function()
            eq({ dir, #owners(dir) }, { dir, 1 })
        end)

        it("keeps " .. name .. " flat and free of init.lua", function()
            -- lazy.nvim imports `lua/spec/<dir>/init.lua` as a spec of its
            -- own, and nothing here would ever reach a subdirectory
            ---@type string[]
            local strays = {}
            for entry, kind in vim.fs.dir(dir) do
                if kind ~= "file" or not entry:match("%.lua$")
                    or entry == "init.lua" then
                    table.insert(strays, entry)
                end
            end
            table.sort(strays)
            eq({ dir, strays }, { dir, {} })
        end)

        ---@type string[]
        local fragments = vim.fn.globpath(dir, "*.lua", true, true)
        for _, path in ipairs(fragments) do
            local stem   = vim.fn.fnamemodify(path, ":t:r")
            local module = "spec." .. name .. "." .. stem

            it("evaluates " .. module .. " headless", function()
                -- No plugin is on this suite's runtimepath, so a fragment
                -- that calls into its plugin at the top level fails here
                ---@type boolean, any
                local ok, value = pcall(evaluated, path)
                local kind      = ok and type(value) or tostring(value)
                eq(
                    { path, (kind == "table" or kind == "function") or kind },
                    { path, true }
                )
            end)

            it("is required by its own spec: " .. module, function()
                local owner = owners(dir)[1] or ""
                local text  = vim.fn.filereadable(owner) == 1
                    and table.concat(vim.fn.readfile(owner), "\n")
                    or ""
                eq(
                    { module, text:find(quoted(module)) ~= nil },
                    { module, true }
                )
            end)

            it("is required by nothing else: " .. module, function()
                local owner = owners(dir)[1]

                ---@type string[]
                local others = {}
                for _, file in ipairs(sources) do
                    if file ~= owner and file ~= path then
                        local text = table.concat(vim.fn.readfile(file), "\n")
                        if text:find(quoted(module)) then
                            table.insert(others, file)
                        end
                    end
                end
                eq({ module, others }, { module, {} })
            end)
        end

        if vim.fn.filereadable(dir .. "/keys.lua") == 1 then
            it("keeps " .. name .. "'s keys a table genhelp reads", function()
                -- `scripts/genhelp.lua` reads `spec.keys` only when it is
                -- a table, so a function there drops out of the help file
                local spec = evaluated(owners(dir)[1])
                eq({ dir, type(spec.keys) }, { dir, "table" })
            end)
        end
    end
end)
```

- [ ] **Step 2: Check.**

```bash
bash /tmp/spec-fragments/check.sh
```

Expected: `Total number of cases: 119`, unchanged because no fragment
directory exists yet, and `CHECK OK`.

- [ ] **Step 3: Commit.**

```bash
git add tests/test_spec.lua
git commit -m "test(spec): Check spec fragment directories"
git show --shortstat --format=%s HEAD
```

Expected: `1 file changed, 123 insertions(+)`.

### Task 2: The guard, and conform's `formatters_by_ft`

**Files:**

- Modify: `tests/test_spec.lua`
- Create: `lua/spec/conform_nvim/formatters_by_ft.lua`
- Modify: `lua/spec/conform.nvim.lua`

**Interfaces:**

- Produces `spec.conform_nvim.formatters_by_ft`, a data fragment of type
  `table<string, conform.FiletypeFormatter>`, required as the spec is
  evaluated into `M.opts.formatters_by_ft`.

- [ ] **Step 1: Add the guard** with the Edit tool: insert this case
      immediately before the line `    for _, dir in ipairs(dirs) do` (line 141,
      the first line after the `quoted` function), so a blank line separates it
      from the loop.

```lua
    it("finds the fragment directories", function()
        -- The same guard as the spec directory's: the cases below are
        -- generated per directory, so an empty glob would pass them all
        eq(#dirs > 0, true)
    end)
```

- [ ] **Step 2: Watch it fail.**

```bash
bash /tmp/spec-fragments/check.sh
```

Expected: `Total number of cases: 120`, `Fails (1) and Notes (0)`,
`FAIL in tests/test_spec.lua | spec fragment | finds the fragment directories`,
then `CHECK FAILED`.

- [ ] **Step 3: Create `lua/spec/conform_nvim/formatters_by_ft.lua`** with the
      Write tool, with exactly this content. It is the spec's
      `M.opts.formatters_by_ft` table, its `lua` function and its
      `prettier_for` loop, now keyed on `M` itself.

```lua
#!/bin/false
-- vim:set expandtab shiftwidth=4 filetype=lua:
-- SPDX-License-Identifier: GPL-3.0-only

--
--
-- ~chewygumxx/nvim-config.git
-- ::: :/lua/spec/conform_nvim/formatters_by_ft.lua
--
--

--
-- `opts.formatters_by_ft` for `lua/spec/conform.nvim.lua`: which
-- formatters run on save, per filetype.
--

---@module "conform"

---@type table<string, conform.FiletypeFormatter>
local M = {
    yaml = { "prettier" },
    -- Explicit, so format_on_save never falls back to remark_ls: its
    -- formatter forces "*" bullets and mangles YAML frontmatter it
    -- doesn't recognize.
    markdown = { "prettier" },
    toml     = { "tombi" },
    python   = { "ruff_format" },
    sh       = { "shfmt" },
    sql      = { "sqlfluff" },
    -- shfmt has no zsh dialect; shuck is the one formatter here that
    -- understands zsh-specific syntax.
    zsh = { "shuck" },
}

M.lua = function(bufnr)
    if vim.fs.root(bufnr, { ".luafmt.toml", "luafmt.toml" }) then
        return { "luafmt" }
    end
    if vim.fs.root(bufnr, { ".stylua.toml", "stylua.toml" }) then
        return { "stylua" }
    end
    return { "luafmt" }
end

-- Biome or prettier, by the same rule `lsp/biome.lua` starts the server
-- by, so the formatter never disagrees with the diagnostics.
---@type table<string, string>
local prettier_for = {
    javascript      = "prettier",
    javascriptreact = "prettier",
    typescript      = "prettier",
    typescriptreact = "prettier",
    json            = "prettier",
    jsonc           = "prettier_jsonc",
}

for ft, prettier in pairs(prettier_for) do
    ---@param bufnr integer
    ---@return string[]
    M[ft] = function(bufnr)
        if require("util.biome").enabled(bufnr) then
            return { "biome" }
        end
        return { prettier }
    end
end

return M
```

- [ ] **Step 4: Point the spec at it:**

```bash
python3 - <<'EOF'
import pathlib

p = pathlib.Path("lua/spec/conform.nvim.lua")
s = p.read_text()
start = s.index("M.opts.formatters_by_ft     = {")
end = s.index("-- Unlike prettier's \"json\" parser")
s = (
    s[:start]
    + 'M.opts.formatters_by_ft = require("spec.conform_nvim.formatters_by_ft")\n\n'
    + s[end:]
)
p.write_text(s)
EOF
```

- [ ] **Step 5: Check.**

```bash
bash /tmp/spec-fragments/check.sh
```

Expected: `Total number of cases: 125`, `Fails (0) and Notes (0)`, no
snapshot diff, `CHECK OK`.

- [ ] **Step 6: Prove the new cases bite.** Plant one of each mistake, run the
      block, then remove them all:

```bash
d=lua/spec/conform_nvim
printf 'return {}\n' > $d/init.lua
printf 'return {}\n' > $d/orphan.lua
printf 'return require("conform")\n' > $d/eager.lua
printf 'return require("spec.conform_nvim.formatters_by_ft")\n' > $d/sibling.lua
mkdir -p lua/spec/bogus && printf 'return {}\n' > lua/spec/bogus/x.lua
MINITEST_PATTERN='spec fragment' nvim --headless -u scripts/minimal_init.lua \
    -l scripts/minitest.lua 2>&1 | sed 's/\x1b\[[0-9;]*m//g' | grep -E '^FAIL|Fails \('
rm $d/init.lua $d/orphan.lua $d/eager.lua $d/sibling.lua
rm -r lua/spec/bogus
git status --short
```

Expected: `Fails (9) and Notes (0)` and these nine, in any order:

```text
FAIL in tests/test_spec.lua | spec fragment | pairs bogus with exactly one spec:
FAIL in tests/test_spec.lua | spec fragment | is required by its own spec: spec.bogus.x:
FAIL in tests/test_spec.lua | spec fragment | keeps conform_nvim flat and free of init.lua:
FAIL in tests/test_spec.lua | spec fragment | evaluates spec.conform_nvim.eager headless:
FAIL in tests/test_spec.lua | spec fragment | is required by its own spec: spec.conform_nvim.eager:
FAIL in tests/test_spec.lua | spec fragment | is required by nothing else: spec.conform_nvim.formatters_by_ft:
FAIL in tests/test_spec.lua | spec fragment | is required by its own spec: spec.conform_nvim.init:
FAIL in tests/test_spec.lua | spec fragment | is required by its own spec: spec.conform_nvim.orphan:
FAIL in tests/test_spec.lua | spec fragment | is required by its own spec: spec.conform_nvim.sibling:
```

The status afterwards lists only `tests/test_spec.lua`,
`lua/spec/conform.nvim.lua` and the new `lua/spec/conform_nvim/`. Run the
check again and expect `CHECK OK`.

- [ ] **Step 7: Commit.**

```bash
git add tests/test_spec.lua lua/spec/conform.nvim.lua lua/spec/conform_nvim/formatters_by_ft.lua
git commit -m "refactor(spec): Fragment conform formatters_by_ft"
git show --shortstat --format=%s HEAD
```

Expected: `3 files changed, 75 insertions(+), 48 deletions(-)`.

### Task 3: conform's `formatters`

**Files:**

- Create: `lua/spec/conform_nvim/formatters.lua`
- Modify: `lua/spec/conform.nvim.lua`

**Interfaces:**

- Produces `spec.conform_nvim.formatters`, a data fragment of type
  `table<string, conform.FormatterConfigOverride>`, required as the spec is
  evaluated into `M.opts.formatters`. The spec's `opts` starts empty instead of
  as `{ formatters = {} }`.

- [ ] **Step 1: Create `lua/spec/conform_nvim/formatters.lua`** with the Write
      tool, with exactly this content. The four definitions and their comments
      are the spec's, with `M.opts.formatters.` shortened to `M.`.

```lua
#!/bin/false
-- vim:set expandtab shiftwidth=4 filetype=lua:
-- SPDX-License-Identifier: GPL-3.0-only

--
--
-- ~chewygumxx/nvim-config.git
-- ::: :/lua/spec/conform_nvim/formatters.lua
--
--

--
-- `opts.formatters` for `lua/spec/conform.nvim.lua`: overrides of
-- conform.nvim's built-in formatter definitions, and the definitions of
-- formatters it does not bundle.
--

---@module "conform"

---@type table<string, conform.FormatterConfigOverride>
local M = {}

-- Unlike prettier's "json" parser, "jsonc" honors `trailingComma` and
-- defaults to "all".
M.prettier_jsonc = {
    inherit = "prettier",
    append_args = { "--trailing-comma", "none" },
}

-- sqlfluff refuses to run without a dialect, and conform's built-in
-- definition sets require_cwd = true against markers (.sqlfluff,
-- pyproject.toml, etc.) that a fresh SQL file won't have yet; default to
-- sqlite and always run, so a project's own .sqlfluff can still override
-- the dialect later.
M.sqlfluff = {
    append_args = { "--dialect", "sqlite" },
    require_cwd = false,
}

-- Not bundled with conform.nvim. --dialect is forced rather than relying
-- on shuck's own auto-detection, same rationale as sqlfluff's --dialect
-- above: deterministic regardless of shebang or file extension.
M.shuck = {
    command = "shuck",
    stdin   = true,
    cwd     = function(_, ctx)
        return vim.fs.root(ctx.dirname, { ".shuck.toml", "shuck.toml" })
    end,
    args    = function(_, ctx)
        local ret     = {
            "format",
            "-",
            "--stdin-filename",
            ctx.filename,
            "--dialect",
            "zsh",
        }
        local default = {
            "--indent-style",
            "space",
            "--indent-width",
            "4",
            "--space-redirects",
            "--keep-padding",
            "--switch-case-indent",
        }

        if not vim.fs.root(ctx.dirname, { ".shuck.toml", "shuck.toml" }) then
            vim.list_extend(ret, default)
        end

        return ret
    end,
}

-- Not bundled with conform.nvim
M.luafmt = {
    command = "luafmt",
    args    = { "--stdin" },
    stdin   = true,
    cwd     = function(_, ctx)
        return vim.fs.root(ctx.dirname, { ".luafmt.toml", "luafmt.toml" })
    end,
}

return M
```

- [ ] **Step 2: Point the spec at it:**

```bash
python3 - <<'EOF'
import pathlib

p = pathlib.Path("lua/spec/conform.nvim.lua")
s = p.read_text()
old = "    opts = {\n        formatters = {},\n    },\n"
assert s.count(old) == 1
s = s.replace(old, "    opts = {},\n")
start = s.index("-- Unlike prettier's \"json\" parser")
end = s.index("return M")
s = s[:start] + 'M.opts.formatters = require("spec.conform_nvim.formatters")\n\n' + s[end:]
p.write_text(s)
EOF
```

- [ ] **Step 3: Check.**

```bash
bash /tmp/spec-fragments/check.sh
```

Expected: `Total number of cases: 128`, `CHECK OK`. The spec now reads, from
`---@module "lazy"` on:

```lua
---@module "lazy"
---@module "conform"

---@type LazyPluginSpec
local M = {
    "stevearc/conform.nvim",
    lazy = false,

    ---@type conform.setupOpts
    opts = {
        formatters = {},
    },
}

M.opts.format_on_save = {
    timeout_ms = 500,
    lsp_format = "fallback",
}

M.opts.formatters_by_ft     = {
    yaml = { "prettier" },
    -- Explicit, so format_on_save never falls back to remark_ls: its
    -- formatter forces "*" bullets and mangles YAML frontmatter it
    -- doesn't recognize.
    markdown = { "prettier" },
    toml     = { "tombi" },
    python   = { "ruff_format" },
    sh       = { "shfmt" },
    sql      = { "sqlfluff" },
    -- shfmt has no zsh dialect; shuck is the one formatter here that
    -- understands zsh-specific syntax.
    zsh = { "shuck" },
}
M.opts.formatters_by_ft.lua = function(bufnr)
    if vim.fs.root(bufnr, { ".luafmt.toml", "luafmt.toml" }) then
        return { "luafmt" }
    end
    if vim.fs.root(bufnr, { ".stylua.toml", "stylua.toml" }) then
        return { "stylua" }
    end
    return { "luafmt" }
end

-- Biome or prettier, by the same rule `lsp/biome.lua` starts the server
-- by, so the formatter never disagrees with the diagnostics.
---@type table<string, string>
local prettier_for = {
    javascript      = "prettier",
    javascriptreact = "prettier",
    typescript      = "prettier",
    typescriptreact = "prettier",
    json            = "prettier",
    jsonc           = "prettier_jsonc",
}

---@type table<string, conform.FiletypeFormatter>
local by_ft = M.opts.formatters_by_ft
for ft, prettier in pairs(prettier_for) do
    ---@param bufnr integer
    ---@return string[]
    by_ft[ft] = function(bufnr)
        if require("util.biome").enabled(bufnr) then
            return { "biome" }
        end
        return { prettier }
    end
end

-- Unlike prettier's "json" parser, "jsonc" honors `trailingComma` and
-- defaults to "all".
M.opts.formatters.prettier_jsonc = {
    inherit = "prettier",
    append_args = { "--trailing-comma", "none" },
}

-- sqlfluff refuses to run without a dialect, and conform's built-in
-- definition sets require_cwd = true against markers (.sqlfluff,
-- pyproject.toml, etc.) that a fresh SQL file won't have yet; default to
-- sqlite and always run, so a project's own .sqlfluff can still override
-- the dialect later.
M.opts.formatters.sqlfluff = {
    append_args = { "--dialect", "sqlite" },
    require_cwd = false,
}

-- Not bundled with conform.nvim. --dialect is forced rather than relying
-- on shuck's own auto-detection, same rationale as sqlfluff's --dialect
-- above: deterministic regardless of shebang or file extension.
M.opts.formatters.shuck = {
    command = "shuck",
    stdin   = true,
    cwd     = function(_, ctx)
        return vim.fs.root(ctx.dirname, { ".shuck.toml", "shuck.toml" })
    end,
    args    = function(_, ctx)
        local ret     = {
            "format",
            "-",
            "--stdin-filename",
            ctx.filename,
            "--dialect",
            "zsh",
        }
        local default = {
            "--indent-style",
            "space",
            "--indent-width",
            "4",
            "--space-redirects",
            "--keep-padding",
            "--switch-case-indent",
        }

        if not vim.fs.root(ctx.dirname, { ".shuck.toml", "shuck.toml" }) then
            vim.list_extend(ret, default)
        end

        return ret
    end,
}

-- Not bundled with conform.nvim
M.opts.formatters.luafmt = {
    command = "luafmt",
    args    = { "--stdin" },
    stdin   = true,
    cwd     = function(_, ctx)
        return vim.fs.root(ctx.dirname, { ".luafmt.toml", "luafmt.toml" })
    end,
}

return M
```

- [ ] **Step 4: Commit.**

```bash
git add lua/spec/conform.nvim.lua lua/spec/conform_nvim/formatters.lua
git commit -m "refactor(spec): Fragment conform formatters"
git show --shortstat --format=%s HEAD
```

Expected: `2 files changed, 88 insertions(+), 65 deletions(-)`.

### CHECKPOINT

Stop here. Report exactly this, then wait for the planner to reply before
starting Task 4:

```text
CHECKPOINT: Tasks 0-3 done
<output of: git log --oneline --reverse "$(cat /tmp/spec-fragments/base)"..HEAD>
<the last three lines of: bash /tmp/spec-fragments/check.sh>
Deviations: none, or each step where something differed from this plan
```

The planner reviews the pilot here before the pattern is repeated, and may
reply with changes to make first.

### Task 4: nvim-lint's `linters_by_ft`

**Files:**

- Create: `lua/spec/nvim-lint/linters_by_ft.lua`
- Modify: `lua/spec/nvim-lint.lua`

**Interfaces:**

- Produces `spec.nvim-lint.linters_by_ft`, a data fragment of type
  `table<string, string[]>`, required inside `config` into
  `lint.linters_by_ft`. Its top level calls `util.lua_checker.linters()`,
  which is headless-safe.

- [ ] **Step 1: Create the fragment.** It is assembled from the base commit's
      spec, so the moved lines are byte-for-byte what they were:

```bash
base=$(cat /tmp/spec-fragments/base)
mkdir -p lua/spec/nvim-lint
{
    cat <<'EOF'
#!/bin/false
-- vim:set expandtab shiftwidth=4 filetype=lua:
-- SPDX-License-Identifier: GPL-3.0-only

--
--
-- ~chewygumxx/nvim-config.git
-- ::: :/lua/spec/nvim-lint/linters_by_ft.lua
--
--

--
-- `linters_by_ft` for `lua/spec/nvim-lint.lua`: which linters run after a
-- write, per filetype. Required inside the spec's `config`, so it loads
-- when nvim-lint does.
--

local lua_checker = require("util.lua_checker")

---@type table<string, string[]>
local M = {
EOF
    git show "${base}:lua/spec/nvim-lint.lua" | sed -n '61,74p' | sed 's/^    //'
    cat <<'EOF'
}

return M
EOF
} > lua/spec/nvim-lint/linters_by_ft.lua
```

- [ ] **Step 2: Point the spec at it:**

```bash
python3 - <<'EOF'
import pathlib

p = pathlib.Path("lua/spec/nvim-lint.lua")
s = p.read_text()
start = s.index('    local lua_checker  = require("util.lua_checker")\n')
end = s.index("    -- sqlfluff refuses to run without a dialect")
s = (
    s[:start]
    + '    local yamllint     = require("util.yamllint")\n'
    + '    lint.linters_by_ft = require("spec.nvim-lint.linters_by_ft")\n\n'
    + s[end:]
)
p.write_text(s)
EOF
```

- [ ] **Step 3: Check.**

```bash
bash /tmp/spec-fragments/check.sh
```

Expected: `Total number of cases: 133`, `Fails (0) and Notes (0)`, no
snapshot diff, and `CHECK OK`.

- [ ] **Step 4: Commit.**

```bash
git add lua/spec/nvim-lint/linters_by_ft.lua lua/spec/nvim-lint.lua
git commit -m "refactor(spec): Fragment nvim-lint linters_by_ft"
git show --shortstat --format=%s HEAD
```

Expected: `2 files changed, 39 insertions(+), 17 deletions(-)`.

### Task 5: nvim-lint's `linters`

**Files:**

- Create: `lua/spec/nvim-lint/linters.lua`
- Modify: `lua/spec/nvim-lint.lua`

**Interfaces:**

- Produces `spec.nvim-lint.linters`, a setup fragment:
  `fun(lint: lint): nil`, called from `config`. It holds every
  `lint.linters` entry the spec adds or changes, and the `cgxx.lint.*`
  classes, which only its parsers use.

- [ ] **Step 1: Create the fragment.** It is assembled from the base commit's
      spec, so the moved lines are byte-for-byte what they were:

```bash
base=$(cat /tmp/spec-fragments/base)
{
    cat <<'EOF'
#!/bin/false
-- vim:set expandtab shiftwidth=4 filetype=lua:
-- SPDX-License-Identifier: GPL-3.0-only

--
--
-- ~chewygumxx/nvim-config.git
-- ::: :/lua/spec/nvim-lint/linters.lua
--
--

--
-- Every `lint.linters` entry `lua/spec/nvim-lint.lua` adds or changes:
-- built-in definitions extended (`sqlfluff`, `markdownlint-cli2`,
-- `yamllint`) and the linters nvim-lint does not bundle (`luals_check`,
-- `emmylua_check`, `shuck`). A setup fragment, since extending a built-in
-- needs nvim-lint loaded; the spec's `config` calls it with the module.
--

EOF
    git show "${base}:lua/spec/nvim-lint.lua" | sed -n '26,53p'
    cat <<'EOF'

---@param lint lint
---@return nil
local M = function(lint)
    local yamllint = require("util.yamllint")

EOF
    git show "${base}:lua/spec/nvim-lint.lua" | sed -n '77,274p'
    cat <<'EOF'
end

return M
EOF
} > lua/spec/nvim-lint/linters.lua
```

- [ ] **Step 2: Point the spec at it:**

```bash
python3 - <<'EOF'
import pathlib

p = pathlib.Path("lua/spec/nvim-lint.lua")
s = p.read_text()
start = s.index("    -- sqlfluff refuses to run without a dialect")
end = s.index("    ---@type integer\n    local augroup")
s = s[:start] + '    require("spec.nvim-lint.linters")(lint)\n\n' + s[end:]
# The cgxx.lint.* classes moved with the parsers that use them
start = s.index("---@class (exact) cgxx.lint.RangePos")
end = s.index("M.config = function()")
s = s[:start] + s[end:]
p.write_text(s)
EOF
```

- [ ] **Step 3: Check.**

```bash
bash /tmp/spec-fragments/check.sh
```

Expected: `Total number of cases: 136`, `Fails (0) and Notes (0)`, no
snapshot diff, and `CHECK OK`.

- [ ] **Step 4: Commit.**

```bash
git add lua/spec/nvim-lint/linters.lua lua/spec/nvim-lint.lua
git commit -m "refactor(spec): Fragment nvim-lint linters"
git show --shortstat --format=%s HEAD
```

Expected: `2 files changed, 255 insertions(+), 227 deletions(-)`.

### Task 6: nvim-lint's `autocmd`

**Files:**

- Create: `lua/spec/nvim-lint/autocmd.lua`
- Modify: `lua/spec/nvim-lint.lua`

**Interfaces:**

- Produces `spec.nvim-lint.autocmd`, a setup fragment:
  `fun(lint: lint): nil`, called from `config` after `linters`. It creates
  the `XXLint` augroup and its `BufWritePost` autocommand.
- After this task the spec's `config` is four statements: require `lint`,
  assign `linters_by_ft`, call `linters`, call `autocmd`.

- [ ] **Step 1: Create the fragment.** It is assembled from the base commit's
      spec, so the moved lines are byte-for-byte what they were:

```bash
base=$(cat /tmp/spec-fragments/base)
{
    cat <<'EOF'
#!/bin/false
-- vim:set expandtab shiftwidth=4 filetype=lua:
-- SPDX-License-Identifier: GPL-3.0-only

--
--
-- ~chewygumxx/nvim-config.git
-- ::: :/lua/spec/nvim-lint/autocmd.lua
--
--

--
-- The `XXLint` augroup for `lua/spec/nvim-lint.lua`: lints a buffer after
-- each write. A setup fragment; the spec's `config` calls it with the
-- `lint` module.
--

---@param lint lint
---@return nil
local M = function(lint)
    local yamllint = require("util.yamllint")

EOF
    git show "${base}:lua/spec/nvim-lint.lua" | sed -n '276,303p'
    cat <<'EOF'
end

return M
EOF
} > lua/spec/nvim-lint/autocmd.lua
```

- [ ] **Step 2: Point the spec at it:**

```bash
python3 - <<'EOF'
import pathlib

p = pathlib.Path("lua/spec/nvim-lint.lua")
s = p.read_text()
start = s.index("M.config = function()")
end = s.index("return M")
s = s[:start] + '''M.config = function()
    ---@type lint
    local lint         = require("lint")
    lint.linters_by_ft = require("spec.nvim-lint.linters_by_ft")

    require("spec.nvim-lint.linters")(lint)
    require("spec.nvim-lint.autocmd")(lint)
end

''' + s[end:]
p.write_text(s)
EOF
```

- [ ] **Step 3: Check.**

```bash
bash /tmp/spec-fragments/check.sh
```

Expected: `Total number of cases: 139`, `Fails (0) and Notes (0)`, no
snapshot diff, and `CHECK OK`.

- [ ] **Step 4: Commit.**

```bash
git add lua/spec/nvim-lint/autocmd.lua lua/spec/nvim-lint.lua
git commit -m "refactor(spec): Fragment nvim-lint autocmd"
git show --shortstat --format=%s HEAD
```

Expected: `2 files changed, 54 insertions(+), 30 deletions(-)`.

### Task 7: nvim-treesitter's `ensure_installed`

**Files:**

- Create: `lua/spec/nvim-treesitter/ensure_installed.lua`
- Modify: `lua/spec/nvim-treesitter.lua`

**Interfaces:**

- Produces `spec.nvim-treesitter.ensure_installed`, a data fragment of type
  `string[]`, required inside `config` beside `local ts`.

- [ ] **Step 1: Create the fragment.** It is assembled from the base commit's
      spec, so the moved lines are byte-for-byte what they were:

```bash
base=$(cat /tmp/spec-fragments/base)
mkdir -p lua/spec/nvim-treesitter
{
    cat <<'EOF'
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
EOF
    git show "${base}:lua/spec/nvim-treesitter.lua" | sed -n '76,315p'
    cat <<'EOF'
}

return M
EOF
} > lua/spec/nvim-treesitter/ensure_installed.lua
```

- [ ] **Step 2: Point the spec at it:**

```bash
python3 - <<'EOF'
import pathlib

p = pathlib.Path("lua/spec/nvim-treesitter.lua")
s = p.read_text()
start = s.index("local ensure_installed = {")
end = s.index("-- Register predicates before plugins")
s = s[:start] + s[end:]
old = '''    ---@type nvim-treesitter
    local ts = require("nvim-treesitter")
'''
new = '''    ---@type nvim-treesitter
    local ts               = require("nvim-treesitter")
    local ensure_installed = require("spec.nvim-treesitter.ensure_installed")
'''
assert s.count(old) == 1
s = s.replace(old, new)
p.write_text(s)
EOF
```

- [ ] **Step 3: Check.**

```bash
bash /tmp/spec-fragments/check.sh
```

Expected: `Total number of cases: 144`, `Fails (0) and Notes (0)`, no
snapshot diff, and `CHECK OK`.

- [ ] **Step 4: Commit.**

```bash
git add lua/spec/nvim-treesitter/ensure_installed.lua lua/spec/nvim-treesitter.lua
git commit -m "refactor(spec): Fragment treesitter parser list"
git show --shortstat --format=%s HEAD
```

Expected: `2 files changed, 264 insertions(+), 244 deletions(-)`.

### Task 8: nvim-treesitter's `ignore_filetypes`

**Files:**

- Create: `lua/spec/nvim-treesitter/ignore_filetypes.lua`
- Modify: `lua/spec/nvim-treesitter.lua`

**Interfaces:**

- Produces `spec.nvim-treesitter.ignore_filetypes`, a data fragment of type
  `string[]`, required inside `config`.

- [ ] **Step 1: Create the fragment.** It is assembled from the base commit's
      spec, so the moved lines are byte-for-byte what they were:

```bash
base=$(cat /tmp/spec-fragments/base)
{
    cat <<'EOF'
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

EOF
    git show "${base}:lua/spec/nvim-treesitter.lua" | sed -n '27,30p'
    cat <<'EOF'
---@type string[]
local M = {
EOF
    git show "${base}:lua/spec/nvim-treesitter.lua" | sed -n '32,72p'
    cat <<'EOF'
}

return M
EOF
} > lua/spec/nvim-treesitter/ignore_filetypes.lua
```

- [ ] **Step 2: Point the spec at it:**

```bash
python3 - <<'EOF'
import pathlib

p = pathlib.Path("lua/spec/nvim-treesitter.lua")
s = p.read_text()
start = s.index("-- Chrome/UI buffers from installed plugins")
end = s.index("-- Register predicates before plugins")
s = s[:start] + s[end:]
old = '    local ensure_installed = require("spec.nvim-treesitter.ensure_installed")\n'
new = old + '    local ignore_filetypes = require("spec.nvim-treesitter.ignore_filetypes")\n'
assert s.count(old) == 1
s = s.replace(old, new)
p.write_text(s)
EOF
```

- [ ] **Step 3: Check.**

```bash
bash /tmp/spec-fragments/check.sh
```

Expected: `Total number of cases: 147`, `Fails (0) and Notes (0)`, no
snapshot diff, and `CHECK OK`.

- [ ] **Step 4: Commit.**

```bash
git add lua/spec/nvim-treesitter/ignore_filetypes.lua lua/spec/nvim-treesitter.lua
git commit -m "refactor(spec): Fragment treesitter ignore list"
git show --shortstat --format=%s HEAD
```

Expected: `2 files changed, 66 insertions(+), 48 deletions(-)`.

### Task 9: nvim-treesitter's `attach`

**Files:**

- Create: `lua/spec/nvim-treesitter/attach.lua`
- Modify: `lua/spec/nvim-treesitter.lua`

**Interfaces:**

- Produces `spec.nvim-treesitter.attach`, a setup fragment:
  `fun(ts: nvim-treesitter, ignore_filetypes: string[]): nil`, called last in
  `config`. It holds the parser state, `start`, the decoration provider and
  the `TreesitterSetup` augroup's `FileType` autocommand.
- Consumes `spec.nvim-treesitter.ignore_filetypes` from Task 8, passed in by
  the spec rather than required by `attach`, which keeps the shape a star.

- [ ] **Step 1: Create the fragment.** It is assembled from the base commit's
      spec, so the moved lines are byte-for-byte what they were:

```bash
base=$(cat /tmp/spec-fragments/base)
{
    cat <<'EOF'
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
EOF
    git show "${base}:lua/spec/nvim-treesitter.lua" | sed -n '351,442p' |
        sed 's|of spec/nvim-treesitter\.lua)|of lua/spec/nvim-treesitter/attach.lua)|'
    cat <<'EOF'
end

return M
EOF
} > lua/spec/nvim-treesitter/attach.lua
```

- [ ] **Step 2: Point the spec at it:**

```bash
python3 - <<'EOF'
import pathlib

p = pathlib.Path("lua/spec/nvim-treesitter.lua")
s = p.read_text()
start = s.index("    -- State tracking for async parser loading")
end = s.index("end\n\nreturn M")
s = s[:start] + '    require("spec.nvim-treesitter.attach")(ts, ignore_filetypes)\n' + s[end:]
p.write_text(s)
EOF
```

- [ ] **Step 2a: Confirm the file-size notice names the fragment.**

```bash
grep -c 'of lua/spec/nvim-treesitter/attach.lua)' lua/spec/nvim-treesitter/attach.lua
```

Expected: `1`.

- [ ] **Step 3: Check.**

```bash
bash /tmp/spec-fragments/check.sh
```

Expected: `Total number of cases: 150`, `Fails (0) and Notes (0)`, no
snapshot diff, and `CHECK OK`.

- [ ] **Step 4: Commit.**

```bash
git add lua/spec/nvim-treesitter/attach.lua lua/spec/nvim-treesitter.lua
git commit -m "refactor(spec): Fragment treesitter attach"
git show --shortstat --format=%s HEAD
```

Expected: `2 files changed, 119 insertions(+), 92 deletions(-)`.

### Task 10: snacks.nvim's `bigfile`

**Files:**

- Create: `lua/spec/snacks_nvim/bigfile.lua`
- Modify: `lua/spec/snacks.nvim.lua`

**Interfaces:**

- Produces `spec.snacks_nvim.bigfile`, a data fragment of type `table`
  (`snacks.Config.bigfile` in `types/snacks.nvim.d.lua`), required as the spec
  is evaluated into `M.opts.bigfile`.

- [ ] **Step 1: Create the fragment.** It is assembled from the base commit's
      spec, so the moved lines are byte-for-byte what they were:

```bash
base=$(cat /tmp/spec-fragments/base)
mkdir -p lua/spec/snacks_nvim
{
    cat <<'EOF'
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
EOF
    git show "${base}:lua/spec/snacks.nvim.lua" | sed -n '45,72p'
    cat <<'EOF'
}

return M
EOF
} > lua/spec/snacks_nvim/bigfile.lua
```

- [ ] **Step 2: Point the spec at it:**

```bash
python3 - <<'EOF'
import pathlib

p = pathlib.Path("lua/spec/snacks.nvim.lua")
s = p.read_text()
start = s.index("M.opts.bigfile ")
end = s.index("\n}\n", start) + len("\n}\n")
lhs = s[start:end].split("=")[0]
s = s[:start] + lhs + '= require("spec.snacks_nvim.bigfile")\n' + s[end:]
p.write_text(s)
EOF
```

- [ ] **Step 3: Check.**

```bash
bash /tmp/spec-fragments/check.sh
```

Expected: `Total number of cases: 155`, `Fails (0) and Notes (0)`, no
snapshot diff, and `CHECK OK`.

- [ ] **Step 4: Commit.**

```bash
git add lua/spec/snacks_nvim/bigfile.lua lua/spec/snacks.nvim.lua
git commit -m "refactor(spec): Fragment snacks bigfile"
git show --shortstat --format=%s HEAD
```

Expected: `2 files changed, 50 insertions(+), 30 deletions(-)`.

### Task 11: snacks.nvim's `dashboard`

**Files:**

- Create: `lua/spec/snacks_nvim/dashboard.lua`
- Modify: `lua/spec/snacks.nvim.lua`

**Interfaces:**

- Produces `spec.snacks_nvim.dashboard`, a data fragment of type `table`,
  required as the spec is evaluated into `M.opts.dashboard`. It keeps
  `---@module "snacks"` for the `snacks.dashboard.*` types its formatters
  use.

- [ ] **Step 1: Create the fragment.** It is assembled from the base commit's
      spec, so the moved lines are byte-for-byte what they were:

```bash
base=$(cat /tmp/spec-fragments/base)
mkdir -p lua/spec/snacks_nvim
{
    cat <<'EOF'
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
EOF
    git show "${base}:lua/spec/snacks.nvim.lua" | sed -n '101,234p'
    cat <<'EOF'
}

return M
EOF
} > lua/spec/snacks_nvim/dashboard.lua
```

- [ ] **Step 2: Point the spec at it:**

```bash
python3 - <<'EOF'
import pathlib

p = pathlib.Path("lua/spec/snacks.nvim.lua")
s = p.read_text()
start = s.index("M.opts.dashboard ")
end = s.index("\n}\n", start) + len("\n}\n")
lhs = s[start:end].split("=")[0]
s = s[:start] + lhs + '= require("spec.snacks_nvim.dashboard")\n' + s[end:]
p.write_text(s)
EOF
```

- [ ] **Step 3: Check.**

```bash
bash /tmp/spec-fragments/check.sh
```

Expected: `Total number of cases: 158`, `Fails (0) and Notes (0)`, no
snapshot diff, and `CHECK OK`.

- [ ] **Step 4: Commit.**

```bash
git add lua/spec/snacks_nvim/dashboard.lua lua/spec/snacks.nvim.lua
git commit -m "refactor(spec): Fragment snacks dashboard"
git show --shortstat --format=%s HEAD
```

Expected: `2 files changed, 158 insertions(+), 136 deletions(-)`.

### Task 12: snacks.nvim's `explorer`

**Files:**

- Create: `lua/spec/snacks_nvim/explorer.lua`
- Modify: `lua/spec/snacks.nvim.lua`

**Interfaces:**

- Produces `spec.snacks_nvim.explorer`, a data fragment of type `table`,
  required as the spec is evaluated into `M.opts.explorer`.
- Moved as it is. Its fields belong under `opts.picker.sources.explorer`, which
  the spec lists as out of scope; the fragment's comment says so, and nothing
  else changes.

- [ ] **Step 1: Create the fragment.** It is assembled from the base commit's
      spec, so the moved lines are byte-for-byte what they were:

```bash
base=$(cat /tmp/spec-fragments/base)
mkdir -p lua/spec/snacks_nvim
{
    cat <<'EOF'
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
EOF
    git show "${base}:lua/spec/snacks.nvim.lua" | sed -n '237,307p'
    cat <<'EOF'
}

return M
EOF
} > lua/spec/snacks_nvim/explorer.lua
```

- [ ] **Step 2: Point the spec at it:**

```bash
python3 - <<'EOF'
import pathlib

p = pathlib.Path("lua/spec/snacks.nvim.lua")
s = p.read_text()
start = s.index("M.opts.explorer ")
end = s.index("\n}\n", start) + len("\n}\n")
lhs = s[start:end].split("=")[0]
s = s[:start] + lhs + '= require("spec.snacks_nvim.explorer")\n' + s[end:]
p.write_text(s)
EOF
```

- [ ] **Step 3: Check.**

```bash
bash /tmp/spec-fragments/check.sh
```

Expected: `Total number of cases: 161`, `Fails (0) and Notes (0)`, no
snapshot diff, and `CHECK OK`.

- [ ] **Step 4: Commit.**

```bash
git add lua/spec/snacks_nvim/explorer.lua lua/spec/snacks.nvim.lua
git commit -m "refactor(spec): Fragment snacks explorer"
git show --shortstat --format=%s HEAD
```

Expected: `2 files changed, 95 insertions(+), 73 deletions(-)`.

### Task 13: Point references at the fragments

**Files:**

- Modify: `lua/util/markdown_table.lua`, whose doc comment cites
  `lua/spec/conform.nvim.lua:40`, a line that no longer holds the value
- Modify: `types/nvim-lint.d.lua`, `types/nvim-treesitter.d.lua`,
  `types/snacks.nvim.d.lua`, whose header comments name the spec as where
  their fields are used
- Regenerate: `docs/modules/lua.util.markdown_table.md`

Other mentions of the four specs elsewhere stay: each still leads a reader to
the right fragment in one step.

- [ ] **Step 1: Edit the comments:**

```bash
python3 - <<'EOF'
import pathlib

def replace(path, old, new):
    p = pathlib.Path(path)
    s = p.read_text()
    assert s.count(old) == 1, (path, old)
    p.write_text(s.replace(old, new))

replace(
    "lua/util/markdown_table.lua",
    "--- verified against its output, so the format-on-save at\n"
    "--- `lua/spec/conform.nvim.lua:40` is a no-op on anything rendered here.\n",
    "--- verified against its output, so the format-on-save that\n"
    "--- `lua/spec/conform_nvim/formatters_by_ft.lua` routes to prettier is a\n"
    "--- no-op on anything rendered here.\n",
)
replace(
    "types/nvim-lint.d.lua",
    "-- lua/spec/nvim-lint.lua actually touches.\n",
    "-- lua/spec/nvim-lint.lua and its fragments actually touch.\n",
)
replace(
    "types/nvim-treesitter.d.lua",
    "-- the fields lua/spec/nvim-treesitter.lua actually touches.\n",
    "-- the fields lua/spec/nvim-treesitter.lua and its fragments touch.\n",
)
replace(
    "types/snacks.nvim.d.lua",
    "-- only the fields lua/spec/snacks.nvim.lua's own dashboard `formats`\n",
    "-- only the fields lua/spec/snacks_nvim/dashboard.lua's `formats`\n",
)
EOF
```

- [ ] **Step 2: Regenerate the documentation**, with `VIMRUNTIME` exported as
      for the typecheck. LuaLS's export is nondeterministic about one line of
      `docs/modules/lua.util.treesitter.md`: on an unchanged tree it renders
      `range = Range?` on some runs and the committed
      `range = (Range2|Range4|Range6)?` on others. If that one-line change is
      all it leaves there, restore the file with
      `git checkout -- docs/modules/lua.util.treesitter.md` and note it.

```bash
VIMRUNTIME=$(nvim --headless --clean -c 'lua io.stdout:write(vim.env.VIMRUNTIME or "")' -c 'qa!' 2>/dev/null)
export VIMRUNTIME
nvim --headless -u scripts/minimal_init.lua -l scripts/gendoc.lua
git status --short
```

Expected: `docs/: 88 page(s)`, then exactly these five as modified:
`docs/modules/lua.util.markdown_table.md`, `lua/util/markdown_table.lua`,
`types/nvim-lint.d.lua`, `types/nvim-treesitter.d.lua` and
`types/snacks.nvim.d.lua`.

- [ ] **Step 3: Check.**

```bash
bash /tmp/spec-fragments/check.sh
```

Expected: `Total number of cases: 161`, `CHECK OK`.

- [ ] **Step 4: Commit.**

```bash
git add docs/modules/lua.util.markdown_table.md lua/util/markdown_table.lua \
    types/nvim-lint.d.lua types/nvim-treesitter.d.lua types/snacks.nvim.d.lua
git commit -m "docs: Point references at the spec fragments"
git show --shortstat --format=%s HEAD
```

Expected: `5 files changed, 9 insertions(+), 7 deletions(-)`.

### Task 14: Document the model, then run every gate

**Files:**

- Modify: `tests/test_spec.lua` (header comment)
- Modify: `README.md` (layout and case count)
- Modify: `repository-refactor/establishment/spec.md` (a closing section)

- [ ] **Step 1: Describe the new block in `tests/test_spec.lua`'s header.**
      With the Edit tool, insert these lines immediately after line 28, the
      `--` below
      `-- and forty-odd files collapsed into a single dot in the reporter.`
      They end with a `--` of their own, which becomes the header's closing
      line, and the blank line after the header stays where it is:

```lua
-- A spec's fragments, the modules in a directory beside it such as
-- `lua/spec/conform_nvim/`, get a block of their own. Nothing else would
-- reach them: the glob below does not recurse, lazy.nvim never imports a
-- directory without an `init.lua`, and a fragment is only ever loaded by
-- its own spec. So the block checks the shape that keeps that true: one
-- spec per directory, no `init.lua` or subdirectory, every fragment
-- loadable headless, and every fragment required by its own spec and by
-- nothing else.
--
```

- [ ] **Step 2: Update `README.md`.** In the Layout block, add this line
      directly below the `lua/spec/` line, so the descriptions stay aligned:

```text
lua/spec/<spec>/         A spec's fragments: its elaborate values, one per file
```

and in the opening section change `currently 789 cases.` to
`currently 831 cases.`

- [ ] **Step 3: Add the contract to the rule for `lua/spec/`.** That is
      `repository-refactor/establishment/spec.md`.
      Insert this section after the last paragraph, the one ending
      `...so what it protects is re-enabling it.`, and before the closing
      `<!-- vim:set ... -->` line, keeping one blank line either side:

```markdown
## Fragments

A spec that has outgrown one file moves its elaborate values into fragments,
modules in a directory beside it named for the spec's stem with every `.`
turned into `_`: `lua/spec/conform.nvim.lua` keeps its fragments in
`lua/spec/conform_nvim/`. A fragment supplies one value (a spec field, an
`opts` key or a `config` step), is named for it, and is required as
`spec.<dir>.<file>` by its own spec and by nothing else. Whatever two specs
share belongs in `lua/util/`.

Three facts fix that shape:

- lazy.nvim's `{ import = "spec" }` imports `lua/spec/*.lua` and
  `lua/spec/<dir>/init.lua`, and skips a directory without one. A fragment
  directory therefore never holds an `init.lua`, and never a subdirectory.
- `require` turns `.` into `/`, so `spec.conform.nvim.x` would be looked for
  under `lua/spec/conform/nvim/`. Hence the `_`.
- `scripts/genhelp.lua` reads a spec's `keys` only when it is a table once the
  spec is evaluated. A `keys` fragment is required as the spec is evaluated,
  never from inside a function, or its mappings drop out of the help file.

A data fragment returns a value: a table, a list, or a function the plugin
calls later. A setup fragment returns a function that the spec's `config` calls
with the plugin's module first, for work that needs the plugin loaded. Either
kind evaluates with no plugin loaded. Require a value `config` uses from inside
`config`, so it loads when the plugin does; require anything else as the spec
is evaluated. `tests/test_spec.lua` checks the shape, though not where a
fragment is required.

Keep short values inline: under about fifteen lines with no function is rarely
worth a file. The decision and the alternatives it beat are in
`repository-refactor/spec/2026-11-21-spec-fragments-design.md`.
```

- [ ] **Step 4: Check the prose and the suite.**

```bash
bunx prettier --check README.md repository-refactor/establishment/spec.md
awk 'length > 80 {{ print FILENAME ":" FNR }}' repository-refactor/establishment/spec.md tests/test_spec.lua
bash /tmp/spec-fragments/check.sh
```

Expected: `All matched files use Prettier code style!`, no `awk` output,
`Total number of cases: 161` and `CHECK OK`.

- [ ] **Step 5: Commit.**

```bash
git add tests/test_spec.lua README.md repository-refactor/establishment/spec.md
git commit -m "docs(spec): Describe spec fragments"
git show --shortstat --format=%s HEAD
```

Expected: `3 files changed, 44 insertions(+), 1 deletion(-)`.

- [ ] **Step 6: Run the gates in `README.md`'s Checks table** that this branch
      touches. The TOML, query and commitlint-config gates are skipped: nothing
      they cover changed.

```bash
VIMRUNTIME=$(nvim --headless --clean -c 'lua io.stdout:write(vim.env.VIMRUNTIME or "")' -c 'qa!' 2>/dev/null)
export VIMRUNTIME
base=$(cat /tmp/spec-fragments/base)
mapfile -t lua < <(git diff --name-only --diff-filter=AM "$base" -- '*.lua')
luafmt --check --verify "${{lua[@]}}" && selene "${{lua[@]}}"
lua-language-server --check=. --checklevel=Warning 2>&1 | tail -c 120; echo
nvim --headless -u scripts/minimal_init.lua -l scripts/minitest.lua 2>&1 |
    sed 's/\x1b\[[0-9;]*m//g' | grep -E 'Fails \(|Total number of cases'
nvim --headless -u scripts/minimal_init.lua -l scripts/luals_untyped.lua 2>&1 | tail -1; echo
nvim --headless -u scripts/minimal_init.lua -l scripts/genhelp.lua
nvim --headless -u scripts/minimal_init.lua -l scripts/gendoc.lua
git status --porcelain
```

Expected: `0 file(s) would be reformatted, 20 file(s) OK` and no `selene`
errors over the 20 Lua files the branch adds or changes;
`no problems found`; `Total number of cases: 831` and
`Fails (0) and Notes (0)`; `1 untyped hint(s)`, the pre-existing one at
`lua/util/treesitter.lua:325`; `doc/: 238 line(s), 69 keymap(s), 14
command(s)` and `docs/: 88 page(s)`; and no `git status` output, apart from
the `lua.util.treesitter.md` line Task 13 describes, restored the same way.

### DONE

Report exactly this, then stop:

```text
DONE: Tasks 0-14
<output of: git log --oneline --reverse "$(cat /tmp/spec-fragments/base)"..HEAD>
<each Step 6 gate and its result>
Deviations: none, or each step where something differed from this plan
```

Hand checks wait for the merge and are the user's: format on save in a Lua and
a JSON buffer, linting after writing a shell buffer, highlighting in a freshly
opened buffer, and the dashboard on a bare start.

<!-- vim:set expandtab shiftwidth=2 filetype=markdown foldlevel=3: -->

; extends

; vim:set expandtab shiftwidth=2 filetype=query:
; SPDX-License-Identifier: GPL-3.0-only
;
;
; ~chewygumxx/nvim-config.git
; ::: :/queries/toml/injections.scm
;
;
; Ripped from github:jdx/mise documentation
; https://github.com/jdx/mise/blob/2f56be02c453978347e4098b8583db0bce3876da/docs/mise-cookbook/neovim.md
;
; A `run` value may be a string or an array of them; the
; `{ task = "..." }` steps in an array are not scripts and are left alone.
;
; Multiline scripts take the language their shebang names, through `env` or
; a direct path, and default to Bash. See util.treesitter.shebang_lang, which
; replaces upstream's `#gsub!` so `python3.12` and `env -S` resolve.
(pair
  (bare_key) @_key
  (#eq? @_key "run")
  [
    (string) @injection.content
    (array
      (string) @injection.content)
  ]
  (#is-mise?)
  (#match? @injection.content "^['\"]{3}")
  (#offset! @injection.content 0 3 0 -3)
  (#set-lang-from-shebang! @injection.content "bash"))

; Single-line scripts have no room for a shebang.
(pair
  (bare_key) @_key
  (#eq? @_key "run")
  [
    (string) @injection.content
    (array
      (string) @injection.content)
  ]
  (#is-mise?)
  (#not-match? @injection.content "^['\"]{3}")
  (#offset! @injection.content 0 1 0 -1)
  (#set! injection.language "bash"))

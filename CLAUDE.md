# CLAUDE.md

Guidance for Claude Code when working in this repository.

## What this repository is

This is a Neovim configuration written in Nix with nixvim. `flake.nix` builds one Neovim package from the module in `config/`. `~/nixos-config` consumes this repository as its `nixvim` flake input.

The configuration is shaped like LazyVim. It has LazyVim's keys, options, autocmds, and the glue code that LazyVim layers over its plugins. It does not use lazy.nvim or Mason. Nix installs every plugin, tool, and language server.

## Rules

- Nix declares the configuration. Declare plugins, options, keymaps, autocmds, user commands, and which-key groups with nixvim options (`plugins.*`, `opts`, `globals`, `keymaps`, `autoCmd`, `autoGroups`, `userCommands`).
- Lua only holds functions that must run inside the editor. Put them in `config/lua/cipher/<name>.lua`. A short one-off callback can stay inline as `__raw`.
- LazyVim's default key wins a collision. When one of your own tools wants a LazyVim key, move the tool. The user reassigned three LazyVim keys. `<leader>bb` opens the buffer picker, most recently viewed first, and `<leader>`` ` `` still switches to the other buffer. `<leader>gg` opens Neogit, and Lazygit at the project root is on `<leader>gz`. `<leader>sd` greps from the current file's directory, and the diagnostics picker is on `<leader>xd`.
- Take a plugin from its nixvim module, `plugins.<name>`. If nixvim has no module, add `pkgs.vimPlugins.<name>` to `extraPlugins`. Add a flake input (`flake = false`, built with `pkgs.vimUtils.buildVimPlugin`) only for a plugin that nixpkgs lacks, as rex-relay and guh are.
- Name an autocmd group `cipher_<name>` where LazyVim names it `lazyvim_<name>`.
- To remove a plugin, remove its file, its import, and every reference to it.
- Keep a comment only for a reason that the code cannot show.

## Layout

| Path | Contents |
|---|---|
| `flake.nix` | Flake inputs, the lualine and hmts overlays, and the package output |
| `lib/default.nix` | `keymap.map`, `keymap.fn`, and `icons`, passed to every module |
| `config/default.nix` | Imports the modules below |
| `config/settings.nix` | Options and globals, including `mapleader`, `autoformat`, and `root_spec` |
| `config/autocmd.nix` | LazyVim's autocmds in `cipher_*` groups, and the user's `cipher_osc52_yank`, which copies each yank to the terminal's clipboard |
| `config/keymaps.nix` | LazyVim's general keymaps, the `<leader>u` toggle list, and the user's own maps |
| `config/cipher.nix` | Ships the `cipher.*` Lua modules and wires the root cache and format-on-save autocmds |
| `config/lua/cipher/` | The Lua glue modules |
| `config/plugins/default.nix` | Imports one file per plugin, grouped by directory |
| `config/plugins/lsp/keymaps.nix` | The one LSP key table |
| `config/plugins/snacks/picker.nix` | LazyVim's picker keys |
| `config/plugins/editor/whichkey.nix` | LazyVim's which-key groups |
| `scripts/parity/` | The parity gate |

A file has no effect unless a chain of imports from `config/default.nix` reaches it.

## The `cipher.*` Lua modules

Each module ports the LazyVim file named in its first line, except `cipher.pr`, `cipher.diffbandit` and `cipher.neorex`, which are the user's own. `config/cipher.nix` lists the modules and ships each one through `extraFiles`.

| Module | Holds | Called from |
|---|---|---|
| `cipher.root` | Project root detection: the git repository, then LSP workspace folders, then cwd. LazyVim puts the LSP workspace first, and `vim.g.root_spec` in `config/settings.nix` reorders it | `config/keymaps.nix`, the pickers, the explorer, lualine |
| `cipher.format` | `enabled`, `toggle`, `enable`, `format`, `formatexpr`. Reads `vim.g.autoformat` and `vim.b.autoformat` | The `BufWritePre` autocmd in `config/cipher.nix`, `<leader>cf`, `<leader>uf` |
| `cipher.lsp` | `setup` sets each LSP key only in buffers where a client supports the methods in `has`. Also inlay hints, folds, code actions, and peek | `config/plugins/lsp/keymaps.nix` |
| `cipher.lint` | Debounced nvim-lint run | `config/plugins/lsp/lint.nix` |
| `cipher.mini` | The mini.pairs wrapper and the `g` whole-buffer text object for mini.ai | `config/plugins/mini/default.nix` |
| `cipher.cmp` | `map` builds the `<Tab>` chain from named actions. Supermaven registers `ai_accept` when it loads | `config/plugins/completion/blink.nix`, `config/plugins/ai/supermaven.nix` |
| `cipher.lualine` | `root_dir` and `pretty_path` statusline components | `config/plugins/ui/lualine.nix` |
| `cipher.treesitter` | Buffer-local move keys for nvim-treesitter-textobjects | `config/plugins/treesitter/treesitter-textobjects.nix` |
| `cipher.pr` | `pick` opens the Snacks pull request picker. `open` fetches the chosen pull request and opens DiffBandit on it against its base branch. `attach` adds guh's keys and comments to that DiffBandit | `config/plugins/git/diffbandit.nix`, `config/plugins/git/guh.nix`, `cipher.diffbandit` |
| `cipher.diffbandit` | `open` and `log_file` open reviews, `refresh` rereads the changes, `relay` has rex-relay's keys work on DiffBandit's own comments during a review, `neogit` stands in for Neogit's Diffview module | `config/plugins/git/diffbandit.nix`, `config/plugins/git/neogit.nix`, `config/plugins/ai/rex-relay.nix`, `config/autocmd.nix` |
| `cipher.neorex` | `relay` points rex-relay at an open pane when neorex's launch pane has closed, and turns DiffBandit's buffer names into work-tree paths. `review` opens a review in a plain Neovim in a new Rex tab, because neorex would make a pane of each of DiffBandit's windows | `config/plugins/ai/rex-relay.nix`, `cipher.diffbandit`, `cipher.pr` |

## Key scheme

The leader is `<space>` and the local leader is `\`. The prefixes are LazyVim's: `<leader>b` buffer, `<leader>c` code, `<leader>f` file and find, `<leader>g` git, `<leader>gh` hunks, `<leader>q` quit and session, `<leader>s` search, `<leader>u` ui toggles, `<leader>w` windows, `<leader>x` diagnostics and quickfix, `<leader><tab>` tabs.

The user's own tools sit on keys that LazyVim leaves free:

| Tool | Keys |
|---|---|
| claudecode.nvim | `<leader>a` group |
| overseer | `<leader>o` group. `<leader>og`, `<leader>oG`, and `<leader>op` run the Go test templates. `<leader>or` restarts the last task |
| LSP peek | `<leader>cpd`, `<leader>cpt` |
| Go embedded-SQL format | `<leader>cF` |
| Run the current Go file | `<leader>cx`, in Go buffers only |
| dadbod UI | `<leader>D` |
| yazi | `<leader>fy`, `<leader>fY` |
| mini.files | `<leader>fm`, `<leader>fM` |
| oil | `-` |
| neogit | `<leader>gg`, in place of LazyVim's Lazygit |
| Lazygit | `<leader>gz` at the project root, `<leader>gG` at the cwd |
| guh | `<leader>gu` opens the repo's page (or your notifications), `<leader>gU` opens the PR, issue, commit or URL under the cursor. `<leader>gvg` and `<leader>gvG` pick a GitHub pull request and open it in guh. `g?` lists its keys inside `guh://` buffers. `dv` there opens the pull request in DiffBandit, where `-` returns to guh and Enter (on a line or a selection) comments on it through guh, and guh's comments show as diagnostics (author and date first; `]d`, `<C-w>d`) |
| octo | `<leader>gvp`, `<leader>gvP`, in the `<leader>gv` review group. LazyVim's octo extra uses `<leader>gp` and `<leader>gP`, which hold the Snacks GitHub pickers |
| DiffBandit | `<leader>gvv` uncommitted changes, `<leader>gvb` branch, `<leader>gvf` and `<leader>gvF` history, `<leader>gvr` refresh, `<leader>gvq` close. `<leader>gvd` and `<leader>gvD` pick a GitHub pull request. Inside, `-` stages (its default, `<Space>`, is the leader), `<CR>` goes from the file list to the diff, `j` and `k` go to the next and previous change there (the arrow keys move by lines), `<A-h>` and `<A-l>` move between the file list and the two sides (Rex passes them on, `focus_side` in nixos-config's `users/rex/init.lua`), `<C-n>` and `<C-p>` cycle them, `<Tab>` folds or unfolds the unchanged lines, and `g?` lists the rest |
| Snacks undo picker | `<leader>su` |
| Find files from the current file's directory | `<leader>fd` |
| Find all files, gitignored and hidden ones too, without `node_modules` and the like | `<leader>F`. The folders left out are in `generated` in `config/plugins/snacks/picker.nix` |
| Grep from the current file's directory | `<leader>sd`, in place of LazyVim's diagnostics picker |
| Diagnostics picker | `<leader>xd`. `<leader>sD` still lists the buffer's diagnostics |

In insert mode, `<Tab>` jumps to the next snippet stop. If no snippet is active, it accepts the Supermaven suggestion. If there is no suggestion, it inserts a tab.

## Verify

Stage each new file with `git add` first. Nix leaves untracked files out of a flake.

```bash
scripts/parity/verify.sh /tmp/parity.tsv
```

The script builds this configuration through `~/nixos-config`, runs `scripts/parity/probe.lua` in the built `nvim`, and prints a line such as `PARITY pass=377 fail=0 inconclusive=0 excluded=19`. It then lists each row that did not pass. The TSV file has one row per check. A Nix evaluation error prints before the `PARITY` line.

The run passes when the line shows `fail=0 inconclusive=0` and the script exits 0.

`scripts/parity/lazyvim-keys.tsv` lists LazyVim's keys. `scripts/parity/exclusions.tsv` lists the keys that this configuration leaves out, each with a reason.

Do not build with `nix build .` or `nix run .` in this repository. Both fail on a stale plugin hash in this repository's own `flake.lock`. The script builds with the inputs that `~/nixos-config` pins, which is what the installed editor uses.

To try something by hand, run the `nvim` path that the script prints. Point `XDG_STATE_HOME`, `XDG_DATA_HOME`, `XDG_CACHE_HOME`, and `CLAUDE_CONFIG_DIR` at a temporary directory so that the run does not write to your real state.

## Add a key

1. Check `scripts/parity/lazyvim-keys.tsv`. If LazyVim uses the key, pick another one.
2. Add the key to the `keymaps` list in the file of the plugin that it drives. Use `keymap.map mode lhs rhs { desc = "..."; }`. Use `keymap.fn "<lua>"` when the right-hand side is a Lua call.
3. For a key that needs an LSP capability, add a row to `keys` in `config/plugins/lsp/keymaps.nix` and name the method in `has`.
4. For a toggle, add a row to `toggles` in `config/keymaps.nix`.
5. For a key that belongs to one filetype, put it in `files."after/ftplugin/<ft>.lua".keymaps` with `buffer = true`.
6. If the key starts a new prefix, add a group to `plugins.which-key.settings.spec` in the same file.
7. Run the gate.

## Add a plugin

1. Create `config/plugins/<group>/<name>.nix` and set `plugins.<name>.enable = true`. Put the plugin's settings and keymaps in the same file.
2. Import the file in `config/plugins/default.nix`.
3. If the plugin needs a function at runtime, add `config/lua/cipher/<name>.lua` and add `<name>` to `modules` in `config/cipher.nix`. Pass the data from Nix with `lib.nixvim.toLuaObject`.
4. To load the plugin on demand, set `plugins.<name>.lazyLoad.settings` with `cmd`, `event`, or `keys`. lz.n loads the plugin, and `lzn-auto-require` loads it on the first `require`.
5. Run `git add` on the new files, and then run the gate.

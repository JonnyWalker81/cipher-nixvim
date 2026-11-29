#!/usr/bin/env python3
"""Extract LazyVim's default keymaps from a checkout into lazyvim-keys.tsv.

usage: extract-lazyvim-keys.py <path-to-LazyVim-checkout> > lazyvim-keys.tsv
"""
import re
import sys
from pathlib import Path

root = Path(sys.argv[1]) / "lua" / "lazyvim"
FILES = [
    "config/keymaps.lua",
    "plugins/coding.lua",
    "plugins/editor.lua",
    "plugins/formatting.lua",
    "plugins/ui.lua",
    "plugins/util.lua",
    "plugins/lsp/init.lua",
    "plugins/extras/editor/snacks_picker.lua",
    "plugins/extras/editor/snacks_explorer.lua",
]
# Keys whose spec spans several lines, so the line regexes below miss them.
MULTILINE = [
    ("n", "<leader>sr", "global", "", "Search and Replace", "plugins/editor.lua"),
    ("x", "<leader>sr", "global", "", "Search and Replace", "plugins/editor.lua"),
    ("n", "<leader>?", "global", "", "Buffer Keymaps (which-key)", "plugins/editor.lua"),
    ("n", "<c-w><space>", "global", "", "Window Hydra Mode (which-key)", "plugins/editor.lua"),
    ("n", "<leader>fe", "global", "", "Explorer Snacks (root dir)", "plugins/extras/editor/snacks_explorer.lua"),
    ("n", "<leader>fE", "global", "", "Explorer Snacks (cwd)", "plugins/extras/editor/snacks_explorer.lua"),
    ("n", "<leader>cF", "global", "", "Format Injected Langs", "plugins/formatting.lua"),
    ("x", "<leader>cF", "global", "", "Format Injected Langs", "plugins/formatting.lua"),
    ("n", "<leader>up", "global", "", "Toggle Auto Pairs", "plugins/coding.lua"),
    ("n", "<leader>co", "lsp", "codeAction", "Organize Imports", "plugins/lsp/init.lua"),
    ("n", "]]", "lsp", "documentHighlight", "Next Reference", "plugins/lsp/init.lua"),
    ("n", "[[", "lsp", "documentHighlight", "Prev Reference", "plugins/lsp/init.lua"),
    ("n", "<a-n>", "lsp", "documentHighlight", "Next Reference", "plugins/lsp/init.lua"),
    ("n", "<a-p>", "lsp", "documentHighlight", "Prev Reference", "plugins/lsp/init.lua"),
]
# The picker extra registers these through the LSP key table, so they are buffer-local.
PICKER_LSP = {"gd", "gr", "gI", "gy", "gai", "gao", "<leader>ss", "<leader>sS"}


def modes(raw):
    found = re.findall(r'"([a-z])"', raw or "")
    return found or ["n"]


rows = []
for rel in FILES:
    scope = "lsp" if rel == "plugins/lsp/init.lua" else "global"
    for line in (root / rel).read_text().splitlines():
        s = line.strip()
        if s.startswith("--"):
            continue
        desc = re.search(r'desc\s*=\s*"([^"]*)"', s)
        has = re.search(r'has\s*=\s*\{?\s*"([^"]*)"', s)
        m = re.search(r'\bmap\(\s*(\{[^}]*\}|"[^"]*")\s*,\s*"([^"]+)"', s)
        if m:
            d = desc.group(1) if desc else ""
            if not d:
                tail = re.search(r',\s*"([^"]+)"\)\s*$', s)
                d = tail.group(1) if tail else ""
            for mode in modes(m.group(1)):
                rows.append((mode, m.group(2), scope, "", d, rel))
            continue
        m = re.match(r'\{\s*"([^"]+)"\s*,', s)
        if m and desc:
            mo = re.search(r"mode\s*=\s*(\{[^}]*\}|\"[^\"]*\")", s)
            row_scope = "lsp" if m.group(1) in PICKER_LSP and "snacks_picker" in rel else scope
            for mode in modes(mo.group(1) if mo else ""):
                rows.append((mode, m.group(1), row_scope, has.group(1) if has else "", desc.group(1), rel))
            continue
        for lhs in re.findall(r':map\("([^"]+)"\)', s):
            rows.append(("n", lhs, "global", "", "toggle", rel))

rows += MULTILINE
seen = set()
print("mode\tlhs\tscope\thas\tdesc\tsource")
for r in rows:
    if (r[0], r[1]) in seen:
        continue
    seen.add((r[0], r[1]))
    print("\t".join(r))

# Agent review workflow  (Rex + neorex + Claude Code)

Open this sheet:  <leader>h   or   :Cheatsheet          Close:  q

## The loop

  1. Ask the agent (Claude Code in another Rex pane) for a change.
  2. Its edits reload in open buffers by themselves (autoread).
  3. <leader>gvv   review all uncommitted changes in DiffBandit
  4. Enter         go from the file list to the diff (Ctrl+n / Ctrl+p
                   cycle: file list, old side, new side)
  5. <leader>rc    comment on the line / selection, as many as you like
  6. <leader>rS    send every comment to the agent and submit
  7. Agent edits again: <leader>gvr refreshes the diff. Back to 3.

  Either side takes comments: use the left (old) side for removed lines.
  In neorex the review opens in a tab of its own, which closes with it.

## Rex panes  (Alt = pane keys; Ctrl+h/j/k/l are free for programs)

  Alt+h/j/k/l        focus pane left / down / up / right
  Alt+Shift+h/j/k/l  move pane
  Alt+Enter, Alt+m   zoom pane
  Alt+t              toggle floating pane
  Alt+Shift+c        close pane
  Alt+n / Alt+p      next / previous tab
  Alt+1..9           go to session N

  neorex [file]      Neovim with every window as a Rex pane
  emrex [file]       the same for Emacs (Doom), on one Emacs daemon

## Send to the agent  (rex-relay, prefix <leader>r)

  <leader>rI    type path:line (or a range) at the agent's prompt
  <leader>ri    same, then focus the agent's pane
  <leader>ry    copy /abs/path:line to the clipboard
  <leader>rc    comment on the line / selection        (n, x)
  <leader>re    edit the comment under the cursor
  <leader>rd    delete the comment under the cursor
  <leader>rl    list comments (quickfix: e edit, d delete)
  <leader>rs    paste all comments into the agent's input
  <leader>rS    paste and press Enter
  :checkhealth rex-relay   which agents it can see

  It sends to the agent in the same Rex tab, else the only one in the
  session, else it asks. Comments live in memory until sent.

## DiffBandit  (prefix <leader>gv)

  <leader>gvv   uncommitted changes          q / <leader>gvq   close
  <leader>gvb   branch vs base, with what is not committed yet
  <leader>gvf   history of this file         <leader>gvF  of the repo
  <leader>gvd   review a pull request        <leader>gvD  any state
  <leader>gvr   refresh (also happens when Neovim regains focus)

  Enter        from the file list into the diff
  j k          next / previous change, then the next file; 5j, the arrow
               keys and <C-d> <C-u> move by lines
  alt+h alt+l  between the file list, the old side and the new side,
               on the same line       <C-n> <C-p>  the same, going round
  <Tab>        hide the unchanged lines, or show them again

  ]c [c   next / previous change       ]f [f   next / previous file
  -       stage or unstage it          <<  >>  take the other side
  C       file list                    gf      open the file in a tab
  gn      comment (as <leader>rc)      gN      suggest replacement code
  T       every comment so far         g?      all the keys
  In the file list: j / k preview each file, cc writes a commit message.
  In a pull request: Enter comments on GitHub, - goes back to guh.

  In a shell: diffbandit, diffbandit --staged, diffbandit pr 12,
  or git diffbandit. git diff itself still uses difftastic.

## Find and grep  (FFF; snacks versions on F / G)

  <leader><space>               find files (FFF, cwd)
  <leader>ff, <leader>fc        find or create a file by path (Emacs-style)
  <leader>/, <leader>sg         live grep (FFF, cwd)
  <leader>sd                    grep the current file's directory
  <leader>sw                    grep word under cursor / selection
  <leader>F                     find all files, gitignored too (project root)
  <leader>G                     grep (snacks, project root)
  In snacks pickers: Alt+i toggles git-ignored files.
  FFF query filters:  dir/   *.lua   !test/   git:modified

## Multicursor  (built into Neovim 0.14, :help multicursor)

  <leader>m     a cursor on every match of the word / the selection
  Q             add / remove a cursor here
  zq*  zqgn     every match of the word / of the last search
  V..j then Q   a cursor on each selected line
  Ctrl+click    add / remove a cursor
  q=            motions move every cursor
  ]C / [C       next / previous cursor
  g Ctrl+A      number the cursors 1, 2, 3, ...
  Esc Esc, Ctrl+L   clear the cursors        gQ   bring them back
  Then edit as usual: cw, ciw, A ... run at every cursor; u undoes all.

## Org files  (prefix <leader>O)

  <leader>Oa    agenda (~/org)
  <leader>Oc    capture (t task, i idea -> ~/org/gtd/inbox.org)

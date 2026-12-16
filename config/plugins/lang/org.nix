{ config, pkgs, ... }:

# nvim-orgmode over the same ~/org tree that Doom Emacs manages, so tasks,
# agenda and capture work from Neovim too. Keywords and the inbox capture
# targets mirror users/doom.d/config-org-gtd.el in nixos-config. Doom-only
# layers (org-roam, denote, org-journal, org-jira, GTD dashboards) stay in
# Emacs; they edit the same plain-text files.
{
  plugins.orgmode = {
    enable = true;
    # nixpkgs' vimPlugins.orgmode is a luarocks build against nixpkgs' luajit;
    # next to the Neovim nightly (its own luajit) the two collide in the lua
    # env. Build the plugin from the Neovim package's own Lua package set.
    package = pkgs.neovimUtils.buildNeovimPlugin {
      luaAttr = config.package.lua.pkgs.orgmode;
    };
    settings = {
      org_agenda_files = "~/org/**/*.org";
      org_default_notes_file = "~/org/gtd/inbox.org";
      org_todo_keywords = [
        "TODO(t)"
        "NEXT(n)"
        "WAITING(w)"
        "SOMEDAY(s)"
        "|"
        "DONE(d)"
        "CANCELLED(c)"
      ];
      org_capture_templates = {
        t = {
          description = "Task";
          template = "* TODO %?\n  %U";
          target = "~/org/gtd/inbox.org";
          headline = "Tasks";
        };
        i = {
          description = "Idea";
          template = "* %U %?";
          target = "~/org/gtd/inbox.org";
          headline = "Ideas";
        };
      };
      # <leader>o belongs to overseer; org's global and in-buffer maps
      # (agenda <leader>Oa, capture <leader>Oc, ...) live under <leader>O.
      mappings.prefix = "<leader>O";
    };
  };

  plugins.which-key.settings.spec = [
    {
      __unkeyed-1 = "<leader>O";
      group = "org";
    }
  ];
}

let
  # A floating terminal keeps the key for the program running in it.
  nav = dir: desc: {
    __unkeyed-1 = "<C-${dir}>";
    __unkeyed-2.__raw = ''
      function(self)
        return self:is_floating() and "<c-${dir}>" or vim.schedule(function()
          vim.cmd.wincmd("${dir}")
        end)
      end
    '';
    inherit desc;
    expr = true;
    mode = "t";
  };

  hide = key: desc: {
    __unkeyed-1 = key;
    __unkeyed-2 = "hide";
    inherit desc;
    mode = "t";
  };
in
{
  plugins.snacks.settings.terminal = {
    enabled = true;

    win.keys = {
      nav_h = nav "h" "Go to Left Window";
      nav_j = nav "j" "Go to Lower Window";
      nav_k = nav "k" "Go to Upper Window";
      nav_l = nav "l" "Go to Right Window";
      hide_slash = hide "<C-/>" "Hide Terminal";
      hide_underscore = hide "<c-_>" "which_key_ignore";
    };
  };
}

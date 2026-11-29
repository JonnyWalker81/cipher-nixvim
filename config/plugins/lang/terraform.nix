{ lib, pkgs, ... }:
{
  filetype.extension = {
    tf = "terraform";
    tfvars = "terraform";
  };

  plugins = {
    conform-nvim.settings = {
      formatters_by_ft = {
        terraform = [ "terraform_fmt" ];
        tf = [ "terraform_fmt" ];
      };
      formatters = {
        terraform_fmt.command = lib.getExe pkgs.terraform;
      };
    };

    lsp.servers.terraformls.enable = true;
  };
}

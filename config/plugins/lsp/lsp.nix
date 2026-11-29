{ icons, lib, ... }:
{
  imports = [
    ./conform-additional.nix
    ./keymaps.nix
    ./lint.nix
  ];

  diagnostic.settings = {
    underline = true;
    update_in_insert = false;
    virtual_text = {
      spacing = 4;
      source = "if_many";
      prefix = "●";
    };
    severity_sort = true;
    signs.text = lib.nixvim.toRawKeys {
      "vim.diagnostic.severity.ERROR" = icons.diagnostics.Error;
      "vim.diagnostic.severity.WARN" = icons.diagnostics.Warning;
      "vim.diagnostic.severity.HINT" = icons.diagnostics.Hint;
      "vim.diagnostic.severity.INFO" = icons.diagnostics.Information;
    };
    float = {
      border = "rounded";
      source = true;
      header = "";
      prefix = "";
    };
  };

  plugins = {
    lsp = {
      enable = true;
      capabilities = ''
        capabilities = vim.tbl_deep_extend(
          "force",
          capabilities,
          {
            textDocument = {
              completion = {
                completionItem = {
                  snippetSupport = true,
                  resolveSupport = {
                    properties = {
                      "documentation",
                      "detail",
                      "additionalTextEdits",
                    },
                  },
                },
              },
              foldingRange = {
                dynamicRegistration = false,
                lineFoldingOnly = true,
              },
            },
            workspace = {
              fileOperations = {
                didRename = true,
                willRename = true,
              },
            },
          }
        )
      '';

      servers.typos_lsp = {
        enable = true;
        extraOptions = {
          init_options.diagnosticSeverity = "Hint";
        };
      };
    };

    lsp-signature.enable = true;
    lsp-lines.enable = false; # Disabled for performance - uses virtual lines which redraw on cursor move

    lsp-format.enable = false;
  };
}

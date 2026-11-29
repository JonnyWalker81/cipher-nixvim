{ lib, ... }:
let
  inherit (lib.nixvim) mkRaw toLuaObject;

  fn = body: mkRaw "function() ${body} end";

  # `has` names the LSP methods a client must support for the key to exist in a
  # buffer. `enabled` is a Lua predicate checked per buffer on top of that.
  key =
    mode: lhs: rhs:
    {
      has ? null,
      enabled ? null,
      ...
    }@options:
    {
      inherit
        mode
        lhs
        rhs
        has
        enabled
        ;
      opts = removeAttrs options [
        "has"
        "enabled"
      ];
    };

  action = kind: mkRaw ''require("cipher.lsp").action["${kind}"]'';
  peek = method: fn ''require("cipher.lsp").peek("textDocument/${method}")'';

  wordsEnabled = mkRaw "function() return Snacks.words.is_enabled() end";

  canOrganizeImports = mkRaw ''
    function(buf)
      return vim.iter(require("cipher.lsp").code_actions({ bufnr = buf })):any(function(kind)
        return kind:find("^source%.organizeImports%.?") ~= nil
      end)
    end
  '';

  symbolKinds = [
    "Class"
    "Constructor"
    "Enum"
    "Field"
    "Function"
    "Interface"
    "Method"
    "Module"
    "Namespace"
    "Package"
    "Property"
    "Struct"
    "Trait"
  ];

  kindFilter = toLuaObject {
    default = symbolKinds;
    markdown = false;
    help = false;
    # lua_ls reports control flow structures as packages.
    lua = lib.remove "Package" symbolKinds;
  };

  keys = [
    (key "n" "<leader>cl" (fn "Snacks.picker.lsp_config()") { desc = "Lsp Info"; })
    (key "n" "gd" (fn "Snacks.picker.lsp_definitions()") { desc = "Goto Definition"; has = "definition"; })
    (key "n" "gr" (fn "Snacks.picker.lsp_references()") { desc = "References"; nowait = true; })
    (key "n" "gI" (fn "Snacks.picker.lsp_implementations()") { desc = "Goto Implementation"; })
    (key "n" "gy" (fn "Snacks.picker.lsp_type_definitions()") { desc = "Goto T[y]pe Definition"; })
    (key "n" "gD" (mkRaw "vim.lsp.buf.declaration") { desc = "Goto Declaration"; })
    (key "n" "K" (fn ''return vim.lsp.buf.hover({ border = "rounded", max_width = 80 })'') { desc = "Hover"; })
    (key "n" "gK" (fn "return vim.lsp.buf.signature_help()") { desc = "Signature Help"; has = "signatureHelp"; })
    (key "i" "<c-k>" (fn "return vim.lsp.buf.signature_help()") { desc = "Signature Help"; has = "signatureHelp"; })
    (key [ "n" "x" ] "<leader>ca" (mkRaw "vim.lsp.buf.code_action") { desc = "Code Action"; has = "codeAction"; })
    (key [ "n" "x" ] "<leader>cc" (mkRaw "vim.lsp.codelens.run") { desc = "Run Codelens"; has = "codeLens"; })
    (key "n" "<leader>cC" (fn "vim.lsp.codelens.enable(true, { bufnr = 0 })") {
      desc = "Refresh & Display Codelens";
      has = "codeLens";
    })
    (key "n" "<leader>cR" (fn "Snacks.rename.rename_file()") {
      desc = "Rename File";
      has = [
        "workspace/didRenameFiles"
        "workspace/willRenameFiles"
      ];
    })
    (key "n" "<leader>cr" (mkRaw "vim.lsp.buf.rename") { desc = "Rename"; has = "rename"; })
    (key "n" "<leader>cA" (action "source") { desc = "Source Action"; has = "codeAction"; })
    (key "n" "<leader>co" (action "source.organizeImports") {
      desc = "Organize Imports";
      has = "codeAction";
      enabled = canOrganizeImports;
    })

    (key "n" "]]" (fn "Snacks.words.jump(vim.v.count1)") {
      desc = "Next Reference";
      has = "documentHighlight";
      enabled = wordsEnabled;
    })
    (key "n" "[[" (fn "Snacks.words.jump(-vim.v.count1)") {
      desc = "Prev Reference";
      has = "documentHighlight";
      enabled = wordsEnabled;
    })
    (key "n" "<a-n>" (fn "Snacks.words.jump(vim.v.count1, true)") {
      desc = "Next Reference";
      has = "documentHighlight";
      enabled = wordsEnabled;
    })
    (key "n" "<a-p>" (fn "Snacks.words.jump(-vim.v.count1, true)") {
      desc = "Prev Reference";
      has = "documentHighlight";
      enabled = wordsEnabled;
    })

    (key "n" "<leader>ss" (fn "Snacks.picker.lsp_symbols({ filter = ${kindFilter} })") {
      desc = "LSP Symbols";
      has = "documentSymbol";
    })
    (key "n" "<leader>sS" (fn "Snacks.picker.lsp_workspace_symbols({ filter = ${kindFilter} })") {
      desc = "LSP Workspace Symbols";
      has = "workspace/symbols";
    })
    (key "n" "gai" (fn "Snacks.picker.lsp_incoming_calls()") {
      desc = "C[a]lls Incoming";
      has = "callHierarchy/incomingCalls";
    })
    (key "n" "gao" (fn "Snacks.picker.lsp_outgoing_calls()") {
      desc = "C[a]lls Outgoing";
      has = "callHierarchy/outgoingCalls";
    })

    (key "n" "<leader>cpd" (peek "definition") { desc = "Peek Definition"; has = "definition"; })
    (key "n" "<leader>cpt" (peek "typeDefinition") { desc = "Peek Type Definition"; has = "typeDefinition"; })
  ];
in
{
  plugins.snacks.settings.words.enabled = true;

  plugins.which-key.settings.spec = [
    {
      __unkeyed-1 = "<leader>cp";
      group = "peek";
    }
  ];

  # Post, because setup needs Snacks to be loaded.
  extraConfigLuaPost = ''
    require("cipher.lsp").setup(${
      toLuaObject {
        inherit keys;
        inlay_hints = {
          enabled = true;
          exclude = [ "vue" ];
        };
        codelens.enabled = false;
        folds.enabled = true;
      }
    })
  '';
}

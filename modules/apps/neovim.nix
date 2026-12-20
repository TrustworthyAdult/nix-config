# Neovim via nvf, loosely modelled on LazyVim's defaults:
# the theme's colorscheme (matching Ghostty; see theme.nix), snacks (picker,
# explorer, dashboard, notifier, lazygit), blink.cmp, lualine, bufferline,
# which-key, gitsigns, flash, noice, trouble, todo-comments, grug-far,
# mini.ai/pairs, treesitter + LSP, and Rust (rust-analyzer with clippy,
# crates.nvim, codelldb).
{ inputs, config, ... }:
let
  inherit (config) theme;

  # Helper for keymaps that call Lua.
  lua = key: action: desc: {
    inherit key desc;
    mode = "n";
    lua = true;
    action = "function() ${action} end";
  };
in
{
  flake.modules.nixos.neovim = { pkgs, lib, ... }: {
    imports = [ inputs.nvf.nixosModules.default ];

    programs.nvf = {
      enable = true;

      settings.vim = {
        viAlias = true;
        vimAlias = true;

        globals = {
          mapleader = " ";
          maplocalleader = "\\";
        };

        # LazyVim's lua/lazyvim/config/options.lua, trimmed.
        options = {
          number = true;
          relativenumber = true;
          mouse = "a";
          expandtab = true;
          shiftwidth = 2;
          tabstop = 2;
          smartindent = true;
          ignorecase = true;
          smartcase = true;
          signcolumn = "yes";
          cursorline = true;
          wrap = false;
          scrolloff = 4;
          sidescrolloff = 8;
          splitright = true;
          splitbelow = true;
          undofile = true;
          confirm = true;
          laststatus = 3;
          showmode = false;
          timeoutlen = 300;
          updatetime = 200;
          # Square borders on floating windows. Snacks and blink follow this.
          winborder = "single";
        };

        clipboard = {
          enable = true;
          registers = "unnamedplus";
          providers.wl-copy.enable = true;
        };

        # nvf's built-in theme support: it adds the plugin and applies the
        # colorscheme before any other plugin is set up.
        theme = lib.mkIf (theme.nvim.plugin == null) {
          enable = true;
          inherit (theme.nvim) name style;
        };

        # A scheme nvf has no built-in theme for (theme.nix's `nvim.plugin`):
        # the plugin, applied in the same place nvf applies its own themes.
        startPlugins = lib.optional (theme.nvim.plugin != null) (theme.nvim.plugin pkgs);
        luaConfigRC.theme = lib.mkIf (theme.nvim.plugin != null) {
          before = [
            "pluginConfigs"
            "lazyConfigs"
          ];
          after = [ ];
          data = theme.nvim.setup;
        };

        # UI
        statusline.lualine = {
          enable = true;
          setupOpts.options.theme = theme.nvim.lualine;
        };
        tabline.nvimBufferline.enable = true;
        binds.whichKey.enable = true;

        # Square borders for plugins that pick their own: nvf's border style
        # (which which-key follows), and noice's rounded views.
        ui.borders.globalStyle = "single";
        ui.noice = {
          enable = true;
          setupOpts.views =
            lib.genAttrs
              [
                "popup"
                "cmdline_popup"
                "cmdline_input"
                "confirm"
              ]
              (_: {
                border.style = "single";
              });
        };
        visuals.nvim-web-devicons.enable = true;

        utility.snacks-nvim = {
          enable = true;
          setupOpts = {
            bigfile.enabled = true;
            dashboard = {
              enabled = true;
              # Snacks' default layout includes a "startup" section that needs
              # lazy.nvim, which nvf doesn't use. Its "Config" and "Session"
              # entries don't apply here either.
              sections = [
                { section = "header"; }
                {
                  section = "keys";
                  gap = 1;
                  padding = 1;
                }
              ];
              # fastfetch's NixOS logo, generated with
              # `fastfetch --logo nixos --structure "" --pipe` (fastfetch 2.71).
              preset.header = builtins.readFile ./_nixos-logo.txt;
              preset.keys = [
                {
                  icon = " ";
                  key = "f";
                  desc = "Find File";
                  action = ":lua Snacks.dashboard.pick('files')";
                }
                {
                  icon = " ";
                  key = "n";
                  desc = "New File";
                  action = ":ene | startinsert";
                }
                {
                  icon = " ";
                  key = "g";
                  desc = "Find Text";
                  action = ":lua Snacks.dashboard.pick('live_grep')";
                }
                {
                  icon = " ";
                  key = "r";
                  desc = "Recent Files";
                  action = ":lua Snacks.dashboard.pick('oldfiles')";
                }
                {
                  icon = " ";
                  key = "q";
                  desc = "Quit";
                  action = ":qa";
                }
              ];
            };
            explorer.enabled = true;
            indent.enabled = true;
            input.enabled = true;
            lazygit.enabled = true;
            notifier.enabled = true;
            picker.enabled = true;
            quickfile.enabled = true;
            scope.enabled = true;
            scroll.enabled = true;
            statuscolumn.enabled = true;
            words.enabled = true;
          };
        };

        # Editing
        autocomplete.blink-cmp.enable = true;
        mini.ai.enable = true;
        mini.pairs.enable = true;
        utility.motion.flash-nvim.enable = true;
        utility.grug-far-nvim.enable = true;
        notes.todo-comments.enable = true;
        git.gitsigns.enable = true;

        # Treesitter, LSP, formatting
        treesitter.enable = true;
        lsp = {
          enable = true;
          formatOnSave = true;
          trouble.enable = true;
        };
        languages = {
          enableTreesitter = true;
          enableFormat = true;
          nix.enable = true;
          lua.enable = true;
          bash.enable = true;
          markdown.enable = true;
          toml.enable = true;
          rust = {
            enable = true;
            # Inline crates.io versions, completion and upgrades in Cargo.toml.
            extensions.crates-nvim.enable = true;
            # Step through binaries and tests with codelldb.
            dap.enable = true;
          };
        };

        # Lint with clippy rather than plain `cargo check`.
        lsp.servers.rust-analyzer.settings.rust-analyzer.check.command = "clippy";

        debugger.nvim-dap.ui.enable = true;

        extraPackages = [ pkgs.lazygit ];

        # A subset of LazyVim's default keymaps.
        keymaps = [
          # Pickers
          (lua "<leader><space>" "Snacks.picker.files()" "Find files")
          (lua "<leader>/" "Snacks.picker.grep()" "Grep")
          (lua "<leader>," "Snacks.picker.buffers()" "Buffers")
          (lua "<leader>:" "Snacks.picker.command_history()" "Command history")
          (lua "<leader>ff" "Snacks.picker.files()" "Find files")
          (lua "<leader>fg" "Snacks.picker.git_files()" "Git files")
          (lua "<leader>fr" "Snacks.picker.recent()" "Recent files")
          (lua "<leader>sg" "Snacks.picker.grep()" "Grep")
          (lua "<leader>sh" "Snacks.picker.help()" "Help pages")
          (lua "<leader>sk" "Snacks.picker.keymaps()" "Keymaps")
          (lua "<leader>sd" "Snacks.picker.diagnostics()" "Diagnostics")

          # Explorer, git, notifications
          (lua "<leader>e" "Snacks.explorer()" "Explorer")
          (lua "<leader>gg" "Snacks.lazygit()" "Lazygit")
          (lua "<leader>un" "Snacks.notifier.hide()" "Dismiss notifications")

          # Buffers
          (lua "<leader>bd" "Snacks.bufdelete()" "Delete buffer")
          {
            key = "<S-h>";
            mode = "n";
            action = "<cmd>bprevious<cr>";
            desc = "Prev buffer";
          }
          {
            key = "<S-l>";
            mode = "n";
            action = "<cmd>bnext<cr>";
            desc = "Next buffer";
          }

          # Windows
          {
            key = "<C-h>";
            mode = "n";
            action = "<C-w>h";
            desc = "Go to left window";
          }
          {
            key = "<C-j>";
            mode = "n";
            action = "<C-w>j";
            desc = "Go to lower window";
          }
          {
            key = "<C-k>";
            mode = "n";
            action = "<C-w>k";
            desc = "Go to upper window";
          }
          {
            key = "<C-l>";
            mode = "n";
            action = "<C-w>l";
            desc = "Go to right window";
          }
          {
            key = "<leader>-";
            mode = "n";
            action = "<C-w>s";
            desc = "Split below";
          }
          {
            key = "<leader>|";
            mode = "n";
            action = "<C-w>v";
            desc = "Split right";
          }

          # Misc
          {
            key = "<C-s>";
            mode = [
              "n"
              "i"
              "x"
            ];
            action = "<cmd>w<cr><esc>";
            desc = "Save file";
          }
          {
            key = "<esc>";
            mode = "n";
            action = "<cmd>nohlsearch<cr><esc>";
            desc = "Clear search highlight";
          }
          {
            key = "<leader>qq";
            mode = "n";
            action = "<cmd>qa<cr>";
            desc = "Quit all";
          }
          {
            key = "<leader>xx";
            mode = "n";
            action = "<cmd>Trouble diagnostics toggle<cr>";
            desc = "Diagnostics (Trouble)";
          }
          {
            key = "<leader>cf";
            mode = [
              "n"
              "v"
            ];
            lua = true;
            action = "function() vim.lsp.buf.format() end";
            desc = "Format";
          }
        ];
      };
    };
  };
}

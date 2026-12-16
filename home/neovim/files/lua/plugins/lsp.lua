local U = require("config.util")

U.lsp.on_attach(function(client, buffer)
  if not vim.api.nvim_buf_is_valid(buffer) then
    return
  end
  if client:supports_method("textDocument/inlayHint", buffer) then
    vim.lsp.inlay_hint.enable(true, { bufnr = buffer })
  end
  if client:supports_method("textDocument/foldingRange", buffer) then
    local win = vim.api.nvim_get_current_win()
    vim.wo[win].foldmethod = "expr"
    vim.wo[win].foldexpr = "v:lua.vim.lsp.foldexpr()"
  end
end)

local diagnostic_signs = vim.o.termguicolors
    and {
      [vim.diagnostic.severity.ERROR] = " ",
      [vim.diagnostic.severity.WARN] = " ",
      [vim.diagnostic.severity.HINT] = " ",
      [vim.diagnostic.severity.INFO] = " ",
    }
  or {
    [vim.diagnostic.severity.ERROR] = "E",
    [vim.diagnostic.severity.WARN] = "W",
    [vim.diagnostic.severity.HINT] = "H",
    [vim.diagnostic.severity.INFO] = "I",
  }

vim.diagnostic.config({
  underline = true,
  update_in_insert = false,
  virtual_text = {
    spacing = 4,
    source = "if_many",
    prefix = function(diagnostic)
      return diagnostic_signs[diagnostic.severity]
    end,
  },
  severity_sort = true,
  signs = {
    text = diagnostic_signs,
  },
})

---@type LazyPluginSpec[]
return {
  {
    "neovim/nvim-lspconfig",
    lazy = false,
    event = { "BufReadPre", "LspAttach" },
    ---@class LspConfig
    ---@field servers table<string, ExtendedLspConfig>
    opts = {
      servers = {
        html = {},
        taplo = {},
        eslint = {
          ---@type lspconfig.settings.eslint
          settings = {
            rulesCustomizations = {
              { rule = "prettier/prettier", severity = "off" },
            },
          },
        },
        lua_ls = {
          ---@type lspconfig.settings.lua_ls
          settings = {
            Lua = {
              diagnostics = {
                disable = { "incomplete-signature-doc", "trailing-space", "missing-fields" },
              },
              workspace = {
                checkThirdParty = false,
              },
              codeLens = {
                enable = true,
              },
              completion = {
                callSnippet = "Replace",
              },
              doc = {
                privateName = { "^_" },
              },
              hint = {
                enable = true,
                setType = false,
                paramType = true,
                paramName = "Disable",
                semicolon = "Disable",
                arrayIndex = "Disable",
              },
              telemetry = { enable = false },
            },
          },
        },
        tailwindcss = {
          ---@type lspconfig.settings.tailwindcss
          settings = {
            tailwindCSS = {
              classAttributes = {
                "classNames",
                unpack(vim.tbl_get(vim.lsp.config, "tailwindcss", "settings", "tailwindCSS", "classAttributes") or {}),
              },
              classFunctions = {
                "tw",
                "twMerge",
                "clsx",
                "cn",
                "cva",
                "cx",
                unpack(vim.tbl_get(vim.lsp.config, "tailwindcss", "settings", "tailwindCSS", "classFunctions") or {}),
              },
            },
          },
        },
        intelephense = {
          init_options = {
            globalStoragePath = vim.fn.expand("$XDG_DATA_HOME"),
            licenceKey = vim.fn.expand("$XDG_DATA_HOME/intelephense/licence.txt"),
          },
          ---@type lspconfig.settings.intelephense
          settings = {
            intelephense = {
              telemetry = { enabled = false },
              files = {
                maxSize = 10000000,
              },
            },
            ["intelephense.files.maxSize"] = 10000000,
          },
        },
        nushell = {},
        marksman = {},
        -- Ideally, use only nixd. But it breaks with accents/special chars
        nil_ls = {
          settings = {
            ["nil"] = {
              nix = {
                formattings = { command = "nixfmt" },
                -- maxMemoryMB = 3584,
                flake = {
                  autoArchive = false,
                  autoEvalInputs = false,
                },
              },
            },
          },
        },
        nixd = {
          settings = {
            nixd = {
              nixpkgs = {
                expr = "import <nixpkgs> { }",
              },
              formatting = {
                command = { "nixfmt" },
              },
              options = {
                nixos = {
                  expr = ('(builtins.getFlake ("git+file://" + toString ./.)).nixosConfigurations."%s".options'):format(
                    vim.fn.hostname()
                  ),
                },
                home_manager = {
                  expr = ('(builtins.getFlake ("git+file://" + toString ./.)).homeConfigurations."%s".options'):format(
                    vim.fn.expand("$USER")
                  ),
                },
                flake_parts = {
                  expr = '(builtins.getFlake ("git+file://" + toString ./.)).debug.options',
                },
                flake_parts_system = {
                  expr = '(builtins.getFlake ("git+file://" + toString ./.)).currentSystem.options',
                },
              },
            },
          },
        },
        bashls = {
          ---@type lspconfig.settings.bashls
          settings = {
            bashIde = { shellcheckPath = "" },
          },
        },
        basedpyright = {},
        r_language_server = {},
        biome = {},
        tinymist = {},
        zls = {},
        terraformls = { enabled = vim.fn.executable("terraform") == 1 },
        tofu_ls = { enabled = vim.fn.executable("terraform") == 0 },
        systemd_lsp = {},
        vue_ls = {},
      },
    },
    ---@param opts LspConfig
    config = function(_, opts)
      for server, server_config in pairs(opts.servers) do
        U.lsp.config(server, server_config)
      end

      U.lsp.on_attach(require("config.lsp-keymaps").on_attach)
    end,
  },
  {
    "neovim/nvim-lspconfig",
    optional = true,
    opts = function()
      -- stylua: ignore
      require'config.lsp-keymaps'.add({
        { "<leader>ce",function() U.lsp.select_command() end, desc= "Pick LSP Command" },
        { "<leader>cE", function() U.lsp.select_command({ prompt_for_args = true }) end, desc = "Pick LSP Command with arguments" },
        { "<leader>cl", function() Snacks.picker.lsp_config() end, desc = "Lsp Info" },
        { "gd", vim.lsp.buf.definition, desc = "Goto Definition", has = "textDocument/definition" },
        { "gr", vim.lsp.buf.references, desc = "References", nowait = true },
        { "gI", vim.lsp.buf.implementation, desc = "Goto Implementation" },
        { "gy", vim.lsp.buf.type_definition, desc = "Goto T[y]pe Definition" },
        { "gD", vim.lsp.buf.declaration, desc = "Goto Declaration" },
        { "gK", function() return vim.lsp.buf.signature_help() end, desc = "Signature Help", has = "textDocument/signatureHelp" },
        { "<C-k>", function() return vim.lsp.buf.signature_help() end, mode = "i", desc = "Signature Help", has = "textDocument/signatureHelp" },
        { "<leader>ca", vim.lsp.buf.code_action, desc = "Code Action", mode = { "n", "v" }, has = "textDocument/codeAction" },
        { "<leader>cc", vim.lsp.codelens.run, desc = "Run Codelens", mode = { "n", "v" }, has = "textDocument/codeLens" },
        {
          "<leader>cC",
          function()
            vim.lsp.codelens.enable(true, { bufnr = 0 })
          end,
          desc = "Refresh & Display Codelens",
          mode = { "n" },
          has = "textDocument/codeLens",
        },
        { "<leader>cR", function() Snacks.rename.rename_file() end, desc = "Rename File", mode ={"n"}, has = { "workspace/didRenameFiles", "workspace/willRenameFiles" } },
        { "<leader>cr", vim.lsp.buf.rename, desc = "Rename", has = "textDocument/rename" },
        { "<leader>cA", function()
          vim.lsp.buf.code_action({
            apply = true,
            context = {
              only = { "source" },
              diagnostics = {},
            },
          })
          end, desc = "Source Action", has = "textDocument/codeAction" },
        { "]]", function() Snacks.words.jump(vim.v.count1) end, has = "textDocument/documentHighlight",
          desc = "Next Reference", cond = function() return Snacks.words.is_enabled() end },
        { "[[", function() Snacks.words.jump(-vim.v.count1) end, has = "textDocument/documentHighlight",
          desc = "Prev Reference", cond = function() return Snacks.words.is_enabled() end },
        { "<a-n>", function() Snacks.words.jump(vim.v.count1, true) end, has = "textDocument/documentHighlight",
          desc = "Next Reference", cond = function() return Snacks.words.is_enabled() end },
        { "<a-p>", function() Snacks.words.jump(-vim.v.count1, true) end, has = "textDocument/documentHighlight",
        desc = "Prev Reference", cond = function() return Snacks.words.is_enabled() end },
        { "gd", function() Snacks.picker.lsp_definitions() end, desc = "Goto Definition", has = "textDocument/definition" },
        { "gr", function() Snacks.picker.lsp_references() end, nowait = true, desc = "References" },
        { "gI", function() Snacks.picker.lsp_implementations() end, desc = "Goto Implementation" },
        { "gy", function() Snacks.picker.lsp_type_definitions() end, desc = "Goto T[y]pe Definition" },
      })
    end,
  },
  -- {
  --   "mason-org/mason.nvim",
  --   opts = function(_, opts)
  --     opts.ensure_installed = opts.ensure_installed or {}
  --     if vim.g.nixPureMode then
  --       opts.ensure_installed = {}
  --       opts.automatic_installation = false
  --       return
  --     end
  --
  --     local servers_to_skip = {
  --       "marksman",
  --     }
  --
  --     opts.PATH = "append"
  --     opts.ensure_installed = vim.tbl_filter(function(server)
  --       return not vim.list_contains(servers_to_skip, server)
  --     end, opts.ensure_installed)
  --   end,
  -- },
}

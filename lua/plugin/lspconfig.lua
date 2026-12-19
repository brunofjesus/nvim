return {
  "neovim/nvim-lspconfig",
  event = { "BufReadPre", "BufNewFile" },
  dependencies = {
    'saghen/blink.cmp',
    'joerdav/templ.vim', -- templ syntax highlight
  },
  config = function()
    vim.diagnostic.config({
      virtual_lines = { current_line = true },
      signs = {
        text = {
          [vim.diagnostic.severity.ERROR] = ' ',
          [vim.diagnostic.severity.WARN] = ' ',
          [vim.diagnostic.severity.HINT] = '󰠠 ',
          [vim.diagnostic.severity.INFO] = ' ',
        },
        linehl = {
          [vim.diagnostic.severity.ERROR] = 'ErrorMsg',
          [vim.diagnostic.severity.WARN] = 'WarningMsg',
          [vim.diagnostic.severity.HINT] = 'HintMsg',
          [vim.diagnostic.severity.INFO] = 'InfoMsg',
        },
        numhl = {
          [vim.diagnostic.severity.ERROR] = 'ErrorMsg',
          [vim.diagnostic.severity.WARN] = 'WarningMsg',
          [vim.diagnostic.severity.HINT] = 'HintMsg',
          [vim.diagnostic.severity.INFO] = 'InfoMsg',
        },
      },
    })

    -- LSP keymaps
    vim.api.nvim_create_autocmd("LspAttach", {
      callback = function(ev)
        -- Don't let language servers attach to octo:// buffers (e.g. PR review
        -- diffs). Their non-file:// URIs make servers like gopls throw a
        -- "DocumentURI scheme is not 'file'" JSON RPC parse error.
        if vim.api.nvim_buf_get_name(ev.buf):match("^octo://") then
          vim.schedule(function()
            vim.lsp.buf_detach_client(ev.buf, ev.data.client_id)
          end)
          return
        end

        local opts = { buffer = ev.buf, noremap = true, silent = true }
        local keymap = vim.keymap

        opts.desc = "Format current file"
        keymap.set("n", "gf", function()
          require("conform").format({ lsp_fallback = true })
        end, opts)

        opts.desc = "Go to previous diagnostic"
        keymap.set("n", "[d", function() vim.diagnostic.jump({ count = -1, float = true }) end, opts)

        opts.desc = "Go to next diagnostic"
        keymap.set("n", "]d", function() vim.diagnostic.jump({ count = 1, float = true }) end, opts)

        opts.desc = "Show documentation for what is under cursor"
        keymap.set("n", "K", vim.lsp.buf.hover, opts)

        opts.desc = "Restart LSP"
        keymap.set("n", "<leader>rs", ":LspRestart<CR>", opts)
      end,
    })

    -- apply capabilities to all servers
    vim.lsp.config("*", {
      capabilities = require("blink.cmp").get_lsp_capabilities(),
    })

    -- configure graphql language server
    vim.lsp.config("graphql", {
      filetypes = { "graphql", "gql", "svelte", "typescriptreact", "javascriptreact" },
    })

    -- configure eslint language server (diagnostics only; no format on save)
    vim.lsp.config("eslint", {
      filetypes = {
        "javascript", "javascriptreact", "javascript.jsx",
        "typescript", "typescriptreact", "typescript.tsx",
        "vue", "svelte", "astro",
      },
      settings = {
        -- "auto" resolves the right working dir per buffer (monorepo-friendly)
        workingDirectories = { mode = "auto" },
      },
    })

    -- configure emmet language server
    vim.lsp.config("emmet_ls", {
      filetypes = { "html", "typescriptreact", "javascriptreact", "css", "sass", "scss", "less", "svelte" },
    })

    -- configure lua server (with special settings)
    vim.lsp.config("lua_ls", {
      settings = {
        Lua = {
          diagnostics = {
            globals = { "vim" },
          },
          workspace = {
            library = {
              [require("utils.env").lsp.vimruntime_lua] = true,
              [vim.fn.stdpath("config") .. "/lua"] = true,
            },
          },
        },
      },
    })

    -- configure golang
    vim.lsp.config("gopls", {
      cmd = { "gopls" },
      filetypes = { "go", "gomod", "gowork", "gotmpl", "templ", "tmpl" },
      settings = {
        gopls = {
          gofumpt = true,
          codelenses = {
            gc_details = false,
            generate = true,
            regenerate_cgo = true,
            run_govulncheck = true,
            test = true,
            tidy = true,
            upgrade_dependency = true,
            vendor = true,
          },
          hints = {
            assignVariableTypes = true,
            compositeLiteralFields = true,
            compositeLiteralTypes = true,
            constantValues = true,
            functionTypeParameters = true,
            parameterNames = true,
            rangeVariableTypes = true,
          },
          analyses = {
            nilness = true,
            unusedparams = true,
            unusedwrite = true,
            useany = true,
          },
          usePlaceholders = true,
          completeUnimported = true,
          staticcheck = true,
          directoryFilters = { "-.git", "-.vscode", "-.idea", "-.vscode-test", "-node_modules" },
          semanticTokens = true,
        },
      },
    })

    -- golang templ
    vim.lsp.config("templ", {
      flags = {
        debounce_text_changes = 150,
      },
    })

    -- configure C (clang-tidy diagnostics come from clangd)
    vim.lsp.config("clangd", {
      filetypes = { "c" },
      cmd = {
        "clangd",
        "--background-index",
        "--clang-tidy",
        "--header-insertion=iwyu",
        "--completion-style=detailed",
        "--function-arg-placeholders",
        "--fallback-style=llvm",
      },
    })

    -- prefer composer.json over .git so each package in a monorepo is its own workspace
    vim.lsp.config("intelephense", {
      root_markers = { "composer.json", ".git" },
    })

    vim.filetype.add({
      extension = {
        templ = "templ",
      },
    })

    -- enable all configured servers
    local servers = {
      -- web
      "html",
      "cssls",
      "ts_ls",
      "eslint",
      "graphql",
      "emmet_ls",
      -- data
      "jsonls",
      "yamlls",
      "marksman",
      -- scripting
      "lua_ls",
      "bashls",
      -- python
      "basedpyright",
      -- golang
      "gopls",
      "templ",
      -- c
      "clangd",
      -- infra
      "dockerls",
      "helm_ls",
      "buf_ls",
    }

    if require("utils.env").should_load.php then
      vim.list_extend(servers, { "intelephense" })
    end

    vim.lsp.enable(servers)
  end,
}

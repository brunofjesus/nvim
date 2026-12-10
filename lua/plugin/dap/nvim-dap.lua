return {
    "mfussenegger/nvim-dap",
    config = function()
      local keymap = vim.keymap

      local opts = { noremap = true, silent = true }

      opts.desc = "DAP Continue"
      keymap.set('n', '<F5>', function() require('dap').continue() end, opts)

      opts.desc = "DAP Step Over"
      keymap.set('n', '<F2>', function() require('dap').step_over() end, opts)

      opts.desc = "DAP Step Into"
      keymap.set('n', '<F3>', function() require('dap').step_into() end, opts)

      opts.desc = "DAP Step Out"
      keymap.set('n', '<F4>', function() require('dap').step_out() end, opts)

      opts.desc = "DAP Run To Cursor"
      keymap.set('n', '<F8>', function() require('dap').run_to_cursor() end, opts)

      opts.desc = "DAP Terminate"
      keymap.set('n', '<F10>', function() require('dap').terminate() end, opts)

      opts.desc = "DAP Toggle Breakpoint"
      keymap.set('n', '<Leader>db', function() require('dap').toggle_breakpoint() end, opts)

      opts.desc = "DAP Set Breakpoint"
      keymap.set('n', '<Leader>dB', function() require('dap').set_breakpoint() end, opts)

      -- C debugging via codelldb (installed by mason)
      local dap = require("dap")
      dap.adapters.codelldb = {
        type = "executable",
        command = vim.fn.stdpath("data") .. "/mason/bin/codelldb",
      }
      local function compile_current_file(cc)
        return function()
          vim.cmd("silent! write")
          local src = vim.fn.expand("%:p")
          local out = vim.fn.tempname()
          local res = vim.system({ cc, "-g", "-O0", src, "-o", out }, { text = true }):wait()
          if res.code ~= 0 then
            vim.notify(cc .. " failed:\n" .. (res.stderr or ""), vim.log.levels.ERROR)
            return dap.ABORT
          end
          return out
        end
      end

      local function make_and_ask_binary()
        vim.cmd("silent! wall")
        local res = vim.system({ "make" }, { text = true }):wait()
        if res.code ~= 0 then
          vim.notify("make failed:\n" .. (res.stderr or ""), vim.log.levels.ERROR)
          return dap.ABORT
        end
        local path = vim.fn.input("Binary name: ", vim.fn.getcwd() .. "/", "file")
        if path == "" then
          return dap.ABORT
        end
        return path
      end

      local function has_makefile()
        for _, name in ipairs({ "Makefile", "makefile", "GNUmakefile" }) do
          if vim.uv.fs_stat(vim.fn.getcwd() .. "/" .. name) then
            return true
          end
        end
        return false
      end

      -- evaluated on every debug start, so entries depend on installed tools / cwd
      dap.providers.configs["c-builds"] = function(bufnr)
        if vim.bo[bufnr].filetype ~= "c" then
          return {}
        end

        local configs = {}
        local function add(name, program)
          table.insert(configs, {
            name = name,
            type = "codelldb",
            request = "launch",
            program = program,
            cwd = "${workspaceFolder}",
            stopOnEntry = false,
          })
        end

        if vim.fn.executable("clang") == 1 then
          add("Debug current file (clang)", compile_current_file("clang"))
        end
        if vim.fn.executable("gcc") == 1 then
          add("Debug current file (gcc)", compile_current_file("gcc"))
        end
        if vim.fn.executable("make") == 1 and has_makefile() then
          add("Debug project (make)", make_and_ask_binary)
        end
        return configs
      end

      local sign = vim.fn.sign_define
      sign("DapBreakpoint", { text = "●", texthl = "DapBreakpoint", linehl = "", numhl = ""})
      sign("DapBreakpointCondition", { text = "●", texthl = "DapBreakpointCondition", linehl = "", numhl = ""})
      sign("DapLogPoint", { text = "◆", texthl = "DapLogPoint", linehl = "", numhl = ""})
      sign('DapStopped', { text='', texthl="DapStopped", linehl="DapStopped", numhl= "DapStopped" })
    end,
}

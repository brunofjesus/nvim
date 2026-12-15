vim.api.nvim_create_user_command("Mane", function(opts)
  vim.cmd("edit man://" .. opts.args)
end, {
  nargs = 1,
  desc = "Open a man page in the current window",
})

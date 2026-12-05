return {
  {
    "termux-dynamic-colorscheme",
    virtual = true,
    priority = 1000,
    config = function()
      local cs, bg = "gruvbox", "dark"
      local f = io.open(vim.fn.expand("~/.cache/nvim-live-theme"), "r")
      if f then
        local l1 = f:read("l")
        local l2 = f:read("l")
        f:close()
        if l1 and l1 ~= "" then
          cs = l1
        end
        if l2 == "light" or l2 == "dark" then
          bg = l2
        end
      end
      vim.opt.background = bg
      pcall(vim.cmd.colorscheme, cs)
    end,
  },
}

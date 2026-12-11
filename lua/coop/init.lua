require("coop.set")
require("coop.remap")
require("coop.lazy")
-- Load after lazy.nvim so rtp reset does not strip opt packages
vim.cmd.packadd("nvim.undotree")
require("coop.resource_manager").setup()

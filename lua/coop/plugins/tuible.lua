return {
  dir = "/data/data/com.termux/files/home/tuible",
  cmd = {
    "Tuible",
    "TuibleInsert",
    "TuibleHover",
    "TuibleSearch",
    "TuibleBooks",
    "TuibleTranslation",
  },
  keys = {
    { "<leader>Bt", "<cmd>Tuible<cr>",            desc = "Tuible: Bible TUI" },
    { "<leader>BT", "<cmd>TuibleTranslation<cr>", desc = "Tuible: Switch default translation" },
    { "<leader>Bs", "<cmd>TuibleSearch<cr>",      desc = "Tuible: Search Bible" },
    { "<leader>Bb", "<cmd>TuibleBooks<cr>",       desc = "Tuible: Book/Chapter/Verse" },
    { "<leader>Bh", "<cmd>TuibleHover<cr>",       desc = "Tuible: Hover verse ref" },
    { "<leader>Bi", ":TuibleInsert ",             desc = "Tuible: Insert verse ref" },
  },
  opts = {
    format = "markdown",
    win_type = "float",
    flash_ms = 2500,
    keymap_prefix = "<leader>B",
  },
}

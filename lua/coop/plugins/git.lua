local function ensure_ssh_agent()
  local sock = vim.env.SSH_AUTH_SOCK
  if sock and sock ~= "" then
    local existing = vim.system({ "ssh-add", "-l" }, { env = { SSH_AUTH_SOCK = sock } }):wait()
    if existing.code ~= 2 then
      return
    end
  end

  sock = vim.fn.expand("~/.ssh/ssh-agent.sock")
  vim.env.SSH_AUTH_SOCK = sock

  local check = vim.system({ "ssh-add", "-l" }, { env = { SSH_AUTH_SOCK = sock } }):wait()
  if check.code == 2 then
    pcall(os.remove, sock)
    vim.system({ "ssh-agent", "-a", sock }, { stdin = false }):wait()
  end
end

local function key_fingerprint(key_path)
  local pub = vim.uv.fs_stat(key_path .. ".pub") and (key_path .. ".pub") or key_path
  local res = vim.system({ "ssh-keygen", "-lf", pub }, { text = true }):wait()
  if res.code == 0 and res.stdout then
    return res.stdout:match("(SHA256:%S+)")
  end
  return nil
end

local function add_ssh_key()
  ensure_ssh_agent()
  local sock = vim.env.SSH_AUTH_SOCK

  local key_path = vim.fn.expand("~/.ssh/id_ed25519")
  if not vim.uv.fs_stat(key_path) then
    vim.notify("SSH private key not found: " .. key_path, vim.log.levels.ERROR)
    return
  end

  local check = vim.system({ "ssh-add", "-l" }, { env = { SSH_AUTH_SOCK = sock }, text = true }):wait()
  local fp = key_fingerprint(key_path)
  if check.code == 0 and check.stdout and fp and check.stdout:find(fp, 1, true) then
    vim.notify("SSH key is already loaded in agent")
    return
  end

  local pass = vim.fn.inputsecret("Enter passphrase for " .. key_path .. ": ")
  if not pass or pass == "" then
    vim.notify("SSHAdd: cancelled")
    return
  end

  local askpass = vim.fn.stdpath("data") .. "/ssh_askpass.sh"
  if not vim.uv.fs_stat(askpass) then
    local sh = vim.fn.exepath("sh")
    if sh == "" then
      sh = "/bin/sh"
    end
    local f = io.open(askpass, "w")
    if f then
      f:write("#!" .. sh .. "\nif [ -f \"$SSH_PASS_FILE\" ]; then\n  cat \"$SSH_PASS_FILE\"\n  rm -f \"$SSH_PASS_FILE\"\nelse\n  exit 1\nfi\n")
      f:close()
      vim.uv.fs_chmod(askpass, 448)
    end
  end

  local pass_file = vim.fn.tempname()
  local pf = io.open(pass_file, "w")
  if pf then
    pf:write(pass .. "\n")
    pf:close()
    vim.uv.fs_chmod(pass_file, 384)
  end

  local res = vim.system({ "ssh-add", key_path }, {
    env = {
      SSH_AUTH_SOCK = sock,
      SSH_ASKPASS = askpass,
      SSH_ASKPASS_REQUIRE = "force",
      DISPLAY = ":0",
      SSH_PASS_FILE = pass_file,
    },
    stdin = false,
    text = true,
  }):wait()

  pcall(os.remove, pass_file)

  if res.code == 0 then
    vim.notify("Identity added: " .. key_path)
  else
    local err = vim.trim(res.stderr or "")
    vim.notify("Failed to add SSH key: " .. (err ~= "" and err or "incorrect passphrase"), vim.log.levels.ERROR)
  end
end

vim.api.nvim_create_user_command("SSHAdd", add_ssh_key, { desc = "Add SSH key to agent using cmdline input" })

local function open_fugitive()
  ensure_ssh_agent()
  local dir = require("coop.util").get_context_dir()
  local root = vim.fs.root(dir, ".git")
  if not root then
    vim.notify("Not inside a git repository", vim.log.levels.WARN)
    return
  end
  if vim.fn.exists("*FugitiveExtractGitDir") == 1 and vim.fn.exists("*FugitiveDetect") == 1 then
    local target_git = vim.fn["FugitiveExtractGitDir"](root)
    -- FugitiveDetect is a no-op if b:git_dir is already set (e.g. reused oil buffer)
    if target_git ~= "" and vim.b.git_dir ~= target_git then
      vim.b.git_dir = nil
    end
    vim.fn["FugitiveDetect"](root)
  end
  vim.cmd.Git()
end

return {
  {
    "tpope/vim-fugitive",
    cmd = {
      "G",
      "Git",
      "Gdiffsplit",
      "Gvdiffsplit",
      "Gedit",
      "Gsplit",
      "Gvsplit",
      "Gread",
      "Gwrite",
      "Ggrep",
      "Glgrep",
      "Gclog",
      "Gllog",
      "GlLog",
      "GMove",
      "GDelete",
      "GBrowse",
    },
    keys = {
      { "<leader>gg", open_fugitive, desc = "Open fugitive git panel" },
      { "<leader>gs", open_fugitive, desc = "Open fugitive git panel" },
    },
    config = function()
      ensure_ssh_agent()
    end,
    init = function()
      local fugitive_group = vim.api.nvim_create_augroup("coop_fugitive_buffer_maps", { clear = true })
      vim.api.nvim_create_autocmd("FileType", {
        group = fugitive_group,
        pattern = "fugitive",
        callback = function(ev)
          local opts = { buffer = ev.buf, remap = false, silent = true }

          vim.keymap.set("n", "<leader>p", function()
            ensure_ssh_agent()
            vim.cmd.Git("push")
          end, vim.tbl_extend("force", opts, { desc = "Git push" }))

          vim.keymap.set("n", "<leader>P", function()
            ensure_ssh_agent()
            vim.cmd.Git("pull --rebase")
          end, vim.tbl_extend("force", opts, { desc = "Git pull --rebase" }))

          vim.keymap.set(
            "n",
            "<leader>t",
            ":Git push -u origin ",
            vim.tbl_extend("force", opts, { silent = false, desc = "Git push set upstream" })
          )
        end,
      })
    end,
  },
  {
    "lewis6991/gitsigns.nvim",
    opts = {
      signs = {
        add = { text = "+" },
        change = { text = "▎" },
        delete = { text = "-" },
        topdelete = { text = "▎" },
        changedelete = { text = "▎" },
        untracked = { text = "▎" },
      },
      signs_staged = {
        add = { text = "+" },
        change = { text = "▎" },
        delete = { text = "-" },
        topdelete = { text = "▎" },
        changedelete = { text = "▎" },
      },
    },
  },
}

-- Keymaps are automatically loaded on the VeryLazy event
-- Default keymaps that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/keymaps.lua
-- Add any additional keymaps here

-- Vim strips the auto-indent from a new line if you leave insert mode without
-- typing on it. When entering insert mode on an empty line, re-indent it to the
-- level expected by the surrounding code (like VSCode / IntelliJ).
for _, key in ipairs({ "i", "a", "I", "A" }) do
  vim.keymap.set("n", key, function()
    local reindent = vim.v.count == 0
      and vim.bo.buftype == ""
      and vim.bo.modifiable
      and vim.api.nvim_get_current_line():match("^%s*$")
    return reindent and '"_cc' or key
  end, { expr = true, desc = "Insert (auto-indent empty lines)" })
end

-- Maven: runs in the background from the project root, using ./mvnw when there
-- is one. Output goes to a bottom split and the cursor stays in your file.
local function mvn(args)
  local wrapper_dir = vim.fs.root(0, "mvnw")
  local dir = wrapper_dir or vim.fs.root(0, "pom.xml")
  if not dir then
    return vim.notify("No Maven project found", vim.log.levels.WARN)
  end
  local wrapper = dir .. "/mvnw"
  local bin = vim.fn.executable(wrapper) == 1 and wrapper or "mvn"
  vim.cmd("silent! wall") -- save open files first
  Snacks.terminal.open(vim.list_extend({ bin }, args), {
    cwd = dir,
    interactive = false,
    win = { position = "bottom", height = 0.3, enter = false },
  })
end

vim.api.nvim_create_user_command("Mvn", function(o) mvn(o.fargs) end, { nargs = "+", desc = "Run Maven" })

vim.keymap.set("n", "<leader>jc", function() mvn({ "compile" }) end, { desc = "Maven: compile" })
vim.keymap.set("n", "<leader>jt", function() mvn({ "test" }) end, { desc = "Maven: test" })
vim.keymap.set("n", "<leader>jp", function() mvn({ "clean", "package" }) end, { desc = "Maven: clean package" })

-- Explorer: go back to the project folder (e.g. after pressing Backspace by mistake)
local function explorer_home()
  local explorer = Snacks.picker.get({ source = "explorer" })[1]
  if not explorer then
    return Snacks.explorer({ cwd = LazyVim.root() })
  end
  local root = LazyVim.root({ buf = vim.api.nvim_win_get_buf(explorer.main) })
  explorer:set_cwd(root)
  explorer:find()
  explorer:focus("list")
end

vim.keymap.set("n", "<leader>h", explorer_home, { desc = "Explorer: back to project folder" })
vim.keymap.set("n", "<leader>H", function() Snacks.dashboard() end, { desc = "Start screen" })

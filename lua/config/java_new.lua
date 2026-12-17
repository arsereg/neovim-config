-- Creates Java types with the right package, e.g. for
-- src/main/java/com/example/Foo.java:  package com.example;  public class Foo
--   <leader>jn  asks for the kind and name, then creates the file
--   Any empty .java file you open (e.g. made in the explorer) is filled in too

local KINDS = { "class", "interface", "enum", "record", "@interface" }

-- "/p/src/main/java/com/example" -> "/p/src/main/java", "com.example"
local function split_source_dir(dir)
  local root, rest = (dir .. "/"):match("^(.*/src/[^/]+/java)/(.*)$")
  if root then
    return root, (rest:gsub("/+$", ""):gsub("/", "."))
  end
end

local function is_identifier(s)
  return s:match("^[%a_$][%w_$]*$") ~= nil
end

local function fill(buf, kind)
  local path = vim.api.nvim_buf_get_name(buf)
  local name = vim.fn.fnamemodify(path, ":t:r")
  if not is_identifier(name) then -- also skips package-info and module-info
    return
  end
  local _, pkg = split_source_dir(vim.fs.dirname(path))
  local lines = {}
  if pkg and pkg ~= "" then
    vim.list_extend(lines, { "package " .. pkg .. ";", "" })
  end
  local params = kind == "record" and "()" or ""
  vim.list_extend(lines, { ("public %s %s%s {"):format(kind, name, params), "", "}" })
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  if vim.api.nvim_get_current_buf() == buf then
    vim.api.nvim_win_set_cursor(0, { #lines - 1, 0 })
  end
end

local function is_empty(buf)
  return vim.api.nvim_buf_line_count(buf) == 1 and vim.api.nvim_buf_get_lines(buf, 0, 1, false)[1] == ""
end

vim.api.nvim_create_autocmd({ "BufNewFile", "BufReadPost" }, {
  group = vim.api.nvim_create_augroup("java_new", { clear = true }),
  pattern = "*.java",
  callback = function(ev)
    if vim.bo[ev.buf].buftype == "" and vim.bo[ev.buf].modifiable and is_empty(ev.buf) then
      fill(ev.buf, "class")
    end
  end,
})

-- The file explorer, if the cursor is in it
local function focused_explorer()
  local explorer = Snacks.picker.get({ source = "explorer" })[1]
  return explorer and explorer:is_focused() and explorer or nil
end

-- Where to create the file: in the package selected in the explorer, next to
-- the current file, or in the project's main package
local function target(explorer)
  local dir = explorer and explorer:dir() or vim.fs.dirname(vim.api.nvim_buf_get_name(0))
  local root, pkg = split_source_dir(dir)
  if root then
    return root, pkg
  end
  local project = vim.fs.root(0, { "pom.xml", "build.gradle", "build.gradle.kts" })
  if not project then
    return
  end
  root = project .. "/src/main/java"
  local first = vim.fs.find(function(n)
    return n:match("%.java$") ~= nil
  end, { path = root, type = "file", limit = 1 })[1]
  if first then
    _, pkg = split_source_dir(vim.fs.dirname(first))
  end
  return root, pkg or ""
end

local function new_type()
  local explorer = focused_explorer()
  local root, pkg = target(explorer)
  if not root then
    return vim.notify("No Maven or Gradle project found", vim.log.levels.WARN)
  end
  vim.ui.select(KINDS, { prompt = "New Java type" }, function(kind)
    if not kind then
      return
    end
    local default = pkg ~= "" and pkg .. "." or ""
    vim.ui.input({ prompt = "New " .. kind .. ": ", default = default }, function(input)
      input = vim.trim(input or ""):gsub("%.java$", "")
      if input == "" or input == default then
        return
      end
      for _, part in ipairs(vim.split(input, ".", { plain = true })) do
        if not is_identifier(part) then
          return vim.notify("Not a valid Java name: " .. input, vim.log.levels.ERROR)
        end
      end
      local path = root .. "/" .. input:gsub("%.", "/") .. ".java"
      if explorer and vim.api.nvim_win_is_valid(explorer.main) then
        vim.api.nvim_set_current_win(explorer.main) -- open it in the editor, not the sidebar
      end
      if vim.uv.fs_stat(path) then
        vim.notify("Already exists, opening it", vim.log.levels.WARN)
        return vim.cmd.edit(vim.fn.fnameescape(path))
      end
      vim.fn.mkdir(vim.fs.dirname(path), "p")
      vim.cmd.edit(vim.fn.fnameescape(path))
      fill(0, kind)
      vim.cmd.write() -- so jdtls picks it up
    end)
  end)
end

vim.keymap.set("n", "<leader>jn", new_type, { desc = "Java: new class/interface/..." })

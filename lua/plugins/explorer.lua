-- Explorer: show folders that only contain one folder as a single line, like
-- IntelliJ and VS Code:  com.example.demo  (or a/b/c outside Java sources).
-- snacks.nvim can't do this yet: https://github.com/folke/snacks.nvim/pull/2907

-- Java packages stay separate from their source folder (src/main/java)
local function is_source_root(path)
  return path:match("/src/[^/]+/java$") ~= nil or path:match("/src/[^/]+/kotlin$") ~= nil
end

local function in_source_root(path)
  return path:match("/src/[^/]+/java/") ~= nil or path:match("/src/[^/]+/kotlin/") ~= nil
end

-- The only visible entry of a folder, if that entry is itself a folder
local function only_subdir(dir, is_visible)
  local Tree = require("snacks.explorer.tree")
  local found
  for name, type in vim.fs.dir(dir) do
    local path = dir .. "/" .. name
    local node = Tree:node(path)
    if is_visible({ path = path, hidden = name:sub(1, 1) == ".", ignored = node and node.ignored }) then
      if found or type ~= "directory" then
        return
      end
      found = path
    end
  end
  return found
end

local function join(label, path)
  return label .. (in_source_root(path) and "." or "/") .. vim.fs.basename(path)
end

local function group(items, is_visible)
  local children = {}
  for _, item in ipairs(items) do
    if item.parent then
      children[item.parent] = children[item.parent] or {}
      table.insert(children[item.parent], item)
    end
  end

  local ret = {}
  for _, item in ipairs(items) do
    local kids = children[item] or {}
    if not item.dir or not item.parent or item.type == "link" or is_source_root(item.file) then
      ret[#ret + 1] = item
    elseif item.open and #kids == 1 and kids[1].dir and kids[1].type ~= "link" then
      -- leave this folder out and put its name in front of its only subfolder
      local kid = kids[1]
      kid.label_path = join(item.label_path or vim.fs.basename(item.file), kid.file)
      kid.parent, kid.last = item.parent, item.last
    else
      -- closed folders aren't loaded yet, so look inside them on disk
      while not item.open and not is_source_root(item.file) do
        local sub = only_subdir(item.file, is_visible)
        if not sub then
          break
        end
        item.label_path = join(item.label_path or vim.fs.basename(item.file), sub)
        item.file, item.text = sub, sub
      end
      ret[#ret + 1] = item
    end
  end
  return ret
end

return {
  "folke/snacks.nvim",
  opts = {
    picker = {
      sources = {
        explorer = {
          finder = function(opts, ctx)
            local find = require("snacks.picker.source.explorer").explorer(opts, ctx)
            if not ctx.filter:is_empty() then
              return find -- searching: show the normal tree
            end
            return function(cb)
              local items = {}
              find(function(item)
                items[#items + 1] = item
              end)
              local is_visible = require("snacks.explorer.tree"):filter(opts)
              for _, item in ipairs(group(items, is_visible)) do
                cb(item)
              end
            end
          end,
          format = function(item, picker)
            local ret = Snacks.picker.format.file(item, picker)
            if item.label_path then
              for _, chunk in ipairs(ret) do
                if chunk.field == "file" then
                  chunk[1] = item.label_path
                  break
                end
              end
            end
            return ret
          end,
          actions = {
            -- same as the original, but goes to the parent shown on screen
            explorer_close = function(picker, item)
              local dir = item and (item.dir and item.open and item or item.parent)
              if dir then
                require("snacks.explorer.tree"):close(dir.file)
                require("snacks.explorer.actions").update(picker, { target = dir.file, refresh = true })
              end
            end,
          },
        },
      },
    },
  },
}

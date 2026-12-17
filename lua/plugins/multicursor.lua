return {
  -- frees <leader>n (notification history) for multicursor
  { "folke/snacks.nvim", keys = { { "<leader>n", false } } },

  {
    "jake-stewart/multicursor.nvim",
    branch = "1.0",
    keys = {
      { "<leader>A", function() require("multicursor-nvim").matchAllAddCursors() end, mode = { "n", "x" }, desc = "Cursors on all matches" },
      { "<leader>n", function() require("multicursor-nvim").matchAddCursor(1) end, mode = { "n", "x" }, desc = "Cursor on next match" },
    },
    config = function()
      local mc = require("multicursor-nvim")
      mc.setup()
      -- Esc goes back to one cursor
      mc.addKeymapLayer(function(set)
        set("n", "<esc>", mc.clearCursors)
      end)
    end,
  },
}

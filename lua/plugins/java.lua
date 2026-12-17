return {
  -- conflicts with nvim-java
  { "mfussenegger/nvim-jdtls", enabled = false },

  {
    "nvim-java/nvim-java",
    lazy = false,
    config = function()
      require("java").setup({
        -- use the SDKMAN JDK instead of downloading another one
        jdk = { path = vim.fn.expand("~/.sdkman/candidates/java/25.0.3-tem"), auto_install = false },
      })
      vim.lsp.enable("jdtls")
    end,
    keys = {
      { "<leader>jr", "<cmd>JavaRunnerRunMain<cr>", ft = "java", desc = "Java: run main" },
      { "<leader>js", "<cmd>JavaRunnerStopMain<cr>", ft = "java", desc = "Java: stop" },
      { "<leader>jl", "<cmd>JavaRunnerToggleLogs<cr>", ft = "java", desc = "Java: toggle logs" },
    },
  },

  -- nvim-dap has no setup(); without this, lazy.nvim tries to call it and errors
  { "mfussenegger/nvim-dap", config = function() end },

  -- Generates into Neovim's current directory
  {
    "jkeresman01/spring-initializr.nvim",
    dependencies = {
      "nvim-lua/plenary.nvim",
      "MunifTanjim/nui.nvim",
      "nvim-telescope/telescope.nvim",
    },
    cmd = { "SpringInitializr", "SpringGenerateProject" },
    keys = {
      { "<leader>ji", "<cmd>SpringInitializr<cr>", desc = "Spring Initializr" },
    },
    config = function()
      require("spring-initializr").setup()
    end,
  },
}

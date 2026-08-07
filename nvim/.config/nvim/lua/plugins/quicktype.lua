return {
  "midoBB/nvim-quicktype",
  cmd = "QuickType",
  -- Lazy-load the plugin only on relevant filetypes
  ft = {
    "typescript", "python", "java", "go", "rust", "cs",
    "swift", "elixir", "kotlin", "typescriptreact", "dart"
  },
  keys = {
    -- Map it to a handy keybinding like <leader>cj (Code Json)
    { "<leader>cj", "<cmd>QuickType<CR>", desc = "Paste JSON as Code" },
  },
  config = function()
    require("nvim-quicktype").setup({
      global = {
        cmd = "quicktype",
        src_lang = "json",
      }
    })
  end,
}

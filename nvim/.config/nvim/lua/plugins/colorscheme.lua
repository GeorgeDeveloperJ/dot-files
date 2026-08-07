return {
  -- Configure Tokyonight colorscheme
  {
    "folke/tokyonight.nvim",
    lazy = false,
    priority = 1000,
    opts = {
      -- Style is controlled by the explicit variant name 'tokyonight-storm' below.
      -- Setting it here would be redundant and confusing.
      transparent = true,
      styles = {
        -- Match sidebars and floats to the opaque main background.
        -- Using 'transparent' here causes a jarring mismatch when terminal
        -- bg differs from the tokyonight-storm background color.
        sidebars = "dark",
        floats = "dark",
      },
    },
  },

  -- Set Tokyonight as the active LazyVim colorscheme
  {
    "LazyVim/LazyVim",
    opts = {
      colorscheme = "tokyonight-storm",
    },
  },
}

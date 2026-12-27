-- Catppuccin Macchiato, same palette as Ghostty, starship and sketchybar.
return {
  {
    "catppuccin/nvim",
    name = "catppuccin",
    opts = {
      flavour = "macchiato",
      integrations = { blink_cmp = true, snacks = true, which_key = true },
    },
  },
  { "LazyVim/LazyVim", opts = { colorscheme = "catppuccin" } },
}

return {
    "nvzone/showkeys",
    event = "VeryLazy",
    opts = { position = "bottom-right", maxkeys = 6, timeout = 2 },
    config = function(_, opts)
        require("showkeys").setup(opts)
        require("showkeys").open()
    end,
}

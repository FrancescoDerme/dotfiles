return {
    "stevearc/conform.nvim",
    event = { "BufReadPre", "BufNewFile" },
    config = function()
        local conform = require("conform")

        local format_opts = { lsp_format = "fallback", async = false, timeout_ms = 1000 }

        conform.setup({
            formatters_by_ft = {
                cpp = { "clang-format" },
                cmake = { "cmake_format" },
                python = { "ruff_organize_imports", "ruff_format" },
                lua = { "stylua" },
                markdown = { "rumdl" },
            },
            -- clang-format, stylua and rumdl read their style from ~/.clang-format, ~/.stylua.toml
            -- and ~/.config/rumdl/rumdl.toml (the clang-format, stylua and rumdl packages in the
            -- dotfiles). rumdl replaces Prettier, which reprints the whole file: it padded every
            -- table column and re-indented hand-written lists

            format_on_save = format_opts,
        })

        vim.keymap.set({ "n", "v" }, "<leader>p", function()
            conform.format(format_opts)
        end, { desc = "Format" })
    end,
}

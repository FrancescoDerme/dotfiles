return {
    "nvim-neo-tree/neo-tree.nvim",
    -- Not lazy-loaded: neo-tree tracks the windows you visit from startup (to open files
    -- in the last one), and when loaded on :Neotree the first file went to the wrong window
    lazy = false,
    dependencies = {
        "nvim-lua/plenary.nvim",
        "MunifTanjim/nui.nvim",
        "nvim-mini/mini.icons",
        -- Set up in config below, it only hooks into neo-tree if neo-tree is already loaded
        "antosha417/nvim-lsp-file-operations",
    },
    config = function()
        require("neo-tree").setup({
            -- Directories first, then files grouped by extension, alphabetical within each group
            -- (files without an extension, like Makefile, come before the others)
            sort_function = function(a, b)
                if a.type ~= b.type then
                    return a.type < b.type
                end
                local a_ext, b_ext = (a.ext or ""):lower(), (b.ext or ""):lower()
                if a_ext ~= b_ext then
                    return a_ext < b_ext
                end
                return a.path < b.path
            end,

            filesystem = {
                -- With this enabled, Neotree would fight against Oil when opening a directory
                hijack_netrw_behavior = "disabled",

                filtered_items = {
                    -- Avoid hiding gitignored files.
                    hide_gitignored = false,
                },

                -- Add custom components
                components = {
                    name = function(config, node, state)
                        -- Call the original name component
                        local fc = require("neo-tree.sources.filesystem.components")
                        local result = fc.name(config, node, state)

                        -- Avoid greying-out gitignored files (asking the original git_status,
                        -- since the one below says nothing for ~/cp's).
                        local git = require("neo-tree.sources.common.components").git_status({}, node, state)
                        if git and git.highlight == "NeoTreeGitIgnored" then
                            result.highlight = node.type == "directory" and "NeoTreeDirectoryName" or "NeoTreeFileName"
                        end

                        -- Modify the message "x hidden items"
                        -- Check if this is a message node and if it contains the word "hidden"
                        if node.type == "message" and result.text and result.text:match("hidden") then
                            -- Extract the number from the default string
                            local count = result.text:match("(%d+)")

                            if count then
                                -- Handle singular/plural
                                local item_word = tonumber(count) == 1 and "item" or "items"

                                -- Modify the text
                                result.text = string.format("%s hidden %s,\nH to show", count, item_word)
                            end
                        end

                        return result
                    end,

                    -- No gitignored mark inside ~/cp: its contests and problems are ignored on
                    -- purpose, so the mark would sit on every problem and say nothing.
                    git_status = function(config, node, state)
                        local result = require("neo-tree.sources.common.components").git_status(config, node, state)
                        local cp = vim.fn.expand("~/cp")
                        if
                            result.highlight == "NeoTreeGitIgnored"
                            and (node.path == cp or vim.startswith(node.path, cp .. "/"))
                        then
                            return {}
                        end
                        return result
                    end,
                },
            },
            event_handlers = {
                {
                    event = "neo_tree_buffer_enter",
                    handler = function()
                        -- Like :setlocal, so the global value is left alone
                        vim.wo[0][0].relativenumber = true
                    end,
                },
            },
        })

        -- Tell the LSP about files renamed/moved/created/deleted from neo-tree
        require("lsp-file-operations").setup()
    end,
}

-- Neotree
vim.keymap.set("n", "<leader>e", "<cmd>Neotree filesystem toggle left<CR>", { desc = "File tree" })

-- Telescope
vim.keymap.set("n", "<leader>fd", "<cmd>Telescope live_grep<CR>", { desc = "Text in directory" })
-- Entries for current_buffer_fuzzy_find, syntax highlighted like telescope's own. Telescope
-- highlights every character separately, which takes seconds to draw on buffers with long
-- highlighted lines (e.g. markdown notes), this highlights each run of same-colored characters
local function buffer_lines_entry_maker(bufnr)
    local make_entry = require("telescope.make_entry")
    local displayer = require("telescope.pickers.entry_display").create({
        separator = " │ ",
        items = { { width = 5 }, { remaining = true } },
    })

    -- Highlight group of each character (0-based column) of each line, later captures winning
    local char_hls = {}
    local lang = vim.treesitter.language.get_lang(vim.bo[bufnr].filetype)
    local ok, parser = pcall(vim.treesitter.get_parser, bufnr, lang)
    local query = ok and parser and vim.treesitter.query.get(parser:lang(), "highlights")
    if query then
        local lines = vim.api.nvim_buf_get_lines(bufnr, 0, -1, false)
        for id, node in query:iter_captures(parser:parse()[1]:root(), bufnr, 0, -1) do
            local hl = "@" .. query.captures[id]
            local row1, col1, row2, col2 = node:range()
            for row = row1, row2 do
                local line = lines[row + 1] or ""
                local line_hls = char_hls[row + 1] or {}
                char_hls[row + 1] = line_hls
                local first = row == row1 and col1 or 0
                local last = row == row2 and math.min(col2, #line) or #line
                for col = first, last - 1 do
                    line_hls[col] = hl
                end
            end
        end
    end

    local function line_highlights(lnum, text)
        local line_hls = char_hls[lnum]
        if not line_hls then
            return {}
        end
        local runs = {}
        local col = 0
        while col < #text do
            local hl = line_hls[col]
            local stop = col + 1
            while stop < #text and line_hls[stop] == hl do
                stop = stop + 1
            end
            if hl then
                table.insert(runs, { { col, stop }, hl })
            end
            col = stop
        end
        return runs
    end

    local function make_display(entry)
        return displayer({
            { entry.lnum, "TelescopeResultsSpecialComment" },
            {
                entry.text,
                function()
                    return line_highlights(entry.lnum, entry.text)
                end,
            },
        })
    end

    return function(line)
        return make_entry.set_default_entry_mt({
            ordinal = line.text,
            display = make_display,
            filename = line.filename,
            lnum = line.lnum,
            text = line.text,
        }, {})
    end
end

vim.keymap.set("n", "<leader>fb", function()
    -- Exact matching, fuzzy would match letters scattered across different words
    require("telescope.builtin").current_buffer_fuzzy_find({
        sorter = require("telescope").extensions.fzf.native_fzf_sorter({ fuzzy = false, case_mode = "smart_case" }),
        entry_maker = buffer_lines_entry_maker(vim.api.nvim_get_current_buf()),
    })
end, { desc = "Text in buffer" })
vim.keymap.set("n", "<leader>ff", "<cmd>Telescope find_files<CR>", { desc = "File in directory" })

-- Oil
vim.keymap.set("n", "<leader>o", "<cmd>Oil<CR>", { desc = "Oil" })

-- LSP
local lsp_mappings = {
    { mode = "n", key = "<leader>lg", func = vim.lsp.buf.declaration, desc = "Go to declaration" },
    { mode = "n", key = "<leader>lf", func = "<cmd>Telescope lsp_definitions<CR>", desc = "Show definitions" },
    { mode = "n", key = "<leader>li", func = "<cmd>Telescope lsp_implementations<CR>", desc = "Show implementations" },
    {
        mode = "n",
        key = "<leader>lt",
        func = "<cmd>Telescope lsp_type_definitions<CR>",
        desc = "Show type definitions",
    },
    { mode = { "n", "v" }, key = "<leader>la", func = vim.lsp.buf.code_action, desc = "See code actions" },
    { mode = "n", key = "<leader>lr", func = vim.lsp.buf.rename, desc = "Smart rename" },
    {
        mode = "n",
        key = "<leader>lD",
        func = "<cmd>Telescope diagnostics bufnr=0<CR>",
        desc = "Show buffer diagnostics",
    },
    { mode = "n", key = "<leader>ld", func = vim.diagnostic.open_float, desc = "Show line diagnostics" },
    {
        mode = "n",
        key = "[e",
        func = function()
            vim.diagnostic.jump({ count = -1, severity = vim.diagnostic.severity.ERROR, float = true })
        end,
        desc = "Error",
    },
    {
        mode = "n",
        key = "]e",
        func = function()
            vim.diagnostic.jump({ count = 1, severity = vim.diagnostic.severity.ERROR, float = true })
        end,
        desc = "Error",
    },
    {
        mode = "n",
        key = "[w",
        func = function()
            vim.diagnostic.jump({ count = -1, severity = vim.diagnostic.severity.WARN, float = true })
        end,
        desc = "Warning",
    },
    {
        mode = "n",
        key = "]w",
        func = function()
            vim.diagnostic.jump({ count = 1, severity = vim.diagnostic.severity.WARN, float = true })
        end,
        desc = "Warning",
    },
}

local lsp_group = vim.api.nvim_create_augroup("UserLspConfig", { clear = true })

vim.api.nvim_create_autocmd("LspAttach", {
    group = lsp_group,
    callback = function(ev)
        for _, map in ipairs(lsp_mappings) do
            vim.keymap.set(map.mode, map.key, map.func, { buffer = ev.buf, desc = map.desc })
        end
    end,
})

vim.api.nvim_create_autocmd("LspDetach", {
    group = lsp_group,
    callback = function(ev)
        -- Keep the keymaps while another client is still attached (e.g. texlab and ltex_plus)
        local others = vim.iter(vim.lsp.get_clients({ bufnr = ev.buf })):any(function(client)
            return client.id ~= ev.data.client_id
        end)
        if others then
            return
        end

        for _, map in ipairs(lsp_mappings) do
            pcall(vim.keymap.del, map.mode, map.key, { buffer = ev.buf })
        end
    end,
})

local servers = { "clangd", "neocmakelsp", "lua_ls", "texlab", "ltex_plus", "pyright", "ruff" }

vim.keymap.set("n", "<leader>ls", function()
    -- The server configs only exist once lspconfig has loaded, which a buffer
    -- without a file (like the one at startup) never triggers
    require("lazy").load({ plugins = { "nvim-lspconfig" } })

    -- Toggle the global enable state (do not infer it from attached clients,
    -- which keep being listed for a few seconds while they shut down)
    local enable = not vim.iter(servers):any(vim.lsp.is_enabled)
    vim.lsp.enable(servers, enable)

    if not enable then
        vim.notify("LSP disabled", vim.log.levels.INFO, { title = "LSP system" })
        return
    end

    local filetype = vim.bo.filetype
    local available = vim.iter(servers):any(function(name)
        local filetypes = vim.lsp.config[name].filetypes
        return filetypes == nil or vim.list_contains(filetypes, filetype)
    end)

    if available then
        vim.notify("LSP enabled", vim.log.levels.INFO, { title = "LSP system" })
    else
        vim.notify("No LSP available for this filetype", vim.log.levels.WARN, { title = "LSP system" })
    end
end, { desc = "Toggle LSP" })

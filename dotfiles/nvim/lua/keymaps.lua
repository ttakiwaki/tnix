-- ==========================================================================
-- 4. KEYMAPS
-- ==========================================================================
vim.keymap.set("n", "<leader>ff", "<cmd>Pick files<CR>", { desc = "Find Files" })
vim.keymap.set("n", "<leader>fg", "<cmd>Pick grep_live<CR>", { desc = "Live Grep" })
vim.keymap.set("n", "<leader>fb", "<cmd>Pick buffers<CR>", { desc = "Find Buffers" })
vim.keymap.set("n", "<leader>e", function() require("mini.files").open() end, { desc = "File Explorer" })
vim.keymap.set("n", "<leader>tt", "<cmd>ToggleTerm<CR>", { desc = "Toggle Terminal" })

-- Discord Rich Presence (cord.nvim) — off by default, toggle with <leader>td
local cord_initialized = false
local cord_enabled = false
vim.keymap.set("n", "<leader>td", function()
    if not cord_initialized then
        require("cord").setup({
            display = {
                theme = "atom",
                flavor = "accent",
            },
        })
        cord_initialized = true
        cord_enabled = true
        vim.notify("Discord Rich Presence: ON", vim.log.levels.INFO)
        return
    end
    vim.cmd("Cord toggle")
    cord_enabled = not cord_enabled
    vim.notify("Discord Rich Presence: " .. (cord_enabled and "ON" or "OFF"), vim.log.levels.INFO)
end, { desc = "Toggle Discord Presence" })
vim.keymap.set("n", "<leader>rp", function()
    vim.cmd("write")
    local file = vim.fn.shellescape(vim.fn.expand("%:p"))
    local venv = vim.fs.find({ ".venv", "venv" }, {
        path = vim.fn.expand("%:p:h"),
        upward = true,
        type = "directory",
    })[1] or vim.env.VIRTUAL_ENV
    local cmd = "python3 " .. file
    if venv and vim.fn.filereadable(venv .. "/bin/activate") == 1 then
        cmd = "source " .. vim.fn.shellescape(venv .. "/bin/activate") .. " && " .. cmd
    end
    require("toggleterm").exec(cmd, 1, nil, nil, "float", nil, false)
end, { desc = "Run Python File" })

vim.keymap.set("n", "<leader>rg", function()
    vim.cmd("write")
    local dir = vim.fn.expand("%:p:h")
    local cmd = "cd " .. vim.fn.shellescape(dir) .. " && go run ."
    require("toggleterm").exec(cmd, 1, nil, nil, "float", nil, false)
end, { desc = "Run Go Package" })

vim.keymap.set("n", "<leader>ro", function()
    vim.cmd("write")
    vim.ui.open(vim.fn.expand("%:p"))
end, { desc = "Open File in Browser" })

-- LSP shortcuts
vim.keymap.set("n", "gd", vim.lsp.buf.definition, { desc = "Go to Definition" })
local function show_hover()
    vim.lsp.buf.hover({ silent = true, border = "rounded", focusable = false })
end
vim.keymap.set("n", "K", show_hover, { desc = "Hover Docs" })
vim.keymap.set("n", "<leader>ca", vim.lsp.buf.code_action, { desc = "Code Action" })

-- Show the LSP hover docs (signature + docs) automatically when resting on a symbol
vim.api.nvim_create_autocmd("CursorHold", {
    group = vim.api.nvim_create_augroup("LspHoverDocs", { clear = true }),
    callback = function()
        if vim.bo.buftype ~= "" or vim.fn.expand("<cword>") == "" then
            return
        end
        local bufnr = vim.api.nvim_get_current_buf()
        for _, client in ipairs(vim.lsp.get_clients({ bufnr = bufnr })) do
            if client.server_capabilities.hoverProvider then
                show_hover()
                return
            end
        end
    end,
})

-- LSP hover floats are markdown with conceallevel=2, but concealcursor="" keeps
-- the cursor line (the opening ```lang fence) visible. Conceal it too so only
-- the rendered signature/docs show.
vim.api.nvim_create_autocmd("FileType", {
    group = "LspHoverDocs",
    pattern = "markdown",
    callback = function(args)
        for _, win in ipairs(vim.fn.win_findbuf(args.buf)) do
            if vim.api.nvim_win_get_config(win).relative ~= "" and vim.w[win].lsp_floating_bufnr then
                vim.wo[win].concealcursor = "nvic"
            end
        end
    end,
})
vim.keymap.set("n", "<leader>cr", vim.lsp.buf.rename, { desc = "Rename Symbol" })
vim.keymap.set("n", "<leader>cd", vim.diagnostic.open_float, { desc = "Line Diagnostics" })
vim.keymap.set({ "n", "v" }, "<leader>cf", function()
    require("conform").format({ async = true, lsp_format = "fallback" })
end, { desc = "Format Buffer" })

-- Home-row habits
vim.keymap.set("i", "jk", "<Esc>", { desc = "Exit insert mode with jk" })

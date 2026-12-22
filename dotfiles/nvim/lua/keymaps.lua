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
    local file = vim.fn.expand("%:p")
    local file_dir = file ~= "" and vim.fs.dirname(file) or vim.uv.cwd()
    local root = vim.fs.root(file_dir, "go.mod")
        or vim.fs.root(file_dir, ".git")
        or file_dir

    local skipped = { vendor = true, [".git"] = true, bin = true }
    local candidates = {}
    for _, path in ipairs(vim.fs.find("main.go", { path = root, type = "file", limit = math.huge })) do
        local rel = path:sub(#root + 2)
        local skip = false
        for seg in rel:gmatch("[^/]+") do
            if skipped[seg] then
                skip = true
                break
            end
        end
        if not skip then
            table.insert(candidates, path)
        end
    end

    if #candidates == 0 then
        vim.notify("No main.go found under " .. root, vim.log.levels.ERROR)
        return
    end

    local chosen
    for _, path in ipairs(candidates) do
        if vim.fs.dirname(path) == file_dir then
            chosen = path
            break
        end
    end
    if not chosen then
        for _, path in ipairs(candidates) do
            if path == root .. "/main.go" then
                chosen = path
                break
            end
        end
    end
    if not chosen and #candidates == 1 then
        chosen = candidates[1]
    end

    local function build(main_path)
        local main_dir = vim.fs.dirname(main_path)
        local bin_dir = root .. "/bin"
        local out = bin_dir .. "/" .. vim.fs.basename(root)
        vim.fn.mkdir(bin_dir, "p")
        local cmd = "cd "
            .. vim.fn.shellescape(main_dir)
            .. " && go build -o "
            .. vim.fn.shellescape(out)
            .. " ."
        require("toggleterm").exec(cmd, 1, nil, nil, "float", nil, false)
    end

    if chosen then
        build(chosen)
    else
        local items = {}
        for _, path in ipairs(candidates) do
            table.insert(items, {
                label = path:sub(#root + 2),
                path = path,
            })
        end
        vim.ui.select(items, {
            prompt = "Select main.go to build",
            format_item = function(item)
                return item.label
            end,
        }, function(item)
            if item then
                build(item.path)
            end
        end)
    end
end, { desc = "Build Go Binary" })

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

-- LSP hover floats are markdown with conceallevel=2, but concealcursor="" keeps
-- the cursor line (the opening ```lang fence) visible. Conceal it too so only
-- the rendered signature/docs show.
vim.api.nvim_create_autocmd("FileType", {
    group = vim.api.nvim_create_augroup("LspHoverDocs", { clear = true }),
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

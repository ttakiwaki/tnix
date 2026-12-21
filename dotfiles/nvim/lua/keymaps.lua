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

-- Show LSP hover docs only when the mouse rests on a symbol
local hover_group = vim.api.nvim_create_augroup("LspHoverDocs", { clear = true })
local hover_timer = vim.uv.new_timer()
local hover_win
local hover_pending = false
local hover_seq = 0
local last_mouse_key

local function close_mouse_hover()
    hover_seq = hover_seq + 1
    hover_pending = false
    if hover_win and vim.api.nvim_win_is_valid(hover_win) then
        pcall(vim.api.nvim_win_close, hover_win, true)
    end
    hover_win = nil
end

local function word_bounds(line, col0)
    local function is_word(i)
        local c = line:sub(i + 1, i + 1)
        return c ~= "" and c:match("[%w_]") ~= nil
    end
    if col0 < 0 or not is_word(col0) then
        return nil
    end
    local s, e = col0, col0
    while s > 0 and is_word(s - 1) do
        s = s - 1
    end
    while e + 1 < #line and is_word(e + 1) do
        e = e + 1
    end
    return s, e
end

local function show_mouse_hover(target)
    local win, lnum, col, start0 = target.win, target.lnum, target.col, target.start0
    local bufnr = vim.api.nvim_win_get_buf(win)
    local clients = vim.lsp.get_clients({ bufnr = bufnr, method = "textDocument/hover" })
    if #clients == 0 then
        hover_pending = false
        return
    end

    hover_pending = true
    local my_seq = hover_seq
    vim.lsp.buf_request_all(bufnr, "textDocument/hover", function(client, buf)
        local line_text = vim.api.nvim_buf_get_lines(buf, lnum - 1, lnum, false)[1] or ""
        local byte_col0 = math.min(math.max(start0, 0), #line_text)
        local character = vim.str_utfindex(line_text, client.offset_encoding or "utf-16", byte_col0, true)
        return {
            textDocument = vim.lsp.util.make_text_document_params(buf),
            position = { line = lnum - 1, character = character },
        }
    end, function(results)
        if my_seq ~= hover_seq then
            return
        end
        hover_pending = false

        local contents, count = {}, 0
        for client_id, resp in pairs(results) do
            local result = resp.result
            if result and result.contents then
                local lines = vim.lsp.util.convert_input_to_markdown_lines(result.contents)
                if lines and #lines > 0 then
                    count = count + 1
                    if count > 1 then
                        local client = vim.lsp.get_client_by_id(client_id)
                        table.insert(contents, "---")
                        table.insert(contents, "# " .. (client and client.name or tostring(client_id)))
                    end
                    vim.list_extend(contents, lines)
                end
            end
        end
        if count == 0 or vim.api.nvim_win_get_buf(win) ~= bufnr then
            return
        end

        local _, win_id = vim.lsp.util.open_floating_preview(contents, "markdown", {
            border = "rounded",
            focusable = false,
            focus_id = "textDocument/hover",
            relative = "mouse",
        })
        hover_win = win_id
    end)
end

vim.keymap.set("n", "<MouseMove>", function()
    local pos = vim.fn.getmousepos()
    local key, start0

    if pos.winid ~= 0 and pos.line > 0 and pos.winid == vim.api.nvim_get_current_win() then
        local buf = vim.api.nvim_win_get_buf(pos.winid)
        if vim.bo[buf].buftype == "" and vim.api.nvim_buf_is_loaded(buf) then
            local line_text = vim.api.nvim_buf_get_lines(buf, pos.line - 1, pos.line, false)[1] or ""
            local s = word_bounds(line_text, pos.column - 1)
            if s then
                start0 = s
                key = string.format("%d:%d:%d", pos.winid, pos.line, s)
            end
        end
    end

    if key == last_mouse_key then
        if hover_pending or hover_timer:is_active() or (hover_win and vim.api.nvim_win_is_valid(hover_win)) then
            return
        end
    end

    last_mouse_key = key
    hover_timer:stop()
    close_mouse_hover()
    if not key then
        return
    end

    local target = { win = pos.winid, lnum = pos.line, col = pos.column, start0 = start0 }
    hover_timer:start(300, 0, vim.schedule_wrap(function()
        local cur = vim.fn.getmousepos()
        if
            cur.winid ~= target.win
            or cur.line ~= target.lnum
            or cur.column ~= target.col
            or vim.api.nvim_get_mode().mode ~= "n"
            or not vim.api.nvim_win_is_valid(target.win)
            or target.win ~= vim.api.nvim_get_current_win()
        then
            return
        end
        show_mouse_hover(target)
    end))
end, { desc = "Hover docs on mouse rest" })

vim.api.nvim_create_autocmd("InsertEnter", {
    group = hover_group,
    callback = function()
        hover_timer:stop()
        last_mouse_key = nil
        close_mouse_hover()
    end,
})

-- LSP hover floats are markdown with conceallevel=2, but concealcursor="" keeps
-- the cursor line (the opening ```lang fence) visible. Conceal it too so only
-- the rendered signature/docs show.
vim.api.nvim_create_autocmd("FileType", {
    group = hover_group,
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

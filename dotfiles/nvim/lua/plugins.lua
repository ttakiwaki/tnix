-- ==========================================================================
-- 3. PLUGINS (Built-in vim.pack in Neovim 0.12+)
-- ==========================================================================
vim.g.cord_defer_startup = true -- Keep Discord Rich Presence off until toggled on

vim.api.nvim_create_autocmd("PackChanged", {
    callback = function(ev)
        local name, kind = ev.data.spec.name, ev.data.kind
        if name == "cord.nvim" and (kind == "install" or kind == "update") then
            if not ev.data.active then
                vim.cmd.packadd("cord.nvim")
            end
            pcall(vim.cmd, "Cord update")
        end
    end,
})

vim.pack.add({
    "https://github.com/nvim-mini/mini.nvim",
    "https://github.com/nvim-treesitter/nvim-treesitter",
    "https://github.com/neovim/nvim-lspconfig",
    "https://github.com/akinsho/toggleterm.nvim",
    "https://github.com/stevearc/conform.nvim",
    "https://github.com/folke/snacks.nvim",
    "https://github.com/vyfor/cord.nvim",
    { src = "https://github.com/saghen/blink.cmp", version = vim.version.range("*") },
})

-- Icons & UI Polish
require("mini.icons").setup()

-- Markdown editing ergonomics
vim.api.nvim_create_autocmd("FileType", {
    pattern = "markdown",
    callback = function()
        vim.opt_local.wrap = true
        vim.opt_local.linebreak = true
    end,
})
local statusline = require("mini.statusline")
statusline.setup({
    use_icons = true,
    content = {
        active = function()
            local mode, mode_hl = statusline.section_mode({ trunc_width = 120 })
            local git           = statusline.section_git({ trunc_width = 40 })
            local diff          = statusline.section_diff({ trunc_width = 75 })
            local diagnostics   = statusline.section_diagnostics({ trunc_width = 75 })
            local filename      = statusline.section_filename({ trunc_width = 140 })
            local fileinfo      = statusline.section_fileinfo({ trunc_width = 120 })
            if vim.bo.fileencoding == "utf-8" and vim.bo.fileformat == "unix" then
                fileinfo = fileinfo:gsub("utf%-8%[unix%] ", "")
            end
            local location      = "%l:%c │ %p%%"

            local clients = vim.lsp.get_clients({ bufnr = 0 })
            local lsp = ""
            if #clients > 0 then
                local aliases = {
                    emmet_language_server = "emmet",
                    tailwindcss = "tailwind",
                    vtsls = "ts",
                    lua_ls = "lua",
                    nil_ls = "nix",
                    pyright = "py",
                    gopls = "go",
                    oxlint = "oxc",
                }
                local names = {}
                for _, c in ipairs(clients) do
                    names[#names + 1] = aliases[c.name]
                        or c.name:gsub("_language_server$", ""):gsub("_ls$", "")
                end
                table.sort(names)
                lsp = " " .. table.concat(names, " ")
            end

            return statusline.combine_groups({
                { hl = mode_hl,                  strings = { mode:upper() } },
                { hl = "MiniStatuslineDevinfo",  strings = { git, diff, diagnostics } },
                "%<",
                { hl = "MiniStatuslineFilename", strings = { filename } },
                "%=",
                { hl = "MiniStatuslineDevinfo",  strings = { lsp } },
                { hl = "MiniStatuslineFileinfo", strings = { fileinfo } },
                { hl = mode_hl,                  strings = { location } },
            })
        end,
    },
})
require("snacks").setup({
    indent = { enabled = true },
})
-- lsp_progress off: pyright sends $/progress ("pyright: (100%)") on every
-- edit/re-analysis, which mini.notify would toast on every line typed
require("mini.notify").setup({ lsp_progress = { enable = false } })
require("mini.diff").setup()
local hour = tonumber(os.date("%H"))
local greeting = (hour < 12 and "Good morning") or (hour < 18 and "Good afternoon") or "Good evening"
local welcome = string.format("%s, %s!", greeting, vim.env.USER or "user")
local pad = string.rep(" ", math.max(0, math.floor((48 - #welcome) / 2)))
local rule = string.rep("─", 48)
local starter = require("mini.starter")
starter.setup({
    header = table.concat({
        "                     │\\  ││",
        "                     ││\\ ││",
        "                     ││ \\││",
        "                     ││  \\│",
        "",
        pad .. welcome,
        rule,
    }, "\n"),
    footer = rule,
    content_hooks = {
        starter.gen_hook.adding_bullet("▸ "),
        starter.gen_hook.aligning("center", "center"),
    },
})

-- Editing Ergonomics 
require("mini.pairs").setup()    -- Auto-close (), [], {}, ""
require("mini.surround").setup() -- sa (add), sd (delete), sr (replace) surroundings
require("mini.ai").setup()       -- Better text objects: va), cin", daf (function)

-- File Explorer & Fuzzy Finder
require("mini.files").setup()
require("mini.pick").setup()

-- Keybinding Discovery Popup (replaces which-key.nvim)
local miniclue = require("mini.clue")
miniclue.setup({
    triggers = {
        { mode = "n", keys = "<Leader>" },
        { mode = "x", keys = "<Leader>" },
        { mode = "n", keys = "g" },
        { mode = "n", keys = "[" },
        { mode = "n", keys = "]" },
    },
    clues = {
        miniclue.gen_clues.builtin_completion(),
        miniclue.gen_clues.g(),
        miniclue.gen_clues.marks(),
        miniclue.gen_clues.registers(),
        miniclue.gen_clues.windows(),
        { mode = "n", keys = "<Leader>f", desc = "+Find" },
        { mode = "n", keys = "<Leader>c", desc = "+Code" },
        { mode = "n", keys = "<Leader>r", desc = "+Run" },
        { mode = "n", keys = "<Leader>t", desc = "+Toggle" },
    },
})

-- Treesitter (AST syntax highlighting & indentation for nvim-treesitter main branch)
require("nvim-treesitter").install({
    "lua", "nix", "python", "go", "typescript", "markdown", "bash",
    "html", "css", "scss", "javascript", "tsx", "json",
})

vim.api.nvim_create_autocmd("FileType", {
    callback = function(args)
        pcall(vim.treesitter.start, args.buf)
    end,
})

-- Autocomplete (replaces nvim-cmp)
require("blink.cmp").setup({
    keymap = { preset = "enter" },
    signature = {
        enabled = true,
        trigger = { enabled = false },
        window = { border = "none" },
    },
    completion = {
        menu = { border = "none" },
        documentation = {
            auto_show = true,
            window = { border = "none" },
        },
    },
})

-- Built-in LSP (Neovim 0.11+ native vim.lsp.enable)
vim.lsp.config("pyright", {
    before_init = function(_, config)
        local root = config.root_dir or vim.fn.getcwd()
        local venv_python = root .. "/.venv/bin/python"
        if vim.uv.fs_stat(venv_python) then
            config.settings = config.settings or {}
            config.settings.python = config.settings.python or {}
            config.settings.python.pythonPath = venv_python
        end
    end,
})
vim.lsp.config("vtsls", {
    settings = {
        typescript = { updateImportsOnFileMove = { enabled = "always" } },
        javascript = { updateImportsOnFileMove = { enabled = "always" } },
    },
})
vim.lsp.enable({
    "lua_ls", "nil_ls", "pyright", "gopls", "ruff", "oxlint",
    "vtsls", "html", "cssls", "jsonls", "emmet_language_server", "tailwindcss",
})

vim.diagnostic.config({
    virtual_text = { prefix = "●" },
    signs = {
        text = {
            [vim.diagnostic.severity.ERROR] = " ",
            [vim.diagnostic.severity.WARN]  = " ",
            [vim.diagnostic.severity.INFO]  = " ",
            [vim.diagnostic.severity.HINT]  = "󰌵 ",
        },
    },
})

-- Signature help when resting the cursor on a symbol (like hover in Zed/VS Code)
vim.api.nvim_create_autocmd("CursorHold", {
    group = vim.api.nvim_create_augroup("LspSignatureHover", { clear = true }),
    callback = function()
        if vim.fn.expand("<cword>") == "" then
            return
        end
        local bufnr = vim.api.nvim_get_current_buf()
        for _, client in ipairs(vim.lsp.get_clients({ bufnr = bufnr })) do
            if client.server_capabilities.signatureHelpProvider then
                -- Sources are lazy-loaded on insert; initialise the LSP source
                -- so signature help works while just hovering in normal mode.
                require("blink.cmp.sources.lib").get_provider_by_id("lsp")
                require("blink.cmp").show_signature()
                return
            end
        end
    end,
})

vim.api.nvim_create_autocmd("CursorMoved", {
    group = "LspSignatureHover",
    callback = function()
        require("blink.cmp").hide_signature()
    end,
})

-- Differentiate plain HTML from Jinja/HTMX HTML templates
vim.filetype.add({
    extension = {
        j2 = "htmldjango",
        jinja = "htmldjango",
        jinja2 = "htmldjango",
        html = function(_, bufnr)
            local lines = vim.api.nvim_buf_get_lines(bufnr, 0, 50, false)
            for _, line in ipairs(lines) do
                if line:match("{[%%{#]") then
                    return "htmldjango"
                end
            end
            return "html"
        end,
    },
})

-- Code Formatting (conform.nvim)
require("conform").setup({
    formatters_by_ft = {
        python = { "ruff_organize_imports", "ruff_format" },
        lua = { "stylua" },
        nix = { "nixfmt" },
        go = { "gofmt" },
        html = { "prettier" },
        htmldjango = { "prettier_jinja" },
        css = { "prettier" },
        scss = { "prettier" },
        less = { "prettier" },
        javascript = { "prettier" },
        javascriptreact = { "prettier" },
        typescript = { "prettier" },
        typescriptreact = { "prettier" },
        json = { "prettier" },
        yaml = { "prettier" },
        markdown = { "prettier" },
    },
    formatters = {
        prettier_jinja = {
            command = "prettier",
            args = {
                "--parser", "jinja-template",
                "--plugin", vim.fn.expand("~/.local/share/prettier-jinja/node_modules/prettier-plugin-jinja-template/lib/index.js"),
                "--stdin-filepath", "$FILENAME",
            },
        },
    },
    format_on_save = {
        timeout_ms = 2000,
        lsp_format = "fallback",
    },
})

-- Go linting (golangci-lint diagnostics on save)
require("golangci")

-- Floating / Interactive Terminal
require("toggleterm").setup({
    open_mapping = [[<C-\>]],
    direction = "float",
    float_opts = { border = "rounded" },
})

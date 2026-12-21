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

-- Go Linting (golangci-lint diagnostics on save)
local golangci_ns = vim.api.nvim_create_namespace("golangci_lint")
local golangci_jobs = {}

local function golangci_root(path)
    local found = vim.fs.find("go.mod", {
        path = vim.fn.fnamemodify(path, ":h"),
        upward = true,
        type = "file",
    })[1]
    return found and vim.fn.fnamemodify(found, ":h") or nil
end

local function golangci_abs(root, p)
    if not p or p == "" then
        return nil
    end
    if p:sub(1, 1) ~= "/" then
        p = root .. "/" .. p
    end
    p = vim.fs.normalize(p)
    return vim.uv.fs_realpath(p) or p
end

local function golangci_lint(bufnr)
    if vim.fn.executable("golangci-lint") ~= 1 then
        return
    end
    local file = vim.api.nvim_buf_get_name(bufnr)
    if file == "" then
        return
    end
    local root = golangci_root(file)
    if not root then
        return
    end
    local prev = golangci_jobs[bufnr]
    if prev then
        pcall(prev.kill, prev)
    end

    local dir = vim.fn.fnamemodify(file, ":h")
    local rel = vim.fs.relpath(root, dir)
    local pkg = (rel and rel ~= "" and rel ~= ".") and ("./" .. rel) or "."

    local job
    job = vim.system({
        "golangci-lint", "run",
        "--output.json.path=stdout",
        "--output.text.path=",
        "--issues-exit-code=0",
        pkg,
    }, { cwd = root, text = true }, function(res)
        vim.schedule(function()
            if golangci_jobs[bufnr] ~= job then
                return
            end
            golangci_jobs[bufnr] = nil
            if not vim.api.nvim_buf_is_valid(bufnr) then
                return
            end
            local out = res.stdout or ""
            local first = out:find("{", 1, true)
            local last = out:match(".*()%}")
            if not first or not last then
                return
            end
            local ok, data = pcall(vim.json.decode, out:sub(first, last))
            if not ok or type(data) ~= "table" then
                return
            end

            local buf_path = vim.uv.fs_realpath(file) or vim.fs.normalize(file)
            local sev = {
                error = vim.diagnostic.severity.ERROR,
                warning = vim.diagnostic.severity.WARN,
                info = vim.diagnostic.severity.INFO,
            }
            local diags = {}
            for _, issue in ipairs(data.Issues or {}) do
                local pos = issue.Pos or {}
                if golangci_abs(root, pos.Filename) == buf_path then
                    local line = math.max((pos.Line or 1) - 1, 0)
                    local col = math.max((pos.Column or 1) - 1, 0)
                    diags[#diags + 1] = {
                        lnum = line,
                        col = col,
                        end_lnum = line,
                        end_col = col,
                        severity = sev[(issue.Severity or ""):lower()] or vim.diagnostic.severity.WARN,
                        message = issue.Text or "",
                        source = issue.FromLinter,
                    }
                end
            end
            table.sort(diags, function(a, b)
                return a.lnum < b.lnum or (a.lnum == b.lnum and a.col < b.col)
            end)
            vim.diagnostic.set(golangci_ns, bufnr, diags)
        end)
    end)
    golangci_jobs[bufnr] = job
end

vim.api.nvim_create_autocmd("BufWritePost", {
    group = vim.api.nvim_create_augroup("GolangciLint", { clear = true }),
    pattern = "*.go",
    callback = function(args)
        golangci_lint(args.buf)
    end,
})

-- Floating / Interactive Terminal
require("toggleterm").setup({
    open_mapping = [[<C-\>]],
    direction = "float",
    float_opts = { border = "rounded" },
})

-- ==========================================================================
-- 1. CORE OPTIONS & KITTY 16-COLOR PALETTE
-- ==========================================================================
vim.g.mapleader = " "
vim.g.maplocalleader = " "

vim.opt.termguicolors = false
vim.opt.number = true
vim.opt.relativenumber = true
vim.opt.cursorline = true
vim.opt.signcolumn = "yes"
vim.opt.wrap = false
vim.opt.scrolloff = 8
vim.opt.mouse = "a"
vim.opt.clipboard = "unnamedplus"

-- Better UX defaults
vim.opt.ignorecase = true -- Case-insensitive search...
vim.opt.smartcase = true  -- ...unless uppercase is typed
vim.opt.splitright = true -- Vertical splits open to the right
vim.opt.splitbelow = true -- Horizontal splits open below
vim.opt.undofile = true   -- Persistent undo across sessions
vim.opt.updatetime = 250  -- Faster CursorHold and diagnostic updates
vim.opt.showmode = false  -- Hide "-- INSERT --" (put it in statusline instead)
vim.o.winborder = "rounded" -- Rounded borders on all floating windows (LSP, diagnostics, pickers)

-- Indentation
vim.opt.tabstop = 4
vim.opt.shiftwidth = 4
vim.opt.expandtab = true
vim.opt.smartindent = true

-- Web filetypes use 2-space indentation (matches Prettier defaults)
vim.api.nvim_create_autocmd("FileType", {
    pattern = {
        "html", "htmldjango", "css", "scss", "less",
        "javascript", "javascriptreact", "typescript", "typescriptreact",
        "json", "jsonc", "yaml", "markdown",
    },
    callback = function()
        vim.opt_local.tabstop = 2
        vim.opt_local.shiftwidth = 2
        vim.opt_local.softtabstop = 2
        vim.opt_local.expandtab = true
    end,
})

-- Clean "riced" characters
vim.opt.fillchars = {
    eob = " ",
    vert = "│",
    horiz = "─",
    diff = "╱",
}

-- ==========================================================================
-- 2. COLORSCHEME & 16-COLOR KITTY POLISH
-- ==========================================================================
vim.cmd.colorscheme("vim") -- Base 16-color scheme, refined below for Kitty ANSI palette (0-15)

local transparent_groups = {
    "Normal", "NormalNC", "NormalFloat", "SignColumn",
    "EndOfBuffer", "LineNr", "StatusLine", "StatusLineNC",
    "VertSplit", "WinSeparator", "FoldColumn", "MiniFilesNormal", "MiniFilesBorder", "MiniFilesTitle",
    "MiniPickNormal", "MiniPickBorder", "MiniPickPrompt",
    "MiniClueBorder", "MiniClueDescGroup", "MiniClueDescSingle",
    "BlinkCmpMenu", "BlinkCmpMenuBorder", "BlinkCmpDoc", "BlinkCmpDocBorder",
}

for _, group in ipairs(transparent_groups) do
    vim.api.nvim_set_hl(0, group, { ctermbg = "none", bg = "none" })
end

-- Subtle highlights using Kitty's ANSI colors (0-15) so UI elements pop cleanly
vim.api.nvim_set_hl(0, "CursorLine", { ctermbg = 0 })                -- Kitty color0 (black/dark gray)
vim.api.nvim_set_hl(0, "CursorLineNr", { ctermfg = 4, bold = true }) -- Kitty color4 (blue)
vim.api.nvim_set_hl(0, "LineNr", { ctermfg = 8 })                    -- Kitty color8 (bright black/muted gray)
vim.api.nvim_set_hl(0, "Visual", { ctermbg = 8 })                    -- Muted selection highlight
vim.api.nvim_set_hl(0, "Pmenu", { ctermbg = 0, ctermfg = 7 })        -- Completion menu
vim.api.nvim_set_hl(0, "PmenuSel", { ctermbg = 4, ctermfg = 0, bold = true })
vim.api.nvim_set_hl(0, "FloatBorder", { ctermfg = 8, ctermbg = "none" })
vim.api.nvim_set_hl(0, "WinSeparator", { ctermfg = 8, ctermbg = "none" })
vim.api.nvim_set_hl(0, "SnacksIndent", { ctermfg = 8 })
vim.api.nvim_set_hl(0, "SnacksIndentScope", { ctermfg = 4 })
vim.api.nvim_set_hl(0, "MiniPickMatchCurrent", { ctermbg = 0, ctermfg = 15, bold = true })
vim.api.nvim_set_hl(0, "MiniPickPrompt", { ctermfg = 4, ctermbg = "none", bold = true })
vim.api.nvim_set_hl(0, "MiniStarterHeader",     { ctermfg = 14, bold = true })
vim.api.nvim_set_hl(0, "MiniStarterFooter",     { ctermfg = 14 })
vim.api.nvim_set_hl(0, "MiniStarterSection",    { ctermfg = 13, bold = true })
vim.api.nvim_set_hl(0, "MiniStarterItemPrefix", { ctermfg = 12, bold = true })
vim.api.nvim_set_hl(0, "MiniStarterItemBullet", { ctermfg = 14 })
vim.api.nvim_set_hl(0, "MiniStarterQuery",      { ctermfg = 10, bold = true })
vim.api.nvim_set_hl(0, "MiniStarterCurrent",    { ctermbg = "none", ctermfg = 14, bold = true })
vim.api.nvim_set_hl(0, "BlinkCmpKind", { ctermfg = 6 })

-- Statusline 16-color ANSI pills (transparent center, colored badges)
vim.api.nvim_set_hl(0, "MiniStatuslineModeNormal",  { ctermbg = 4, ctermfg = 0, bold = true })
vim.api.nvim_set_hl(0, "MiniStatuslineModeInsert",  { ctermbg = 2, ctermfg = 0, bold = true })
vim.api.nvim_set_hl(0, "MiniStatuslineModeVisual",  { ctermbg = 5, ctermfg = 0, bold = true })
vim.api.nvim_set_hl(0, "MiniStatuslineModeReplace", { ctermbg = 1, ctermfg = 0, bold = true })
vim.api.nvim_set_hl(0, "MiniStatuslineModeCommand", { ctermbg = 3, ctermfg = 0, bold = true })
vim.api.nvim_set_hl(0, "MiniStatuslineModeOther",   { ctermbg = 6, ctermfg = 0, bold = true })
vim.api.nvim_set_hl(0, "MiniStatuslineDevinfo",     { ctermbg = 0, ctermfg = 7 })
vim.api.nvim_set_hl(0, "MiniStatuslineFilename",    { ctermbg = "none", ctermfg = 15, bold = true })
vim.api.nvim_set_hl(0, "MiniStatuslineFileinfo",    { ctermbg = 0, ctermfg = 6 })
vim.api.nvim_set_hl(0, "MiniStatuslineInactive",    { ctermbg = "none", ctermfg = 8 })

-- Distinct 16-color ANSI syntax mapping (overrides "vim" defaults that grouped too many tokens together)
local syntax_groups = {
    -- Comments & Todos
    Comment                = { ctermfg = 8, italic = true },
    ["@comment"]           = { ctermfg = 8, italic = true },
    SpecialComment         = { ctermfg = 8, italic = true },
    Todo                   = { ctermfg = 11, bold = true },
    ["@comment.todo"]      = { ctermfg = 11, bold = true },
    ["@comment.note"]      = { ctermfg = 14, bold = true },
    ["@comment.warning"]   = { ctermfg = 3, bold = true },
    ["@comment.error"]     = { ctermfg = 9, bold = true },

    -- Variables, Parameters, Properties
    Identifier             = { ctermfg = 7 },
    ["@variable"]          = { ctermfg = 7 },
    ["@lsp.type.variable"] = { ctermfg = 7 },
    ["@variable.parameter"]  = { ctermfg = 9, italic = true },
    ["@lsp.type.parameter"]  = { ctermfg = 9, italic = true },
    ["@variable.builtin"]    = { ctermfg = 1, italic = true },
    ["@variable.member"]     = { ctermfg = 6 },
    ["@property"]            = { ctermfg = 6 },
    ["@lsp.type.property"]   = { ctermfg = 6 },

    -- Functions & Methods
    Function                 = { ctermfg = 12, bold = true },
    ["@function"]            = { ctermfg = 12, bold = true },
    ["@function.call"]       = { ctermfg = 12, bold = true },
    ["@function.method"]     = { ctermfg = 12, bold = true },
    ["@function.method.call"] = { ctermfg = 12, bold = true },
    ["@lsp.type.function"]   = { ctermfg = 12, bold = true },
    ["@lsp.type.method"]     = { ctermfg = 12, bold = true },
    ["@function.builtin"]    = { ctermfg = 14, bold = true },
    ["@constructor"]         = { ctermfg = 14, bold = true },

    -- Keywords & Operators
    Statement                = { ctermfg = 13, bold = true },
    Keyword                  = { ctermfg = 13, bold = true },
    Conditional              = { ctermfg = 13, bold = true },
    Repeat                   = { ctermfg = 13, bold = true },
    Exception                = { ctermfg = 13, bold = true },
    Label                    = { ctermfg = 13, bold = true },
    ["@keyword"]             = { ctermfg = 13, bold = true },
    ["@keyword.conditional"] = { ctermfg = 13, bold = true },
    ["@keyword.repeat"]      = { ctermfg = 13, bold = true },
    ["@keyword.exception"]   = { ctermfg = 13, bold = true },
    ["@label"]               = { ctermfg = 13, bold = true },
    ["@keyword.function"]    = { ctermfg = 13, italic = true },
    ["@keyword.return"]      = { ctermfg = 13, italic = true },
    Operator                 = { ctermfg = 14 },
    ["@operator"]            = { ctermfg = 14 },
    ["@keyword.operator"]    = { ctermfg = 14 },

    -- Types, Modules, Preprocessor
    Type                     = { ctermfg = 11, bold = true },
    Structure                = { ctermfg = 11, bold = true },
    Typedef                  = { ctermfg = 11, bold = true },
    ["@type"]                = { ctermfg = 11, bold = true },
    ["@lsp.type.type"]       = { ctermfg = 11, bold = true },
    ["@lsp.type.class"]      = { ctermfg = 11, bold = true },
    ["@lsp.type.struct"]     = { ctermfg = 11, bold = true },
    ["@lsp.type.interface"]  = { ctermfg = 11, bold = true },
    ["@lsp.type.enum"]       = { ctermfg = 11, bold = true },
    StorageClass             = { ctermfg = 3, italic = true },
    ["@type.builtin"]        = { ctermfg = 3, italic = true },
    ["@lsp.type.typeParameter"] = { ctermfg = 3, italic = true },
    ["@module"]              = { ctermfg = 4, italic = true },
    ["@module.builtin"]      = { ctermfg = 4, italic = true },
    ["@lsp.type.namespace"]  = { ctermfg = 4, italic = true },
    PreProc                  = { ctermfg = 5 },
    Include                  = { ctermfg = 5 },
    Define                   = { ctermfg = 5 },
    Macro                    = { ctermfg = 5 },
    PreCondit                = { ctermfg = 5 },
    ["@keyword.import"]      = { ctermfg = 5 },
    ["@attribute"]           = { ctermfg = 5 },
    ["@constant.macro"]      = { ctermfg = 5 },
    ["@lsp.type.macro"]      = { ctermfg = 5 },
    ["@lsp.type.decorator"]  = { ctermfg = 5 },

    -- Literals & Constants
    String                   = { ctermfg = 10 },
    Character                = { ctermfg = 10 },
    ["@string"]              = { ctermfg = 10 },
    ["@character"]           = { ctermfg = 10 },
    SpecialChar              = { ctermfg = 14 },
    ["@string.escape"]       = { ctermfg = 14 },
    ["@string.special"]      = { ctermfg = 14 },
    ["@string.regexp"]       = { ctermfg = 14 },
    Number                   = { ctermfg = 3 },
    Float                    = { ctermfg = 3 },
    ["@number"]              = { ctermfg = 3 },
    ["@number.float"]        = { ctermfg = 3 },
    Boolean                  = { ctermfg = 9, bold = true },
    ["@boolean"]             = { ctermfg = 9, bold = true },
    Constant                 = { ctermfg = 9 },
    ["@constant"]            = { ctermfg = 9 },
    ["@constant.builtin"]    = { ctermfg = 9, bold = true },
    ["@lsp.type.enumMember"] = { ctermfg = 9 },

    -- Punctuation, Special, Tags, Markup
    Delimiter                = { ctermfg = 8 },
    ["@punctuation.delimiter"] = { ctermfg = 8 },
    ["@punctuation.bracket"]   = { ctermfg = 8 },
    ["@punctuation.special"]   = { ctermfg = 14 },
    Special                  = { ctermfg = 14 },
    Tag                      = { ctermfg = 14 },
    ["@tag"]                 = { ctermfg = 14 },
    ["@tag.attribute"]       = { ctermfg = 3, italic = true },
    ["@tag.delimiter"]       = { ctermfg = 8 },
    Title                    = { ctermfg = 12, bold = true },
    ["@markup.heading"]      = { ctermfg = 12, bold = true },
    ["@markup.strong"]       = { bold = true },
    ["@markup.italic"]       = { italic = true },
    ["@markup.raw"]          = { ctermfg = 10 },
    ["@markup.raw.block"]    = { ctermfg = 10 },
    ["@markup.link"]         = { ctermfg = 6, underline = true },
    ["@markup.link.url"]     = { ctermfg = 6, underline = true },
}

for group, opts in pairs(syntax_groups) do
    vim.api.nvim_set_hl(0, group, opts)
end

-- render-markdown.nvim: 16-color overrides
-- Defaults link heading/code backgrounds to Diff*/ColorColumn, which in the
-- "vim" scheme are harsh ANSI color blocks. Keep backgrounds transparent and
-- use the same ANSI palette as above.
local render_md_highlights = {
    RenderMarkdownH1 = { ctermfg = 12, bold = true },
    RenderMarkdownH2 = { ctermfg = 14, bold = true },
    RenderMarkdownH3 = { ctermfg = 10, bold = true },
    RenderMarkdownH4 = { ctermfg = 11, bold = true },
    RenderMarkdownH5 = { ctermfg = 13, bold = true },
    RenderMarkdownH6 = { ctermfg = 7,  bold = true },

    RenderMarkdownH1Bg = { link = "Normal" },
    RenderMarkdownH2Bg = { link = "Normal" },
    RenderMarkdownH3Bg = { link = "Normal" },
    RenderMarkdownH4Bg = { link = "Normal" },
    RenderMarkdownH5Bg = { link = "Normal" },
    RenderMarkdownH6Bg = { link = "Normal" },

    RenderMarkdownCode = { ctermbg = 0 },
    RenderMarkdownCodeBorder = { link = "RenderMarkdownCode" },
    RenderMarkdownCodeInline = { link = "RenderMarkdownCode" },
    RenderMarkdownCodeInfo = { ctermfg = 6 },
    RenderMarkdownInlineHighlight = { link = "RenderMarkdownCodeInline" },

    RenderMarkdownQuote = { ctermfg = 8 },
    RenderMarkdownQuote1 = { link = "RenderMarkdownQuote" },
    RenderMarkdownQuote2 = { link = "RenderMarkdownQuote" },
    RenderMarkdownQuote3 = { link = "RenderMarkdownQuote" },
    RenderMarkdownQuote4 = { link = "RenderMarkdownQuote" },
    RenderMarkdownQuote5 = { link = "RenderMarkdownQuote" },
    RenderMarkdownQuote6 = { link = "RenderMarkdownQuote" },

    RenderMarkdownBullet = { ctermfg = 6 },
    RenderMarkdownDash = { link = "LineNr" },
    RenderMarkdownSign = { link = "SignColumn" },
    RenderMarkdownMath = { ctermfg = 11 },
    RenderMarkdownHtmlComment = { link = "@comment" },
    RenderMarkdownIndent = { link = "Whitespace" },

    RenderMarkdownLink = { link = "@markup.link" },
    RenderMarkdownLinkTitle = { link = "@markup.link" },
    RenderMarkdownWikiLink = { link = "RenderMarkdownLink" },

    RenderMarkdownUnchecked = { ctermfg = 8 },
    RenderMarkdownChecked = { ctermfg = 10 },
    RenderMarkdownTodo = { ctermfg = 11, bold = true },

    RenderMarkdownTableHead = { ctermfg = 12, bold = true },
    RenderMarkdownTableRow = { link = "Normal" },

    RenderMarkdownSuccess = { ctermfg = 10 },
    RenderMarkdownInfo = { ctermfg = 4 },
    RenderMarkdownHint = { ctermfg = 14 },
    RenderMarkdownWarn = { ctermfg = 3 },
    RenderMarkdownError = { ctermfg = 9 },
}

for group, opts in pairs(render_md_highlights) do
    vim.api.nvim_set_hl(0, group, opts)
end

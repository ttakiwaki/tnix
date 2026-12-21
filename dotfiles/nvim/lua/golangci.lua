-- ==========================================================================
-- Go linting: run golangci-lint on save and publish diagnostics
-- ==========================================================================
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

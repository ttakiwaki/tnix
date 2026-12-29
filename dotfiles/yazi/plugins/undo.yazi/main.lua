local M = {}

local MAX_HISTORY = 100

local function notify(content, level, title)
	ya.notify {
		title = title or "Undo",
		content = content,
		timeout = 5,
		level = level or "info",
	}
end

local function shell_quote(s)
	return "'" .. tostring(s):gsub("'", "'\\''") .. "'"
end

local function state_dir()
	local base = os.getenv("XDG_STATE_HOME")
	if not base or base == "" then
		base = (os.getenv("HOME") or "") .. "/.local/state"
	end
	return base .. "/yazi"
end

local function undo_history_path()
	return state_dir() .. "/undo-history.lua"
end

local function redo_history_path()
	return state_dir() .. "/redo-history.lua"
end

local function q(s)
	return string.format("%q", tostring(s))
end

local function serialize_items(items)
	local parts = {}
	for _, it in ipairs(items) do
		parts[#parts + 1] = string.format("{from=%s, to=%s}", q(it.from), q(it.to))
	end
	return "{" .. table.concat(parts, ", ") .. "}"
end

local function serialize(stack)
	local ops = {}
	for _, op in ipairs(stack) do
		if op.kind == "trash" then
			local urls = {}
			for _, url in ipairs(op.urls) do
				urls[#urls + 1] = q(url)
			end
			ops[#ops + 1] = string.format("{kind='trash', urls={%s}}", table.concat(urls, ", "))
		elseif op.kind == "move" or op.kind == "rename" then
			ops[#ops + 1] = string.format("{kind=%s, items=%s}", q(op.kind), serialize_items(op.items))
		end
	end
	return "return {\n" .. table.concat(ops, ",\n") .. "\n}\n"
end

local function load_history(path)
	local f = io.open(path, "r")
	if not f then
		return {}
	end
	local data = f:read("*a")
	f:close()
	if not data or data == "" then
		return {}
	end
	local chunk = load(data, "undo-history", "t", {})
	if not chunk then
		return {}
	end
	local ok, stack = pcall(chunk)
	if not ok or type(stack) ~= "table" then
		return {}
	end
	local out = {}
	for _, op in ipairs(stack) do
		if type(op) == "table" and (op.kind == "trash" or op.kind == "move" or op.kind == "rename") then
			out[#out + 1] = op
		end
	end
	return out
end

local function save_history(path, stack)
	local dir = state_dir()
	os.execute("mkdir -p " .. shell_quote(dir))
	local tmp = path .. ".tmp." .. tostring(math.random(1000000))
	local f = io.open(tmp, "w")
	if not f then
		return false
	end
	f:write(serialize(stack))
	f:close()
	local ok = os.rename(tmp, path)
	if not ok then
		os.remove(tmp)
	end
	return ok
end

local function push_history(path, op)
	local stack = load_history(path)
	stack[#stack + 1] = op
	while #stack > MAX_HISTORY do
		table.remove(stack, 1)
	end
	save_history(path, stack)
end

local function record_op(op)
	push_history(undo_history_path(), op)
	save_history(redo_history_path(), {})
end

function M:setup()
	ps.sub("trash", function(body)
		local urls = {}
		for _, url in ipairs(body.urls) do
			urls[#urls + 1] = tostring(url)
		end
		if #urls > 0 then
			record_op { kind = "trash", urls = urls }
		end
	end)

	ps.sub("move", function(body)
		local items = {}
		for _, item in ipairs(body.items) do
			items[#items + 1] = { from = tostring(item.from), to = tostring(item.to) }
		end
		if #items > 0 then
			record_op { kind = "move", items = items }
		end
	end)

	ps.sub("rename", function(body)
		record_op {
			kind = "rename",
			items = { { from = tostring(body.from), to = tostring(body.to) } },
		}
	end)

	ps.sub("bulk-rename", function(body)
		local items = {}
		for from, to in pairs(body) do
			items[#items + 1] = { from = tostring(from), to = tostring(to) }
		end
		if #items > 0 then
			record_op { kind = "rename", items = items }
		end
	end)
end

local function exists(path)
	return fs.cha(Url(path), false) ~= nil
end

local function undo_trash(op)
	local ents, err = fs.trash.list()
	if not ents then
		return { fatal = "Failed to read trash: " .. tostring(err) }
	end

	local by_orig = {}
	for _, ent in ipairs(ents) do
		if ent.original then
			local orig = tostring(ent.original)
			local cha = fs.cha(Url(tostring(ent.top)))
			local list = by_orig[orig]
			if not list then
				list = {}
				by_orig[orig] = list
			end
			list[#list + 1] = { ent = ent, mtime = cha and cha.mtime or 0 }
		end
	end
	for _, list in pairs(by_orig) do
		table.sort(list, function(a, b)
			return a.mtime > b.mtime
		end)
	end

	local res = { done = 0, remaining = {}, succeeded = {}, errors = {}, restored = {} }
	for _, url in ipairs(op.urls) do
		local list = by_orig[url]
		local item = list and table.remove(list, 1)
		if not item then
			res.errors[#res.errors + 1] = "not found in trash: " .. url
		else
			local ok, rerr = fs.trash.restore { item.ent }
			if ok then
				res.done = res.done + 1
				res.succeeded[#res.succeeded + 1] = url
				res.restored[#res.restored + 1] = url
			else
				res.remaining[#res.remaining + 1] = url
				res.errors[#res.errors + 1] = tostring(rerr) .. " (" .. url .. ")"
			end
		end
	end
	return res
end

local function redo_trash(op)
	local res = { done = 0, remaining = {}, succeeded = {}, errors = {}, restored = {} }
	for _, url in ipairs(op.urls) do
		if not exists(url) then
			res.errors[#res.errors + 1] = "missing: " .. url
		else
			local status, err = Command("trash"):arg { url }:status()
			if status ~= nil and status.success then
				res.done = res.done + 1
				res.succeeded[#res.succeeded + 1] = url
				res.restored[#res.restored + 1] = url
			else
				res.remaining[#res.remaining + 1] = url
				res.errors[#res.errors + 1] = tostring(err or "trash failed") .. " (" .. url .. ")"
			end
		end
	end
	return res
end

local function apply_move(op, is_redo)
	local res = { done = 0, remaining = {}, succeeded = {}, errors = {}, restored = {} }
	for _, it in ipairs(op.items) do
		local src = is_redo and it.from or it.to
		local dst = is_redo and it.to or it.from
		if exists(dst) then
			res.remaining[#res.remaining + 1] = it
			res.errors[#res.errors + 1] = "target exists: " .. dst
		elseif not exists(src) then
			res.errors[#res.errors + 1] = "missing: " .. src
		else
			local ok, rerr = fs.rename(Url(src), Url(dst))
			if not ok and rerr and rerr.kind == "CrossesDevices" then
				local status, serr = Command("mv"):arg { "--", src, dst }:status()
				ok = status ~= nil and status.success
				if not ok then
					rerr = serr or "mv failed"
				end
			end
			if ok then
				res.done = res.done + 1
				res.succeeded[#res.succeeded + 1] = it
				res.restored[#res.restored + 1] = dst
			else
				res.remaining[#res.remaining + 1] = it
				res.errors[#res.errors + 1] = tostring(rerr) .. " (" .. src .. ")"
			end
		end
	end
	return res
end

local function apply_rename(op, is_redo)
	local res = { done = 0, remaining = {}, succeeded = {}, errors = {}, restored = {} }

	local active = {}
	for _, it in ipairs(op.items) do
		local src = is_redo and it.from or it.to
		local dst = is_redo and it.to or it.from
		if not exists(src) then
			res.errors[#res.errors + 1] = "missing: " .. src
		else
			active[#active + 1] = { src = src, dst = dst, it = it }
		end
	end

	-- Drop rename chains that collide with an unrelated file at their destination.
	local changed = true
	while changed do
		changed = false
		local srcs = {}
		for _, pair in ipairs(active) do
			srcs[pair.src] = true
		end
		local keep = {}
		for _, pair in ipairs(active) do
			if exists(pair.dst) and not srcs[pair.dst] then
				res.remaining[#res.remaining + 1] = pair.it
				res.errors[#res.errors + 1] = "target exists: " .. pair.dst
				changed = true
			else
				keep[#keep + 1] = pair
			end
		end
		active = keep
	end

	-- Two-phase: move everything to temp names first so swaps and chains work.
	local temps = {}
	for i, pair in ipairs(active) do
		local tmp = pair.src .. ".yazi-undo-" .. tostring(math.random(1000000)) .. "-" .. i
		local guard = 0
		while exists(tmp) and guard < 100 do
			guard = guard + 1
			tmp = pair.src .. ".yazi-undo-" .. tostring(math.random(1000000)) .. "-" .. i .. "-" .. guard
		end
		local ok, rerr = fs.rename(Url(pair.src), Url(tmp))
		if ok then
			temps[#temps + 1] = { tmp = tmp, pair = pair }
		else
			res.remaining[#res.remaining + 1] = pair.it
			res.errors[#res.errors + 1] = tostring(rerr) .. " (" .. pair.src .. ")"
		end
	end

	for _, t in ipairs(temps) do
		local ok, rerr = fs.rename(Url(t.tmp), Url(t.pair.dst))
		if ok then
			res.done = res.done + 1
			res.succeeded[#res.succeeded + 1] = t.pair.it
			res.restored[#res.restored + 1] = t.pair.dst
		else
			local rok = fs.rename(Url(t.tmp), Url(t.pair.src))
			res.remaining[#res.remaining + 1] = t.pair.it
			res.errors[#res.errors + 1] = tostring(rerr) .. " (" .. t.pair.dst .. ")"
			if not rok then
				res.errors[#res.errors + 1] = "rollback failed: " .. t.pair.src
			end
		end
	end

	return res
end

local function describe(kind, res, is_redo)
	local verbs = is_redo
			and { trash = "Trashed again", move = "Moved", rename = "Renamed" }
		or { trash = "Restored", move = "Moved back", rename = "Renamed back" }
	local verb = verbs[kind]
	local msg
	if res.done == 1 then
		msg = verb .. " " .. tostring(res.restored[1])
	elseif res.done > 1 then
		msg = string.format("%s %d items", verb, res.done)
	else
		msg = is_redo and "Could not redo" or "Could not undo"
	end
	if #res.errors > 0 then
		msg = msg .. string.format("; %d skipped: %s", #res.errors, res.errors[1])
	end
	return msg
end

local function make_op(kind, entries)
	if kind == "trash" then
		return { kind = "trash", urls = entries }
	end
	return { kind = kind, items = entries }
end

function M:entry(job)
	local is_redo = job and job.args and job.args[1] == "redo"
	local title = is_redo and "Redo" or "Undo"
	local src_path = is_redo and redo_history_path() or undo_history_path()
	local dst_path = is_redo and undo_history_path() or redo_history_path()

	local stack = load_history(src_path)
	if #stack == 0 then
		return notify(is_redo and "Nothing to redo" or "Nothing to undo", "info", title)
	end

	local op = table.remove(stack)
	local res
	if op.kind == "trash" then
		res = is_redo and redo_trash(op) or undo_trash(op)
	elseif op.kind == "move" then
		res = apply_move(op, is_redo)
	elseif op.kind == "rename" then
		res = apply_rename(op, is_redo)
	else
		save_history(src_path, stack)
		return notify("Unknown " .. title:lower() .. " entry: " .. tostring(op.kind), "error", title)
	end

	if res.fatal then
		-- Keep the operation on the stack if the failure was transient.
		stack[#stack + 1] = op
		save_history(src_path, stack)
		return notify(res.fatal, "error", title)
	end

	if #res.remaining > 0 then
		stack[#stack + 1] = make_op(op.kind, res.remaining)
	end
	save_history(src_path, stack)

	if #res.succeeded > 0 then
		push_history(dst_path, make_op(op.kind, res.succeeded))
	end

	if res.done > 0 then
		ya.emit("refresh", {})
	end

	notify(describe(op.kind, res, is_redo), #res.errors > 0 and "warn" or "info", title)
end

return M

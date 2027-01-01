-- revsearch.yazi: reverse image search on the hovered file.
--
-- keymap:  run = "plugin revsearch"        -> TinEye (default engine)
--          run = "plugin revsearch menu"   -> menu of all engines
--          run = "plugin revsearch google" -> one named engine
-- Runs ~/.config/revsearch/revsearch.ps1 (auto-upload, or open site + image on clipboard).
-- The menu is read from the script (menu-list), so extra engines in the local file show up.

local M = {}

local DEFAULT = "tineye"

local get_hovered = ya.sync(function()
	local h = cx.active.current.hovered
	if not h or h.cha.is_dir then
		return nil
	end
	return tostring(h.url)
end)

local function script_path()
	local home = os.getenv("USERPROFILE") or os.getenv("HOME") or ""
	-- gsub returns (string, count); keep only the string.
	local path = (home .. "/.config/revsearch/revsearch.ps1"):gsub("\\", "/")
	return path
end

local function run(engine, file)
	-- -STA: the clipboard image copy needs a single-threaded apartment.
	local all = { "-NoProfile", "-STA", "-File", script_path(), engine, file }
	local out, err = Command("pwsh"):arg(all):output()
	if not out then
		return "Failed to start pwsh: " .. tostring(err), false
	end
	local text = tostring(out.stdout or "") .. (tostring(out.stderr or "") ~= "" and ("\n" .. tostring(out.stderr)) or "")
	text = text:gsub("\r", ""):gsub("%s+$", "")
	if text == "" then
		text = "(no output, exit code " .. tostring(out.status.code) .. ")"
	end
	return text, out.status.success
end

function M:entry(job)
	local sub = job.args[1] or DEFAULT
	local file = get_hovered()
	if not file then
		return ya.notify({ title = "revsearch", content = "Hover an image file first.", level = "warn", timeout = 4 })
	end

	local engine = sub
	if sub == "menu" then
		local list, lok = run("menu-list", "-")
		if not lok then
			return ya.notify({ title = "revsearch", content = list, level = "error", timeout = 8 })
		end
		local cands, ids = {}, {}
		for line in list:gmatch("[^\n]+") do
			local key, id, label = line:match("^(.-)|(.-)|(.*)$")
			if key then
				cands[#cands + 1] = { on = key, desc = label }
				ids[#ids + 1] = id
			end
		end
		local idx = ya.which({ cands = cands })
		if not idx then
			return
		end
		engine = ids[idx]
	end

	local text, ok = run(engine, file)
	ya.notify({
		title = "revsearch",
		content = text,
		level = ok and "info" or "error",
		timeout = 8,
	})
end

return M

-- vthumb.yazi: run ~/.config/vthumb/vthumb.ps1 on the hovered video and show the
-- result inside Yazi (popup or toast) instead of dropping to the terminal.
--
-- keymap:  run = "plugin vthumb -- info"   (info | frame | cover | pick | pick-replace)

local M = {}

local get_hovered = ya.sync(function()
	local h = cx.active.current.hovered
	if not h or h.cha.is_dir then
		return nil
	end
	return tostring(h.url)
end)

local function script_path()
	local home = os.getenv("USERPROFILE") or os.getenv("HOME") or ""
	-- gsub returns (string, count); keep only the string or the count leaks into the args.
	local path = (home .. "/.config/vthumb/vthumb.ps1"):gsub("\\", "/")
	return path
end

-- Run the script, return trimmed stdout+stderr text and success flag.
local function run(args)
	-- One table, like Yazi's own video.lua: appending strings one by one lost the args.
	local all = { "-NoProfile", "-File", script_path() }
	for _, a in ipairs(args) do
		all[#all + 1] = a
	end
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

local function popup(title, text)
	local _, nl = text:gsub("\n", "\n")
	local h = math.min(nl + 5, 30)
	ya.confirm({
		pos = { "center", w = 100, h = h },
		title = title,
		body = ui.Text(text),
	})
end

local function last_line(text)
	return text:match("([^\n]*)$") or text
end

function M:entry(job)
	local sub = job.args[1]
	local file = get_hovered()
	if not file then
		return ya.notify({ title = "vthumb", content = "Hover a video file first.", level = "warn", timeout = 4 })
	end

	if sub == "info" then
		local text = run({ "info", file })
		popup("vthumb: info", text)
	elseif sub == "frame" then
		ya.notify({ title = "vthumb", content = "Sampling frames...", timeout = 3 })
		local text = run({ "frame", file })
		popup("vthumb: frame brightness", text)
	elseif sub == "cover" then
		-- Opens mpv; blocks until the window closes. Only report problems.
		local text, ok = run({ "cover", file })
		if not ok then
			ya.notify({ title = "vthumb: cover", content = last_line(text), level = "warn", timeout = 6 })
		end
	elseif sub == "pick" or sub == "pick-replace" then
		local replace = sub == "pick-replace"
		if replace then
			local ok = ya.confirm({
				pos = { "center", w = 70, h = 8 },
				title = "Replace original?",
				body = file,
			})
			if not ok then
				return
			end
		end
		ya.notify({
			title = "vthumb",
			content = "mpv open: scrub, press q to use the frame, Q to cancel.",
			timeout = 5,
		})
		local args = { "pick", file }
		if replace then
			args[#args + 1] = "-Replace"
			args[#args + 1] = "-Force"
		end
		local text, ok = run(args)
		ya.notify({
			title = "vthumb",
			content = last_line(text),
			level = ok and "info" or "error",
			timeout = 8,
		})
	else
		ya.notify({ title = "vthumb", content = "Unknown action: " .. tostring(sub), level = "error", timeout = 5 })
	end
end

return M

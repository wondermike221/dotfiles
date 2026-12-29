-- seek.yazi: Explorer-style type-to-seek. Press the chord key, then the first
-- character of a name. Works on any sort order (scans the visible list as shown).
--   lowercase / symbol / digit = next match after the cursor (wraps)
--   UPPERCASE letter           = previous match before the cursor (wraps)
-- A toast shows "m  3/12" (position among matches), plus "wrapped" when it wrapped.
--
-- keymap:  [[mgr.prepend_keymap]]  on = "b"  run = "plugin seek"

-- Characters a file name can start with on Windows (no \ / : * ? " < > |), plus common accented letters.
local SYMBOLS = "!#$%&'()+,-.;=@[]^_`{}~"
local ACCENTED = {
	"à", "á", "â", "ã", "ä", "å", "æ", "ç", "è", "é", "ê", "ë", "ì", "í", "î", "ï",
	"ñ", "ò", "ó", "ô", "õ", "ö", "ø", "ù", "ú", "û", "ü", "ý", "ÿ", "ß",
}

local function build_cands()
	local chars, cands = {}, {}
	local function add(ch, on)
		chars[#chars + 1] = ch
		cands[#cands + 1] = { on = on or ch }
	end
	for c = string.byte("a"), string.byte("z") do add(string.char(c)) end
	for c = string.byte("A"), string.byte("Z") do add(string.char(c)) end
	for c = string.byte("0"), string.byte("9") do add(string.char(c)) end
	for i = 1, #SYMBOLS do add(SYMBOLS:sub(i, i)) end
	add(" ", "<Space>")
	for _, ch in ipairs(ACCENTED) do add(ch) end
	return chars, cands
end

-- First UTF-8 character of a name (lowercased if ASCII).
local function first_char(name)
	local ch = name:match("^[%z\1-\127\194-\244][\128-\191]*") or ""
	if #ch == 1 then
		ch = ch:lower()
	end
	return ch
end

-- Names (display order) and 1-based index of the hovered file.
local snapshot = ya.sync(function()
	local cur = cx.active.current
	local names, hovered = {}, 1
	for i = 1, #cur.files do
		local f = cur.files[i]
		names[i] = tostring(f.name)
		if f.is_hovered then
			hovered = i
		end
	end
	return names, hovered
end)

return {
	entry = function()
		local chars, cands = build_cands()
		local idx = ya.which({ cands = cands, silent = true })
		if not idx then
			return
		end

		local pressed = chars[idx]
		local backward = #pressed == 1 and pressed:match("%u") ~= nil
		local target = #pressed == 1 and pressed:lower() or pressed

		local names, cur = snapshot()
		local matches = {}
		for i, name in ipairs(names) do
			if first_char(name) == target then
				matches[#matches + 1] = i
			end
		end
		if #matches == 0 then
			return ya.notify({ title = "seek", content = "No name starts with '" .. target .. "'", level = "warn", timeout = 1.5 })
		end

		local pick, wrapped
		if backward then
			for k = #matches, 1, -1 do
				if matches[k] < cur then
					pick = k
					break
				end
			end
			if not pick then
				pick, wrapped = #matches, true
			end
		else
			for k = 1, #matches do
				if matches[k] > cur then
					pick = k
					break
				end
			end
			if not pick then
				pick, wrapped = 1, true
			end
		end

		ya.emit("arrow", { matches[pick] - cur })
		ya.notify({
			title = "seek",
			content = string.format("%s  %d/%d%s", target, pick, #matches, wrapped and "  (wrapped)" or ""),
			timeout = 1.2,
		})
	end,
}

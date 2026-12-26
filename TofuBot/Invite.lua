-- The two invite windows (Tofu Worldview): Invite Altbots and Invite ClassBots.
-- The server's mod-tofubots-adjustments (BotInvite.cpp) sends what they show. Requests are ".tofuinvite ..." commands on the core's addon command channel; the answers are addon whispers with the prefix TofuInvite. Entries of one message are joined with "~", fields with "^".
--   LB, LR<name^race^gender^class^level^item level^main role^off role^from^zone>, LE: the list. SB, SM<name> (his own bots), SU<name> (in use by someone else), SP<name> (joining), SC<a|h^class^role^count> (class bots in the group), SE: the state.
-- Who is in the group comes from the client's own roster.

local CMD_PREFIX = "AzerothCore";
local INVITE_PREFIX = "TofuInvite";
local ROW_HEIGHT = 22;
local ICON_SIZE = 18;
local STATE_DELAY = 1;       -- seconds after a roster change before the state is asked again
local FONT = "Fonts\\FRIZQT__.TTF";

local GOLD = {1, 0.82, 0};
local HEADER = {1, 0.85, 0.62};
local WHITE = {0.95, 0.94, 0.90};
local SOFT = {0.73, 0.71, 0.67};
local GREEN = {0.37, 0.88, 0.37};
local YELLOW = {1, 1, 0.4};

local FROM_ACCOUNT, FROM_FRIEND, FROM_GUILD = 1, 2, 4;

local CLASS_ORDER = {1, 2, 3, 4, 5, 6, 7, 8, 9, 11};
local CLASSES = {
	[1] = {token = "WARRIOR", name = "Warrior"},
	[2] = {token = "PALADIN", name = "Paladin"},
	[3] = {token = "HUNTER", name = "Hunter"},
	[4] = {token = "ROGUE", name = "Rogue"},
	[5] = {token = "PRIEST", name = "Priest"},
	[6] = {token = "DEATHKNIGHT", name = "Death Knight"},
	[7] = {token = "SHAMAN", name = "Shaman"},
	[8] = {token = "MAGE", name = "Mage"},
	[9] = {token = "WARLOCK", name = "Warlock"},
	[11] = {token = "DRUID", name = "Druid"},
};
local RACES = {
	[1] = {side = "a", icon = "Human", name = "Human"},
	[2] = {side = "h", icon = "Orc", name = "Orc"},
	[3] = {side = "a", icon = "Dwarf", name = "Dwarf"},
	[4] = {side = "a", icon = "Nightelf", name = "Night Elf"},
	[5] = {side = "h", icon = "Undead", name = "Undead"},
	[6] = {side = "h", icon = "Tauren", name = "Tauren"},
	[7] = {side = "a", icon = "Gnome", name = "Gnome"},
	[8] = {side = "h", icon = "Troll", name = "Troll"},
	[10] = {side = "h", icon = "Bloodelf", name = "Blood Elf"},
	[11] = {side = "a", icon = "Draenei", name = "Draenei"},
};
local SIDES = {
	a = {name = "Alliance", crest = "Interface\\TargetingFrame\\UI-PVP-Alliance"},
	h = {name = "Horde", crest = "Interface\\TargetingFrame\\UI-PVP-Horde"},
};
local CREST_PART = 0.62;     -- the crest fills the top left of its picture
local GROUP_TINT = {0.16, 0.45, 0.18, 0.55};
local JOIN_TINT = {0.50, 0.46, 0.10, 0.50};
local ROLES = {t = "Tank", h = "Healer", m = "mDPS", r = "rDPS", o = "Other", n = "None"};
local ROLE_ORDER = {t = 1, h = 2, m = 3, r = 4, o = 5, n = 6};
-- What the server can roll per class and role (BotInvite.cpp, ROLE_SPECS, those with a chance above 0 in the live playerbots.conf: no Subtlety).
local CLASS_ROLES = {
	{1, "t", "Protection"}, {1, "m", "Arms, Fury"},
	{2, "t", "Protection"}, {2, "h", "Holy"}, {2, "m", "Retribution"},
	{3, "r", "Beast Mastery, Marksmanship, Survival"},
	{4, "m", "Assassination, Combat"},
	{5, "h", "Discipline, Holy"}, {5, "r", "Shadow"},
	{6, "t", "Blood"}, {6, "m", "Frost, Unholy"},
	{7, "h", "Restoration"}, {7, "m", "Enhancement"}, {7, "r", "Elemental"},
	{8, "r", "Arcane, Fire, Frost"},
	{9, "r", "Affliction, Demonology, Destruction"},
	{11, "t", "Feral (bear)"}, {11, "h", "Restoration"}, {11, "m", "Feral (cat)"}, {11, "r", "Balance"},
};

local altWindow, classWindow;
local roster = {};           -- the list, one table per character
local received = false;      -- a list has arrived since login
local incoming, stateIn;     -- the list and the state being received
local mine, used, joining, classCounts = {}, {}, {}, {};
local inGroup = {};
local counter = 0;
local stateDue;

local function Send(command)
	counter = (counter % 9999) + 1;
	SendAddonMessage(CMD_PREFIX, string.format("i%04dtofuinvite %s", counter, command), "WHISPER", UnitName("player"));
end

local function Split(text, mark)
	local out = {};
	for field in string.gmatch(text .. mark, "([^%" .. mark .. "]*)%" .. mark) do
		out[#out + 1] = field;
	end
	return out;
end

local function ReadGroup()
	inGroup = {};
	if (GetNumRaidMembers() > 0) then
		for i = 1, GetNumRaidMembers() do
			local name = GetRaidRosterInfo(i);
			if (name) then
				inGroup[name] = true;
			end
		end
	else
		for i = 1, GetNumPartyMembers() do
			local name = UnitName("party" .. i);
			if (name) then
				inGroup[name] = true;
			end
		end
	end
end

-- Everything that is true of a character, so a guilded alt of his own is under Guild and under Account.
local function FromList(from)
	local list = {};
	if (bit.band(from, FROM_GUILD) > 0) then
		list[#list + 1] = "Guild";
	end
	if (bit.band(from, FROM_FRIEND) > 0) then
		list[#list + 1] = "Friend";
	end
	if (bit.band(from, FROM_ACCOUNT) > 0) then
		list[#list + 1] = "Account";
	end
	if (#list == 0) then
		list[1] = "Other";
	end
	return list;
end

-- None only when neither spec has talents: a missing second spec says nothing about the first.
local function RoleList(main, off)
	local list = {};
	if (main ~= "n") then
		list[#list + 1] = main;
	end
	if (off ~= "n") then
		list[#list + 1] = off;
	end
	if (#list == 0) then
		list[1] = "n";
	end
	return list;
end

local function ClassColor(classId)
	local class = CLASSES[classId];
	local color = class and RAID_CLASS_COLORS[class.token];
	if (color) then
		return {color.r, color.g, color.b};
	end
	return WHITE;
end

-- ---------------- Window parts

local function NewText(parent, size, color, justify)
	local text = parent:CreateFontString(nil, "OVERLAY");
	text:SetFont(FONT, size);
	text:SetTextColor(color[1], color[2], color[3]);
	text:SetJustifyH(justify or "LEFT");
	return text;
end

local function Flat(frame, r, g, b, edge)
	frame:SetBackdrop({bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", tile = false, edgeSize = 1, insets = {left = 1, right = 1, top = 1, bottom = 1}});
	frame:SetBackdropColor(r, g, b, 1);
	frame:SetBackdropBorderColor(edge[1], edge[2], edge[3], 1);
end

local function PaintFilter(button)
	if (button.on) then
		button:SetBackdropColor(0.36, 0.29, 0.07, 1);
		button:SetBackdropBorderColor(1, 0.82, 0, 1);
	else
		button:SetBackdropColor(0.11, 0.11, 0.15, 1);
		button:SetBackdropBorderColor(0.33, 0.32, 0.29, 1);
	end
	local color = button.color or (button.on and {1, 1, 1}) or SOFT;
	button.text:SetTextColor(color[1], color[2], color[3]);
end

-- A lit button shows its rows, a dark one hides them. A character with several values shows when one of them is lit.
local function FilterAllows(window, group, ...)
	local picked = window.filters[group];
	for i = 1, select("#", ...) do
		if (picked[select(i, ...)]) then
			return true;
		end
	end
	return false;
end

-- groups: { {key, label, { {value, text, color}, ... }, dark = {[value] = true}}, ... }; every button not in dark starts lit. Returns the height used.
local function BuildFilters(window, groups, width)
	local y = -44;
	window.filters = {};
	window.filterButtons = {};
	for _, group in ipairs(groups) do
		local key = group[1];
		window.filters[key] = {};
		local label = NewText(window, 12, GOLD);
		label:SetPoint("TOPLEFT", window, "TOPLEFT", 18, y - 5);
		label:SetText(group[2]);
		local x = 76;
		for _, choice in ipairs(group[3]) do
			local button = CreateFrame("Button", nil, window);
			button.text = NewText(button, 12, WHITE, "CENTER");
			button.text:SetPoint("CENTER", button, "CENTER", 0, 0);
			button.text:SetText(choice[2]);
			button.color = choice[3];
			local w = math.ceil(button.text:GetStringWidth() or 40) + 16;
			if (x + w > width - 16) then
				x = 76;
				y = y - 26;
			end
			button:SetWidth(w);
			button:SetHeight(22);
			button:SetPoint("TOPLEFT", window, "TOPLEFT", x, y);
			Flat(button, 0.11, 0.11, 0.15, {0.33, 0.32, 0.29});
			button.on = false;
			button.Pick = function(self, on)
				self.on = on;
				window.filters[key][choice[1]] = on or nil;
				PaintFilter(self);
			end;
			button:RegisterForClicks("LeftButtonUp", "RightButtonUp");
			button:SetScript("OnClick", function(self, click)
				if (click == "RightButton") then
					-- Only this one; the whole row again when it was already the only one.
					local lit = 0;
					for _ in pairs(window.filters[key]) do
						lit = lit + 1;
					end
					local all = self.on and lit == 1;
					for _, other in ipairs(group[3]) do
						window.filterButtons[key .. other[1]]:Pick(all or other[1] == choice[1]);
					end
				else
					self:Pick(not self.on);
				end
				window:Refresh();
			end);
			button:Pick(not (group.dark and group.dark[choice[1]]));
			window.filterButtons[key .. choice[1]] = button;
			x = x + w + 5;
		end
		y = y - 26;
	end
	local hint = NewText(window, 11, SOFT);
	hint:SetPoint("TOPLEFT", window, "TOPLEFT", 76, y - 1);
	hint:SetText("Left-click a filter to show or hide it; right-click to show only that one.");
	return -y + 16;
end

local function SortRows(window, rows)
	local column = window.columns[window.sortColumn];
	local down = window.sortDown;
	table.sort(rows, function(a, b)
		local x, y = column.value(a), column.value(b);
		if (x ~= y) then
			if (down) then
				return x > y;
			end
			return x < y;
		end
		return a.order < b.order;
	end);
end

local function PaintHeaders(window)
	for i, header in ipairs(window.headers) do
		local arrow = "";
		if (i == window.sortColumn) then
			arrow = window.sortDown and " v" or " ^";
		end
		header.text:SetText(window.columns[i].title .. arrow);
	end
end

local function PaintRows(window)
	if (#window.shown == 0 and not window.loading) then
		window.empty:Show();
	else
		window.empty:Hide();
	end
	-- The update first: it moves the offset when the list has become shorter.
	FauxScrollFrame_Update(window.scroll, #window.shown, #window.rows, ROW_HEIGHT);
	local offset = FauxScrollFrame_GetOffset(window.scroll);
	for i, row in ipairs(window.rows) do
		local entry = window.shown[i + offset];
		row.entry = entry;
		if (entry) then
			for c, column in ipairs(window.columns) do
				local cell = row.cells[c];
				local text, color = column.paint(entry, cell.icons);
				if (cell.text) then
					cell.text:SetText(text);
					cell.text:SetTextColor(color[1], color[2], color[3]);
				end
			end
			local tint = window.tint(entry);
			if (tint) then
				row.tint:SetTexture(tint[1], tint[2], tint[3], tint[4]);
				row.tint:Show();
			else
				row.tint:Hide();
			end
			row:Show();
			if (GameTooltip:IsOwned(row)) then
				window.tip(row);
			end
		else
			row:Hide();
		end
	end
end

-- columns: { {title, width, value = sort value, paint = ..., icons = how many pictures (none), text = false for pictures alone, center = true}, ... }
-- paint(entry, icons) draws the pictures and returns the text and its color. window.tint(entry) gives the row's background, or nil.
local function BuildTable(window, top, bottom, width, height)
	local box = CreateFrame("Frame", nil, window);
	box:SetPoint("TOPLEFT", window, "TOPLEFT", 16, -top);
	box:SetWidth(width - 32);
	box:SetHeight(height - top - bottom);
	Flat(box, 0.01, 0.01, 0.02, {0.29, 0.28, 0.25});

	window.empty = NewText(box, 12, SOFT, "CENTER");
	window.empty:SetPoint("TOP", box, "TOP", 0, -40);
	window.empty:SetText("Nothing matches the filters.");
	window.empty:Hide();

	window.headers = {};
	local x = 1;
	for i, column in ipairs(window.columns) do
		local header = CreateFrame("Button", nil, box);
		header:SetPoint("TOPLEFT", box, "TOPLEFT", x, -1);
		header:SetWidth(column.width);
		header:SetHeight(24);
		local back = header:CreateTexture(nil, "BACKGROUND");
		back:SetTexture(0.05, 0.05, 0.07, 1);
		back:SetAllPoints(header);
		header.text = NewText(header, 12, HEADER, column.center and "CENTER" or "LEFT");
		header.text:SetPoint("LEFT", header, "LEFT", column.center and 0 or 6, 0);
		header.text:SetWidth(column.width - (column.center and 0 or 6));
		header:SetScript("OnClick", function()
			if (window.sortColumn == i) then
				window.sortDown = not window.sortDown;
			else
				window.sortColumn = i;
				window.sortDown = false;
			end
			window:Refresh();
		end);
		window.headers[i] = header;
		column.x = x;
		x = x + column.width;
	end

	local count = math.floor((height - top - bottom - 28) / ROW_HEIGHT);
	window.scroll = CreateFrame("ScrollFrame", window:GetName() .. "Scroll", box, "FauxScrollFrameTemplate");
	window.scroll:SetPoint("TOPLEFT", box, "TOPLEFT", 1, -26);
	window.scroll:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT", -26, 3);
	window.scroll:SetScript("OnVerticalScroll", function(self, offset)
		FauxScrollFrame_OnVerticalScroll(self, offset, ROW_HEIGHT, function() PaintRows(window); end);
	end);

	window.rows = {};
	for i = 1, count do
		local row = CreateFrame("Button", nil, box);
		row:SetPoint("TOPLEFT", box, "TOPLEFT", 1, -26 - (i - 1) * ROW_HEIGHT);
		row:SetWidth(width - 32 - 28);
		row:SetHeight(ROW_HEIGHT);
		row:SetFrameLevel(window.scroll:GetFrameLevel() + 2);
		row:RegisterForClicks("LeftButtonUp", "RightButtonUp");
		local light = row:CreateTexture(nil, "HIGHLIGHT");
		light:SetTexture(0.35, 0.33, 0.46, 0.4);
		light:SetAllPoints(row);
		row.tint = row:CreateTexture(nil, "BACKGROUND");
		row.tint:SetAllPoints(row);
		row.tint:Hide();
		row.cells = {};
		for c, column in ipairs(window.columns) do
			local cell = {icons = {}};
			local left = column.x + 5;
			for n = 1, column.icons or 0 do
				local icon = row:CreateTexture(nil, "ARTWORK");
				icon:SetWidth(ICON_SIZE);
				icon:SetHeight(ICON_SIZE);
				if (column.center) then
					icon:SetPoint("CENTER", row, "LEFT", column.x + column.width / 2, 0);
				else
					icon:SetPoint("LEFT", row, "LEFT", left, 0);
					left = left + ICON_SIZE + 3;
				end
				cell.icons[n] = icon;
			end
			if (column.text ~= false) then
				cell.text = NewText(row, 12, WHITE, column.center and "CENTER" or "LEFT");
				if (column.center) then
					cell.text:SetPoint("LEFT", row, "LEFT", column.x, 0);
					cell.text:SetWidth(column.width);
				else
					if (#cell.icons > 0) then
						left = left + 3;
					end
					cell.text:SetPoint("LEFT", row, "LEFT", left, 0);
					cell.text:SetWidth(column.x + column.width - 3 - left);
				end
				cell.text:SetHeight(ROW_HEIGHT);
			end
			row.cells[c] = cell;
		end
		row:SetScript("OnClick", function(self, button)
			if (self.entry) then
				window.click(self.entry, button);
			end
		end);
		row:SetScript("OnEnter", function(self) window.tip(self); end);
		row:SetScript("OnLeave", function() GameTooltip:Hide(); end);
		row:Hide();
		window.rows[i] = row;
	end
end

local function BuildWindow(name, title, width, height, footer)
	local window = CreateFrame("Frame", name, UIParent);
	window:SetWidth(width);
	window:SetHeight(height);
	window:SetPoint("CENTER", UIParent, "CENTER", 0, 0);
	window:SetFrameStrata("HIGH");
	window:SetToplevel(true);
	window:SetMovable(true);
	window:SetClampedToScreen(true);
	window:EnableMouse(true);
	window:RegisterForDrag("LeftButton");
	window:SetScript("OnDragStart", function(self) self:StartMoving(); end);
	window:SetScript("OnDragStop", function(self) self:StopMovingOrSizing(); end);
	window:SetBackdrop({bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", tile = false, edgeSize = 16, insets = {left = 4, right = 4, top = 4, bottom = 4}});
	window:SetBackdropColor(0.07, 0.07, 0.10, 0.97);
	window:SetBackdropBorderColor(0.6, 0.58, 0.54, 1);

	local heading = NewText(window, 17, GOLD);
	heading:SetPoint("TOPLEFT", window, "TOPLEFT", 18, -14);
	heading:SetText(title);
	local close = CreateFrame("Button", nil, window, "UIPanelCloseButton");
	close:SetPoint("TOPRIGHT", window, "TOPRIGHT", -4, -4);
	close:SetScript("OnClick", function() window:Hide(); end);
	window.summary = NewText(window, 12, SOFT, "RIGHT");
	window.summary:SetPoint("TOPRIGHT", window, "TOPRIGHT", -40, -17);
	window.footer = NewText(window, 12, SOFT);
	window.footer:SetPoint("BOTTOMLEFT", window, "BOTTOMLEFT", 18, 14);
	window.footer:SetText(footer);
	window:Hide();
	table.insert(UISpecialFrames, name); -- Escape closes it
	return window;
end

-- The same look for other windows (AutoBehaviors.lua).
TofuBotWindowParts = {Text = NewText, Flat = Flat, Window = BuildWindow};

local function SetIcon(texture, path)
	texture:SetTexture(path);
	texture:SetTexCoord(0.08, 0.92, 0.08, 0.92);
end

local function SetClassIcon(texture, classId)
	local coords = CLASSES[classId] and CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[CLASSES[classId].token];
	if (coords) then
		texture:SetTexture("Interface\\Glues\\CharacterCreate\\UI-CharacterCreate-Classes");
		texture:SetTexCoord(coords[1], coords[2], coords[3], coords[4]);
	else
		texture:SetTexture(nil);
	end
end

local function SetCrest(texture, side)
	texture:SetTexture(SIDES[side].crest);
	texture:SetTexCoord(0, CREST_PART, 0, CREST_PART);
end

local function SetRaceIcon(texture, race, gender)
	SetIcon(texture, "Interface\\Icons\\Achievement_Character_" .. RACES[race].icon .. (gender == 1 and "_Female" or "_Male"));
end

local function ClassChoices()
	local choices = {};
	for _, id in ipairs(CLASS_ORDER) do
		choices[#choices + 1] = {id, CLASSES[id].name, ClassColor(id)};
	end
	return choices;
end

-- The faction row starts with only his own faction lit.
local function OtherSide()
	return {[UnitFactionGroup("player") == "Horde" and "a" or "h"] = true};
end

local SIDE_CHOICES = {{"a", "Alliance"}, {"h", "Horde"}};
local ROLE_CHOICES = {{"t", "Tank"}, {"h", "Healer"}, {"m", "mDPS"}, {"r", "rDPS"}};
local ALT_ROLE_CHOICES = {{"t", "Tank"}, {"h", "Healer"}, {"m", "mDPS"}, {"r", "rDPS"}, {"o", "Other"}, {"n", "None"}};

-- ---------------- Invite Altbots

local function BuildAltWindow()
	local width, height = 900, 640;
	local window = BuildWindow("TofuBotInviteAltbots", "Invite Altbots", width, height, "Left-click to log in and invite; right-click to uninvite and log out.");
	altWindow = window;

	local legend = NewText(window, 12, WHITE, "RIGHT");
	legend:SetPoint("BOTTOMRIGHT", window, "BOTTOMRIGHT", -18, 14);
	legend:SetText("Row color:   |cff5fe05fIn your group|r   |cffffff66Joining|r");

	window.columns = {
		{title = "Class", width = 56, icons = 2, text = false, value = function(e) return e.className .. " " .. e.raceName; end, paint = function(e, icons)
			SetRaceIcon(icons[1], e.race, e.gender);
			SetClassIcon(icons[2], e.classId);
		end},
		{title = "Character", width = 140, value = function(e) return e.name; end, paint = function(e) return e.name, ClassColor(e.classId); end},
		{title = "Faction", width = 66, center = true, icons = 1, text = false, value = function(e) return e.side; end, paint = function(e, icons) SetCrest(icons[1], e.side); end},
		{title = "Level", width = 56, center = true, value = function(e) return e.level; end, paint = function(e) return e.level, WHITE; end},
		{title = "iLevel", width = 62, center = true, value = function(e) return e.itemLevel; end, paint = function(e) return e.itemLevel, WHITE; end},
		{title = "Main", width = 66, center = true, value = function(e) return ROLE_ORDER[e.main]; end, paint = function(e) return ROLES[e.main], WHITE; end},
		{title = "Off", width = 66, center = true, value = function(e) return ROLE_ORDER[e.off]; end, paint = function(e) return e.off ~= "n" and ROLES[e.off] or "", SOFT; end},
		{title = "From", width = 140, value = function(e) return e.fromText; end, paint = function(e) return e.fromText, SOFT; end},
		{title = "Zone", width = 188, value = function(e) return e.zone; end, paint = function(e) return e.zone, SOFT; end},
	};
	window.tint = function(e)
		if (inGroup[e.name]) then
			return GROUP_TINT;
		elseif (joining[e.name]) then
			return JOIN_TINT;
		end
	end;
	window.sortColumn = 2;
	window.sortDown = false;
	window.shown = {};

	local top = BuildFilters(window, {
		{"side", "Faction", SIDE_CHOICES, dark = OtherSide()},
		{"from", "From", {{"Guild", "Guild"}, {"Friend", "Friend"}, {"Account", "Account"}, {"Other", "Other"}}, dark = {Friend = true, Account = true, Other = true}},
		{"class", "Class", ClassChoices()},
		{"role", "Role", ALT_ROLE_CHOICES, dark = {o = true, n = true}},
	}, width);
	window.tip = function(row)
		local e = row.entry;
		if (not e) then
			return;
		end
		local color = ClassColor(e.classId);
		GameTooltip:SetOwner(row, "ANCHOR_CURSOR");
		GameTooltip:ClearLines();
		GameTooltip:AddLine(e.name, color[1], color[2], color[3]);
		GameTooltip:AddLine("Level " .. e.level .. " " .. e.raceName .. " " .. e.className .. ", " .. SIDES[e.side].name, 1, 1, 1);
		local state = "Offline.";
		if (inGroup[e.name]) then
			state = "In your group.";
		elseif (joining[e.name]) then
			state = "Logging in or joining.";
		elseif (mine[e.name]) then
			state = "Online as your bot, not in your group.";
		end
		GameTooltip:AddLine(state, 0.7, 0.7, 0.7);
		GameTooltip:Show();
	end;
	window.click = function(e, button)
		if (button == "RightButton") then
			if (inGroup[e.name] or mine[e.name] or joining[e.name]) then
				Send("remove " .. e.name);
			end
		elseif (not joining[e.name]) then
			Send("add " .. e.name);
		end
	end;
	BuildTable(window, top + 8, 38, width, height);

	window.Refresh = function(self)
		self.shown = {};
		local grouped = 0;
		for _, e in ipairs(roster) do
			if (inGroup[e.name] and not used[e.name]) then
				grouped = grouped + 1;
			end
			if (not used[e.name] and FilterAllows(self, "side", e.side) and FilterAllows(self, "from", unpack(e.from)) and FilterAllows(self, "class", e.classId) and FilterAllows(self, "role", unpack(e.roles))) then
				table.insert(self.shown, e);
			end
		end
		SortRows(self, self.shown);
		PaintHeaders(self);
		self.loading = not received;
		PaintRows(self);
		if (received) then
			self.summary:SetText(#self.shown .. " shown, " .. grouped .. " in your group");
		else
			self.summary:SetText("Loading...");
		end
	end;
	window:SetScript("OnShow", function(self)
		ReadGroup();
		Send("list");
		self:Refresh();
	end);
end

-- ---------------- Invite ClassBots

local function BuildClassWindow()
	local width, height = 640, 640;
	local window = BuildWindow("TofuBotInviteClassBot", "Invite ClassBots", width, height, "Left-click to invite a bot of that class and role, at your level, with random gear.");
	classWindow = window;

	local function Count(e)
		return classCounts[e.side .. "^" .. e.classId .. "^" .. e.role] or 0;
	end
	window.columns = {
		{title = "Class", width = 140, icons = 1, value = function(e) return e.className; end, paint = function(e, icons)
			SetClassIcon(icons[1], e.classId);
			return e.className, ClassColor(e.classId);
		end},
		{title = "Faction", width = 66, center = true, icons = 1, text = false, value = function(e) return e.side; end, paint = function(e, icons) SetCrest(icons[1], e.side); end},
		{title = "Role", width = 64, center = true, value = function(e) return ROLE_ORDER[e.role]; end, paint = function(e) return ROLES[e.role], WHITE; end},
		{title = "Spec it can roll", width = 240, value = function(e) return e.specs; end, paint = function(e) return e.specs, SOFT; end},
		{title = "In group", width = 70, center = true, value = Count, paint = function(e)
			local count = Count(e);
			return count > 0 and count or "", GREEN;
		end},
	};
	window.tint = function(e) return Count(e) > 0 and GROUP_TINT or nil; end;
	window.sortColumn = 1;
	window.sortDown = false;
	window.shown = {};
	window.entries = {};
	for _, side in ipairs({"a", "h"}) do
		for _, row in ipairs(CLASS_ROLES) do
			table.insert(window.entries, {side = side, classId = row[1], className = CLASSES[row[1]].name, role = row[2], specs = row[3], order = #window.entries + 1});
		end
	end

	local top = BuildFilters(window, {
		{"side", "Faction", SIDE_CHOICES, dark = OtherSide()},
		{"class", "Class", ClassChoices()},
		{"role", "Role", ROLE_CHOICES},
	}, width);
	window.tip = function(row)
		local e = row.entry;
		if (not e) then
			return;
		end
		local color = ClassColor(e.classId);
		GameTooltip:SetOwner(row, "ANCHOR_CURSOR");
		GameTooltip:ClearLines();
		GameTooltip:AddLine(e.className .. ", " .. ROLES[e.role], color[1], color[2], color[3]);
		GameTooltip:AddLine("Rolls " .. e.specs .. ".", 1, 1, 1);
		GameTooltip:AddLine("Uninvite a class bot to log it out.", 0.7, 0.7, 0.7);
		GameTooltip:Show();
	end;
	window.click = function(e, button)
		if (button == "LeftButton") then
			Send("class " .. e.side .. " " .. e.classId .. " " .. e.role);
		end
	end;
	BuildTable(window, top + 8, 38, width, height);

	window.Refresh = function(self)
		self.shown = {};
		local total = 0;
		for _, count in pairs(classCounts) do
			total = total + count;
		end
		for _, e in ipairs(self.entries) do
			if (FilterAllows(self, "side", e.side) and FilterAllows(self, "class", e.classId) and FilterAllows(self, "role", e.role)) then
				table.insert(self.shown, e);
			end
		end
		SortRows(self, self.shown);
		PaintHeaders(self);
		PaintRows(self);
		self.summary:SetText(total .. " in your group");
	end;
	window:SetScript("OnShow", function(self)
		Send("state");
		self:Refresh();
	end);
end

-- ---------------- Server answers and events

local function RefreshShown()
	if (altWindow and altWindow:IsShown()) then
		altWindow:Refresh();
	end
	if (classWindow and classWindow:IsShown()) then
		classWindow:Refresh();
	end
end

local function AddCharacters(body)
	for _, text in ipairs(Split(body, "~")) do
		local f = Split(text, "^");
		local race, classId = tonumber(f[2]), tonumber(f[4]);
		local from = FromList(tonumber(f[9]) or 0);
		local main, off = ROLES[f[7]] and f[7] or "n", ROLES[f[8]] and f[8] or "n";
		if (#f >= 10 and RACES[race] and CLASSES[classId]) then
			table.insert(incoming, {
				name = f[1], race = race, raceName = RACES[race].name, side = RACES[race].side, gender = tonumber(f[3]) or 0,
				classId = classId, className = CLASSES[classId].name, level = tonumber(f[5]) or 0, itemLevel = tonumber(f[6]) or 0,
				main = main, off = off, roles = RoleList(main, off), from = from, fromText = table.concat(from, ", "), zone = f[10],
			});
		end
	end
end

local function OnServerMessage(message)
	local kind, body = string.sub(message, 1, 2), string.sub(message, 3);
	if (kind == "LB") then
		incoming = {};
	elseif (kind == "LR" and incoming) then
		AddCharacters(body);
	elseif (kind == "LE" and incoming) then
		table.sort(incoming, function(a, b) return a.name < b.name; end);
		for i, e in ipairs(incoming) do
			e.order = i;
		end
		roster, incoming, received = incoming, nil, true;
		RefreshShown();
	elseif (kind == "SB") then
		stateIn = {SM = {}, SU = {}, SP = {}, SC = {}};
	elseif (kind == "SE" and stateIn) then
		mine, used, joining, classCounts, stateIn = stateIn.SM, stateIn.SU, stateIn.SP, stateIn.SC, nil;
		ReadGroup();
		RefreshShown();
	elseif (kind == "SC" and stateIn) then
		for _, text in ipairs(Split(body, "~")) do
			local key, count = string.match(text, "^(.+)%^(%d+)$");
			if (key) then
				stateIn.SC[key] = tonumber(count);
			end
		end
	elseif (stateIn and stateIn[kind]) then
		for _, name in ipairs(Split(body, "~")) do
			stateIn[kind][name] = true;
		end
	end
end

local watcher = CreateFrame("Frame", "TofuBotInviteWatcher", UIParent);
watcher:RegisterEvent("CHAT_MSG_ADDON");
watcher:RegisterEvent("PARTY_MEMBERS_CHANGED");
watcher:RegisterEvent("RAID_ROSTER_UPDATE");
watcher:SetScript("OnEvent", function(self, event, prefix, message, channel, sender)
	if (event == "CHAT_MSG_ADDON") then
		if (prefix == INVITE_PREFIX and message and sender == UnitName("player")) then
			OnServerMessage(message);
		end
		return;
	end
	if ((altWindow and altWindow:IsShown()) or (classWindow and classWindow:IsShown())) then
		ReadGroup();
		RefreshShown();
		stateDue = GetTime() + STATE_DELAY;
	end
end);
watcher:SetScript("OnUpdate", function()
	if (stateDue and GetTime() >= stateDue) then
		stateDue = nil;
		Send("state");
	end
end);

-- ---------------- Used by the bar

local function Toggle(window)
	if (window:IsShown()) then
		window:Hide();
	else
		window:Show();
	end
end

function CommandShowInviteAltbots()
	if (not altWindow) then
		BuildAltWindow();
	end
	Toggle(altWindow);
end

function CommandShowInviteClassBot()
	if (not classWindow) then
		BuildClassWindow();
	end
	Toggle(classWindow);
end

function TofuBotHideInviteWindows()
	if (altWindow) then
		altWindow:Hide();
	end
	if (classWindow) then
		classWindow:Hide();
	end
end

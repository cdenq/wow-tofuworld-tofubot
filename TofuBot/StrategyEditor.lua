-- The Strategy Editor (Tofu Worldview): the job and the role of one of your bots, or of all your bots of one class.
-- The server's mod-tofubots-adjustments (BotEditor.cpp) keeps the settings. Requests are ".tofuedit state", ".tofuedit set <job|role> <word> <scope>", and ".tofuedit reset <scope>" on the core's addon command channel; the scope is a bot's name or "class<class ID>". The answer to each is an addon whisper with the prefix TofuEdit: B, R<name>^<class ID>^<job>^<setting>^<talents' role>^<jobs it can have>^<roles it can play>^<1 when the job decides the role>~..., E. Jobs are n, d, and g; roles a (Auto), t, h, m, and r.

local CMD_PREFIX = "AzerothCore";
local EDIT_PREFIX = "TofuEdit";
local WIDTH, HEIGHT = 640, 452;
local LIST_WIDTH = 190;
local LIST_TOP, LIST_ROW, LIST_ROWS = 48, 20, 18;
local PANEL_X = LIST_WIDTH + 34;
local PANEL_WIDTH = WIDTH - PANEL_X - 18;
local ANSWER_WAIT = 4;       -- seconds without an answer before the window says so
local ROSTER_DELAY = 1;      -- seconds after a roster change before the state is asked again
local MAX_NAMES = 4;         -- more names than this are counted

local GOLD = {1, 0.82, 0};
local WHITE = {0.95, 0.94, 0.90};
local GREY = {0.50, 0.49, 0.46};
local SOFT = {0.73, 0.71, 0.67};
local YELLOW = {1, 1, 0.4};

local CLASS_ORDER = {1, 2, 3, 4, 5, 6, 7, 8, 9, 11};
local CLASSES = {
	[1] = {"WARRIOR", "Warriors"}, [2] = {"PALADIN", "Paladins"}, [3] = {"HUNTER", "Hunters"}, [4] = {"ROGUE", "Rogues"}, [5] = {"PRIEST", "Priests"},
	[6] = {"DEATHKNIGHT", "Death Knights"}, [7] = {"SHAMAN", "Shamans"}, [8] = {"MAGE", "Mages"}, [9] = {"WARLOCK", "Warlocks"}, [11] = {"DRUID", "Druids"},
};

local JOBS = {
	{key = "n", word = "normal", title = "Normal", help = "Follows, loots, buffs, and fights with its usual rotation."},
	{key = "d", word = "dailies", title = "Dailies", help = "Adds an opener and fight rules for quest mobs. Frost and Unholy death knights use a rotation made for dailies. For quest mobs, set the stance Driven."},
	{key = "g", word = "gathering", title = "Gathering", help = "Stays mounted and rides on through fights unless you fight on foot. On Round Up it takes mobs that can be skinned first.", none = "Paladins only."},
};
local ROLES = {
	{key = "a", word = "auto", title = "Auto", help = "Follows each bot's talents."},
	{key = "t", word = "tank", title = "Tank", help = "Holds the enemies' attention."},
	{key = "h", word = "healer", title = "Healer", help = "Heals and cures the group."},
	{key = "m", word = "melee", title = "Melee DPS", help = "Deals damage up close."},
	{key = "r", word = "ranged", title = "Ranged DPS", help = "Deals damage from a distance."},
};

local window;
local bots = {};             -- the last state, by name order
local incoming;
local chosen;                -- {name = ...} or {class = ID}
local answered = false;
local askedAt, rosterDue;
local counter = 0;
local offset = 0;            -- lines of the list scrolled past

local function Send(command)
	counter = (counter % 9999) + 1;
	SendAddonMessage(CMD_PREFIX, string.format("i%04dtofuedit %s", counter, command), "WHISPER", UnitName("player"));
	askedAt = GetTime();
end

local function Titled(list, key)
	for _, entry in ipairs(list) do
		if (entry.key == key) then
			return entry.title;
		end
	end
	return "";
end

local function ClassColor(class)
	local color = CLASSES[class] and RAID_CLASS_COLORS[CLASSES[class][1]];
	return color and {color.r, color.g, color.b} or WHITE;
end

local function Picked()
	local list = {};
	for _, bot in ipairs(bots) do
		if (chosen and (bot.name == chosen.name or bot.class == chosen.class)) then
			table.insert(list, bot);
		end
	end
	return list;
end

local function Scope()
	return chosen.name or ("class" .. chosen.class);
end

-- The value all of them share, or nil.
local function Shared(list, field)
	local value = list[1] and list[1][field];
	for _, bot in ipairs(list) do
		if (bot[field] ~= value) then
			return nil;
		end
	end
	return value;
end

-- How many of them can have it.
local function Offered(list, field, key)
	local count = 0;
	for _, bot in ipairs(list) do
		if (string.find(bot[field], key, 1, true)) then
			count = count + 1;
		end
	end
	return count;
end

local function JoinNames(names)
	local count = #names;
	if (count > MAX_NAMES) then
		return table.concat(names, ", ", 1, MAX_NAMES - 1) .. ", and " .. (count - MAX_NAMES + 1) .. " more";
	elseif (count > 2) then
		return table.concat(names, ", ", 1, count - 1) .. ", and " .. names[count];
	end
	return table.concat(names, " and ");
end

local function NamesWhere(list, test)
	local names = {};
	for _, bot in ipairs(list) do
		if (test(bot)) then
			table.insert(names, bot.name);
		end
	end
	return names;
end

local function RoleText(bot)
	if (bot.role == "a") then
		return Titled(ROLES, bot.found) .. " (Auto)";
	elseif (bot.held) then
		return Titled(ROLES, bot.role) .. " (waits for Normal)";
	end
	return Titled(ROLES, bot.role);
end

-- ---------------- Painting

local function PaintChoice(button, lit, can)
	if (lit) then
		button:SetBackdropColor(0.36, 0.29, 0.07, 1);
		button:SetBackdropBorderColor(1, 0.82, 0, 1);
	else
		button:SetBackdropColor(0.11, 0.11, 0.15, 1);
		button:SetBackdropBorderColor(0.33, 0.32, 0.29, 1);
	end
	local color = (not can and GREY) or (lit and {1, 1, 1}) or SOFT;
	button.text:SetTextColor(color[1], color[2], color[3]);
	button.can = can;
end

local function ListLines()
	local lines = {};
	for _, class in ipairs(CLASS_ORDER) do
		local own = {};
		for _, bot in ipairs(bots) do
			if (bot.class == class) then
				table.insert(own, bot);
			end
		end
		if (#own > 0) then
			table.insert(lines, {class = class, text = "All " .. CLASSES[class][2] .. " (" .. #own .. ")"});
			for _, bot in ipairs(own) do
				table.insert(lines, {bot = bot, class = class, text = bot.name});
			end
		end
	end
	return lines;
end

local function PaintList()
	local lines = ListLines();
	offset = math.max(0, math.min(offset, #lines - LIST_ROWS));
	for i, row in ipairs(window.rows) do
		local line = lines[i + offset];
		row.line = line;
		if (line) then
			local color = line.bot and WHITE or ClassColor(line.class);
			row.text:SetText(line.text);
			row.text:SetTextColor(color[1], color[2], color[3]);
			row.text:SetPoint("LEFT", row, "LEFT", line.bot and 18 or 6, 0);
			local lit = chosen and ((line.bot and chosen.name == line.bot.name) or (not line.bot and chosen.class == line.class));
			row.back:SetTexture(0.36, 0.29, 0.07, lit and 1 or 0);
			row:Show();
		else
			row:Hide();
		end
	end
	local more = "";
	if (#lines > LIST_ROWS) then
		more = "Scroll for more";
	end
	window.more:SetText(more);
end

local function PaintPanel()
	local list = Picked();
	local job, role = Shared(list, "job"), Shared(list, "role");
	for _, button in ipairs(window.jobs) do
		PaintChoice(button, button.data.key == job, Offered(list, "jobs", button.data.key) > 0);
	end
	for _, button in ipairs(window.roles) do
		PaintChoice(button, button.data.key == role, Offered(list, "roles", button.data.key) > 0);
	end
	if (#list == 0) then
		window.who:SetText("");
		window.status:SetText("");
		window.jobNote:SetText("");
		window.roleNote:SetText("");
		window.reset:Hide();
		return;
	end
	window.reset:Show();

	local color = ClassColor(list[1].class);
	window.who:SetTextColor(color[1], color[2], color[3]);
	window.who:SetText(chosen.name or ("All " .. CLASSES[chosen.class][2] .. " (" .. #list .. ")"));
	if (#list == 1) then
		window.status:SetText(Titled(JOBS, list[1].job) .. "  |  " .. RoleText(list[1]));
	else
		window.status:SetText("What you set here goes to all of them.");
	end

	local jobNote, jobColor = "", SOFT;
	if (job) then
		for _, entry in ipairs(JOBS) do
			if (entry.key == job) then
				jobNote = entry.help;
			end
		end
	else
		local parts = {};
		for _, entry in ipairs(JOBS) do
			local names = NamesWhere(list, function(bot) return bot.job == entry.key; end);
			if (#names > 0) then
				table.insert(parts, entry.title .. ": " .. JoinNames(names) .. ".");
			end
		end
		jobNote, jobColor = "Mixed. " .. table.concat(parts, " "), YELLOW;
	end
	window.jobNote:SetText(jobNote);
	window.jobNote:SetTextColor(jobColor[1], jobColor[2], jobColor[3]);

	local roleNote, roleColor = "", SOFT;
	local held = NamesWhere(list, function(bot) return bot.held and bot.role ~= "a"; end);
	local off = NamesWhere(list, function(bot) return bot.role ~= "a" and bot.role ~= bot.found; end);
	if (not role) then
		local parts = {};
		for _, entry in ipairs(ROLES) do
			local names = NamesWhere(list, function(bot) return bot.role == entry.key; end);
			if (#names > 0) then
				table.insert(parts, entry.title .. ": " .. JoinNames(names) .. ".");
			end
		end
		roleNote, roleColor = "Mixed. " .. table.concat(parts, " "), YELLOW;
	elseif (role == "a") then
		roleNote = "Follows the talents. Talents and gear are never changed here.";
	elseif (#held > 0) then
		roleNote, roleColor = JoinNames(held) .. (#held == 1 and " is" or " are") .. " on Dailies, which has a rotation of its own. The role starts when the job is Normal again.", YELLOW;
	elseif (#off > 0) then
		roleNote, roleColor = "The talents of " .. JoinNames(off) .. " are for another role. Talents and gear stay as they are, so expect weak results.", YELLOW;
	else
		roleNote = "Fits the talents. It stays on this role even if you change them.";
	end
	window.roleNote:SetText(roleNote);
	window.roleNote:SetTextColor(roleColor[1], roleColor[2], roleColor[3]);
end

local function Refresh()
	if (chosen and #Picked() == 0) then
		chosen = nil; -- that bot, or the last of that class, is gone
	end
	if (not chosen and bots[1]) then
		local first = ListLines()[1];
		chosen = {class = first.class};
	end
	if (not answered) then
		window.empty:SetText("Loading...");
	else
		window.empty:SetText(#bots == 0 and "You have no bots of your own in the group." or "");
	end
	PaintList();
	PaintPanel();
end

-- ---------------- Clicks

local function ClickLine(row)
	if (not row.line) then
		return;
	end
	chosen = row.line.bot and {name = row.line.bot.name} or {class = row.line.class};
	Refresh();
end

local function ClickChoice(button)
	if (button.can and chosen) then
		Send("set " .. button.kind .. " " .. button.data.word .. " " .. Scope());
	end
end

local function EnterChoice(button)
	local list = Picked();
	local data = button.data;
	GameTooltip:SetOwner(button, "ANCHOR_TOPRIGHT");
	GameTooltip:AddLine(data.title, 1, 0.82, 0, 1);
	GameTooltip:AddLine(data.help, 1, 1, 1, 1);
	local can = Offered(list, button.kind == "job" and "jobs" or "roles", data.key);
	if (#list > 0 and can == 0) then
		GameTooltip:AddLine(data.none or "This class cannot play it, or does not know the spells for it yet.", 1, 0.3, 0.3, 1);
	elseif (can < #list) then
		GameTooltip:AddLine("Only " .. can .. " of these " .. #list .. " bots can.", 1, 1, 0.4, 1);
	end
	if (can > 0) then
		GameTooltip:AddLine("Left-click to set it.", 0.65, 0.55, 0, 1);
	end
	GameTooltip:Show();
end

local function HideTip()
	GameTooltip:Hide();
end

-- ---------------- The window

local function BuildChoices(parts, list, kind, y, perRow)
	local buttons = {};
	local gap = 6;
	local width = math.floor((PANEL_WIDTH - (perRow - 1) * gap) / perRow);
	for i, data in ipairs(list) do
		local button = CreateFrame("Button", nil, window);
		button.data = data;
		button.kind = kind;
		button:SetWidth(width);
		button:SetHeight(26);
		button:SetPoint("TOPLEFT", window, "TOPLEFT", PANEL_X + ((i - 1) % perRow) * (width + gap), y - math.floor((i - 1) / perRow) * 32);
		parts.Flat(button, 0.11, 0.11, 0.15, {0.33, 0.32, 0.29});
		button.text = parts.Text(button, 12, WHITE, "CENTER");
		button.text:SetPoint("CENTER", button, "CENTER", 0, 0);
		button.text:SetText(data.title);
		button:SetScript("OnClick", ClickChoice);
		button:SetScript("OnEnter", EnterChoice);
		button:SetScript("OnLeave", HideTip);
		buttons[i] = button;
	end
	return buttons;
end

local function PanelText(parts, size, color, y, height)
	local text = parts.Text(window, size, color);
	text:SetPoint("TOPLEFT", window, "TOPLEFT", PANEL_X, y);
	text:SetWidth(PANEL_WIDTH);
	if (height) then
		text:SetHeight(height);
		text:SetJustifyV("TOP");
	end
	return text;
end

local function Build()
	local parts = TofuBotWindowParts;
	window = parts.Window("TofuBotStrategyEditor", "Strategy Editor", WIDTH, HEIGHT, "Click a class to set all of its bots, or a name to set one bot.");

	local box = CreateFrame("Frame", nil, window);
	box:SetPoint("TOPLEFT", window, "TOPLEFT", 16, -LIST_TOP);
	box:SetWidth(LIST_WIDTH);
	box:SetHeight(LIST_ROWS * LIST_ROW + 4);
	parts.Flat(box, 0.04, 0.04, 0.07, {0.29, 0.28, 0.25});
	box:EnableMouseWheel(true);
	box:SetScript("OnMouseWheel", function(self, delta)
		offset = offset - delta * 3;
		PaintList();
	end);
	window.rows = {};
	for i = 1, LIST_ROWS do
		local row = CreateFrame("Button", nil, box);
		row:SetPoint("TOPLEFT", box, "TOPLEFT", 2, -2 - (i - 1) * LIST_ROW);
		row:SetWidth(LIST_WIDTH - 4);
		row:SetHeight(LIST_ROW);
		row.back = row:CreateTexture(nil, "BACKGROUND");
		row.back:SetAllPoints(row);
		local light = row:CreateTexture(nil, "HIGHLIGHT");
		light:SetTexture(0.35, 0.33, 0.46, 0.4);
		light:SetAllPoints(row);
		row.text = parts.Text(row, 12, WHITE);
		row:SetScript("OnClick", ClickLine);
		window.rows[i] = row;
	end
	window.more = parts.Text(window, 11, SOFT, "RIGHT");
	window.more:SetPoint("BOTTOMRIGHT", box, "TOPRIGHT", 0, 3);

	window.empty = PanelText(parts, 12, SOFT, -52);
	window.who = PanelText(parts, 16, WHITE, -50);
	window.status = PanelText(parts, 12, SOFT, -72);
	PanelText(parts, 13, GOLD, -100):SetText("Job");
	window.jobs = BuildChoices(parts, JOBS, "job", -120, 3);
	window.jobNote = PanelText(parts, 12, SOFT, -154, 58);
	PanelText(parts, 13, GOLD, -220):SetText("Role");
	window.roles = BuildChoices(parts, ROLES, "role", -240, 3);
	window.roleNote = PanelText(parts, 12, SOFT, -306, 58);

	local reset = CreateFrame("Button", nil, window);
	reset:SetWidth(150);
	reset:SetHeight(26);
	reset:SetPoint("TOPLEFT", window, "TOPLEFT", PANEL_X, -378);
	parts.Flat(reset, 0.11, 0.11, 0.15, {0.43, 0.42, 0.38});
	reset.text = parts.Text(reset, 12, WHITE, "CENTER");
	reset.text:SetPoint("CENTER", reset, "CENTER", 0, 0);
	reset.text:SetText("Reset to Defaults");
	reset:SetScript("OnClick", function()
		if (chosen) then
			Send("reset " .. Scope());
		end
	end);
	reset:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOPRIGHT");
		GameTooltip:AddLine("Reset to Defaults", 1, 0.82, 0, 1);
		GameTooltip:AddLine("Job Normal, role Auto, stance Defensive, and Follow.", 1, 1, 1, 1);
		GameTooltip:AddLine("Also clears older strategy changes saved for the bot.", 0.6, 0.6, 0.6, 1);
		GameTooltip:Show();
	end);
	reset:SetScript("OnLeave", HideTip);
	window.reset = reset;

	window:SetScript("OnUpdate", function()
		local now = GetTime();
		if (rosterDue and now >= rosterDue) then
			rosterDue = nil;
			Send("state");
		end
		if (askedAt and now - askedAt > ANSWER_WAIT) then
			askedAt = nil;
			if (not answered) then
				window.empty:SetText("The server did not answer.");
			end
		end
	end);
end

local function OnServerMessage(message)
	local kind, body = string.sub(message, 1, 1), string.sub(message, 2);
	if (kind == "B") then
		incoming = {};
	elseif (kind == "R" and incoming) then
		for name, class, job, role, found, jobs, roles, held in string.gmatch(body, "([^~%^]+)%^(%d+)%^(%a)%^(%a)%^(%a)%^(%a+)%^(%a+)%^(%d)") do
			table.insert(incoming, {name = name, class = tonumber(class), job = job, role = role, found = found, jobs = jobs, roles = roles, held = held == "1"});
		end
	elseif (kind == "E" and incoming) then
		bots, incoming, answered, askedAt = incoming, nil, true, nil;
		if (window and window:IsShown()) then
			Refresh();
		end
	end
end

local watcher = CreateFrame("Frame", "TofuBotEditorWatcher", UIParent);
watcher:RegisterEvent("CHAT_MSG_ADDON");
watcher:RegisterEvent("PARTY_MEMBERS_CHANGED");
watcher:RegisterEvent("RAID_ROSTER_UPDATE");
watcher:SetScript("OnEvent", function(self, event, prefix, message, channel, sender)
	if (event == "CHAT_MSG_ADDON") then
		if (prefix == EDIT_PREFIX and message and sender == UnitName("player")) then
			OnServerMessage(message);
		end
	elseif (window and window:IsShown()) then
		rosterDue = GetTime() + ROSTER_DELAY;
	end
end);

-- ---------------- Used by the bar

-- Opens on the targeted bot; without one, on what was chosen last, or the first class.
function CommandShowStrategyEditor()
	if (GetNumPartyMembers() == 0 and GetNumRaidMembers() == 0) then
		DisplayInfomation("You are not in a group with any bots.");
		return;
	end
	local target = TofuBotTargetIsGroupBot() and UnitName("target") or nil;
	if (window and window:IsShown() and (target == nil or (chosen and chosen.name == target))) then
		window:Hide();
		return;
	end
	if (not window) then
		Build();
	end
	if (target) then
		chosen = {name = target};
	end
	bots, answered, incoming, rosterDue, offset = {}, false, nil, nil, 0;
	local keep = chosen;
	Send("state");
	Refresh();
	chosen = keep; -- the state has not arrived yet, so nothing is gone
	window:Show();
end

function TofuBotHideStrategyEditor()
	if (window) then
		window:Hide();
	end
end

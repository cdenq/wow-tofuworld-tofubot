-- The Cast Spells window (Tofu Worldview): the spellbook of one of your bots. A click makes that bot cast a spell that needs no target; the rest can be shown to read.
-- The server's mod-tofubots-adjustments (BotSpellbook.cpp) sends the book. The request is ".tofuspell list <name>" on the core's addon command channel; the answer is addon whispers with the prefix TofuSpell: B<name>, T<tab>^<title>, R<spell>^<tab>^<kind>^<cooldown left>^<cooldown>^<skill>^<skill's maximum>~..., E. Kinds: c castable, f castable at the bot's feet, p passive, w opens a profession's window, i needs an item, o needs an object or a corpse, t needs a target. A click whispers "selfcast <spell>" to the bot. Name, rank, and icon come from this client.

local CMD_PREFIX = "AzerothCore";
local SPELL_PREFIX = "TofuSpell";
local WIDTH, HEIGHT = 560, 476;
local COLUMNS, ROWS = 2, 7;
local PER_PAGE = COLUMNS * ROWS;
local TAB_WIDTH = 124;
local ENTRY_WIDTH = math.floor((WIDTH - 36 - TAB_WIDTH - 12 - 6) / COLUMNS);
local ENTRY_HEIGHT = 46;
local ICON_SIZE = 32;
local TOP = 98;
local ANSWER_WAIT = 4;       -- seconds without an answer before the window says so
local AGAIN_AFTER = 1.5;     -- seconds after a click before the cooldowns are asked again
local AGAIN_EVERY = 10;      -- seconds between two looks at the cooldowns while the window is open

local GOLD = {1, 0.82, 0};
local WHITE = {0.95, 0.94, 0.90};
local GREY = {0.50, 0.49, 0.46};
local SOFT = {0.73, 0.71, 0.67};

local WHY = {
	p = "Passive",
	w = "Profession",
	i = "Needs an item",
	o = "Needs an object or a corpse",
	t = "Needs a target",
};

local window;
local owner;                 -- the bot's name
local book = {tabs = {}, spells = {}};
local incoming;
local answered = false;
local showAll = false;
local tab, page = 0, 1;
local askedAt, againAt;
local counter = 0;

local function Ask()
	counter = (counter % 9999) + 1;
	SendAddonMessage(CMD_PREFIX, string.format("i%04dtofuspell list %s", counter, owner), "WHISPER", UnitName("player"));
	askedAt = GetTime();
	againAt = GetTime() + AGAIN_EVERY;
end

local function Castable(spell)
	return spell.kind == "c" or spell.kind == "f";
end

local function Left(spell)
	return math.max(0, math.ceil(spell.readyAt - GetTime()));
end

local function Span(seconds)
	if (seconds >= 3600) then
		return string.format("%d h", math.floor(seconds / 3600 + 0.5));
	elseif (seconds >= 60) then
		return string.format("%d min", math.floor(seconds / 60 + 0.5));
	end
	return seconds .. " s";
end

local function Shown()
	local list = {};
	for _, spell in ipairs(book.spells) do
		if (spell.tab == tab and (showAll or Castable(spell))) then
			table.insert(list, spell);
		end
	end
	return list;
end

-- The line under the name: rank or skill, cooldown, and why it cannot be cast.
local function DetailOf(spell)
	local parts = {};
	if (spell.skill > 0) then
		table.insert(parts, spell.skill .. " of " .. spell.skillMax);
	elseif (spell.rank ~= "") then
		table.insert(parts, spell.rank);
	end
	local left = Left(spell);
	if (left > 0) then
		table.insert(parts, Span(left) .. " left");
	elseif (spell.cooldown > 0) then
		table.insert(parts, Span(spell.cooldown) .. " cooldown");
	end
	if (WHY[spell.kind]) then
		table.insert(parts, WHY[spell.kind]);
	elseif (spell.kind == "f") then
		table.insert(parts, "at its feet");
	end
	return table.concat(parts, ", ");
end

local function PaintEntry(entry)
	local spell = entry.spell;
	local can = Castable(spell);
	local ready = can and Left(spell) == 0;
	local shade = ready and 1 or 0.45;
	entry.icon:SetTexture(spell.icon);
	entry.icon:SetDesaturated(not ready and 1 or nil);
	entry.icon:SetVertexColor(shade, shade, shade);
	entry.title:SetText(spell.name);
	entry.detail:SetText(DetailOf(spell));
	local color = can and GOLD or GREY;
	entry.title:SetTextColor(color[1], color[2], color[3]);
	color = can and SOFT or GREY;
	entry.detail:SetTextColor(color[1], color[2], color[3]);
end

local function PaintToggle(button, lit)
	if (lit) then
		button:SetBackdropColor(0.36, 0.29, 0.07, 1);
		button:SetBackdropBorderColor(1, 0.82, 0, 1);
		button.text:SetTextColor(1, 1, 1);
	else
		button:SetBackdropColor(0.11, 0.11, 0.15, 1);
		button:SetBackdropBorderColor(0.33, 0.32, 0.29, 1);
		button.text:SetTextColor(SOFT[1], SOFT[2], SOFT[3]);
	end
end

local function Refresh()
	local list = Shown();
	local pages = math.max(1, math.ceil(#list / PER_PAGE));
	page = math.max(1, math.min(page, pages));
	for i, entry in ipairs(window.entries) do
		entry.spell = list[(page - 1) * PER_PAGE + i];
		if (entry.spell) then
			PaintEntry(entry);
			entry:Show();
		else
			entry:Hide();
		end
	end
	for i, button in ipairs(window.tabs) do
		local title = book.tabs[i - 1];
		if (title) then
			button.text:SetText(title);
			PaintToggle(button, tab == i - 1);
			button:Show();
		else
			button:Hide();
		end
	end
	window.heading:SetText(owner);
	window.filter.text:SetText("Show all spells: " .. (showAll and "on" or "off"));
	PaintToggle(window.filter, showAll);
	window.pageText:SetText(pages > 1 and ("Page " .. page .. " of " .. pages) or "");
	for _, button in ipairs({window.back, window.forward}) do
		if (pages > 1) then
			button:Show();
		else
			button:Hide();
		end
	end
	if (not answered) then
		window.empty:SetText("Loading...");
	elseif (#book.spells == 0) then
		window.empty:SetText(owner .. " is not one of your bots.");
	elseif (#list == 0) then
		window.empty:SetText("Nothing here can be cast without a target.");
	else
		window.empty:SetText("");
	end
end

-- ---------------- Clicks

local function ClickEntry(entry)
	local spell = entry.spell;
	if (not spell or not Castable(spell)) then
		return;
	end
	if (Left(spell) > 0) then
		DisplayInfomation(spell.name .. " is on cooldown for " .. Span(Left(spell)) .. ".");
		return;
	end
	SendChatMessage("selfcast " .. spell.id, "WHISPER", nil, owner);
	againAt = GetTime() + AGAIN_AFTER;
end

local function EnterEntry(entry)
	local spell = entry.spell;
	if (not spell) then
		return;
	end
	GameTooltip:SetOwner(entry, "ANCHOR_RIGHT");
	GameTooltip:SetHyperlink("spell:" .. spell.id);
	if (spell.skill > 0) then
		GameTooltip:AddLine("Skill " .. spell.skill .. " of " .. spell.skillMax .. ".", 0.73, 0.71, 0.67, 1);
	end
	if (not Castable(spell)) then
		GameTooltip:AddLine(WHY[spell.kind] .. ", so it cannot be cast from here.", 1, 0.3, 0.3, 1);
	elseif (Left(spell) > 0) then
		GameTooltip:AddLine("On cooldown for " .. Span(Left(spell)) .. ".", 1, 0.3, 0.3, 1);
	else
		GameTooltip:AddLine("Left-click: " .. owner .. " casts it" .. (spell.kind == "f" and " on the ground at its feet." or "."), 0.65, 0.55, 0, 1);
	end
	GameTooltip:Show();
end

-- ---------------- The window

local function FlatButton(parts, width, height, text, click)
	local button = CreateFrame("Button", nil, window);
	button:SetWidth(width);
	button:SetHeight(height);
	parts.Flat(button, 0.11, 0.11, 0.15, {0.33, 0.32, 0.29});
	button.text = parts.Text(button, 12, WHITE, "CENTER");
	button.text:SetPoint("CENTER", button, "CENTER", 0, 0);
	button.text:SetText(text);
	button:SetScript("OnClick", click);
	return button;
end

local function BuildEntry(parts, i)
	local entry = CreateFrame("Button", nil, window);
	entry:SetWidth(ENTRY_WIDTH);
	entry:SetHeight(ENTRY_HEIGHT - 4);
	entry:SetPoint("TOPLEFT", window, "TOPLEFT", 18 + ((i - 1) % COLUMNS) * (ENTRY_WIDTH + 6), -TOP - math.floor((i - 1) / COLUMNS) * ENTRY_HEIGHT);
	local light = entry:CreateTexture(nil, "HIGHLIGHT");
	light:SetTexture(0.35, 0.33, 0.46, 0.3);
	light:SetAllPoints(entry);
	entry.icon = entry:CreateTexture(nil, "ARTWORK");
	entry.icon:SetWidth(ICON_SIZE);
	entry.icon:SetHeight(ICON_SIZE);
	entry.icon:SetPoint("LEFT", entry, "LEFT", 4, 0);
	entry.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92);
	entry.title = parts.Text(entry, 12, GOLD);
	entry.title:SetPoint("TOPLEFT", entry, "TOPLEFT", ICON_SIZE + 12, -6);
	entry.title:SetWidth(ENTRY_WIDTH - ICON_SIZE - 14);
	entry.title:SetHeight(14);
	entry.detail = parts.Text(entry, 11, SOFT);
	entry.detail:SetPoint("TOPLEFT", entry, "TOPLEFT", ICON_SIZE + 12, -22);
	entry.detail:SetWidth(ENTRY_WIDTH - ICON_SIZE - 14);
	entry.detail:SetHeight(14);
	entry:SetScript("OnClick", ClickEntry);
	entry:SetScript("OnEnter", EnterEntry);
	entry:SetScript("OnLeave", function() GameTooltip:Hide(); end);
	return entry;
end

local function Build()
	local parts = TofuBotWindowParts;
	window = parts.Window("TofuBotSpellbook", "Cast Spells", WIDTH, HEIGHT, "Click a spell and the bot casts it. Ground spells land at its feet.");
	window.heading = parts.Text(window, 13, WHITE);
	window.heading:SetPoint("TOPLEFT", window, "TOPLEFT", 18, -42);
	window.filter = FlatButton(parts, 170, 24, "", function()
		showAll = not showAll;
		page = 1;
		Refresh();
	end);
	window.filter:SetPoint("TOPLEFT", window, "TOPLEFT", 18, -62);
	window.filter:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOPRIGHT");
		GameTooltip:AddLine("Show all spells", 1, 0.82, 0, 1);
		GameTooltip:AddLine("Off: only the spells you can have the bot cast from here.", 1, 1, 1, 1);
		GameTooltip:AddLine("On: its whole spellbook. Grey spells are there to read.", 1, 1, 1, 1);
		GameTooltip:Show();
	end);
	window.filter:SetScript("OnLeave", function() GameTooltip:Hide(); end);

	window.tabs = {};
	for i = 1, 6 do
		local button = FlatButton(parts, TAB_WIDTH, 26, "", function()
			tab, page = i - 1, 1;
			Refresh();
		end);
		button:SetPoint("TOPRIGHT", window, "TOPRIGHT", -18, -TOP - (i - 1) * 32);
		window.tabs[i] = button;
	end
	window.entries = {};
	for i = 1, PER_PAGE do
		window.entries[i] = BuildEntry(parts, i);
	end
	window.empty = parts.Text(window, 12, SOFT);
	window.empty:SetPoint("TOPLEFT", window, "TOPLEFT", 22, -TOP - 8);

	window.back = FlatButton(parts, 26, 22, "<", function()
		page = page - 1;
		Refresh();
	end);
	window.back:SetPoint("BOTTOMLEFT", window, "BOTTOMLEFT", 18, 34);
	window.forward = FlatButton(parts, 26, 22, ">", function()
		page = page + 1;
		Refresh();
	end);
	window.forward:SetPoint("BOTTOMLEFT", window, "BOTTOMLEFT", 48, 34);
	window.pageText = parts.Text(window, 12, SOFT);
	window.pageText:SetPoint("BOTTOMLEFT", window, "BOTTOMLEFT", 84, 39);

	local second = 0;
	window:SetScript("OnUpdate", function(self, elapsed)
		local now = GetTime();
		if (askedAt and now - askedAt > ANSWER_WAIT) then
			askedAt = nil;
			if (not answered) then
				window.empty:SetText("The server did not answer.");
			end
		end
		if (againAt and now >= againAt) then
			Ask();
		end
		-- The cooldowns run down here between two answers.
		second = second + elapsed;
		if (second >= 1) then
			second = 0;
			for _, entry in ipairs(window.entries) do
				if (entry.spell) then
					PaintEntry(entry);
				end
			end
		end
	end);
end

local function OnServerMessage(message)
	local kind, body = string.sub(message, 1, 1), string.sub(message, 2);
	if (kind == "B") then
		-- An answer for a window that was opened for another bot since.
		incoming = body == owner and {tabs = {}, spells = {}} or nil;
	elseif (kind == "T" and incoming) then
		local index, title = string.match(body, "^(%d+)%^(.+)$");
		if (index) then
			incoming.tabs[tonumber(index)] = title;
		end
	elseif (kind == "R" and incoming) then
		for id, place, sort, left, cooldown, skill, most in string.gmatch(body, "(%d+)%^(%d+)%^(%a)%^(%d+)%^(%d+)%^(%d+)%^(%d+)") do
			local name, rank, icon = GetSpellInfo(tonumber(id));
			if (name) then
				table.insert(incoming.spells, {id = tonumber(id), name = name, rank = rank or "", icon = icon, tab = tonumber(place), kind = sort, readyAt = GetTime() + tonumber(left), cooldown = tonumber(cooldown), skill = tonumber(skill), skillMax = tonumber(most)});
			end
		end
	elseif (kind == "E" and incoming) then
		-- What can be cast first, then by name, so the grey ones never push it to another page.
		table.sort(incoming.spells, function(a, b)
			if (Castable(a) ~= Castable(b)) then
				return Castable(a);
			elseif (a.name ~= b.name) then
				return a.name < b.name;
			end
			return a.id < b.id;
		end);
		book, incoming, answered, askedAt = incoming, nil, true, nil;
		if (window and window:IsShown()) then
			Refresh();
		end
	end
end

local watcher = CreateFrame("Frame", "TofuBotSpellbookWatcher", UIParent);
watcher:RegisterEvent("CHAT_MSG_ADDON");
watcher:SetScript("OnEvent", function(self, event, prefix, message, channel, sender)
	if (prefix == SPELL_PREFIX and message and sender == UnitName("player")) then
		OnServerMessage(message);
	end
end);

-- ---------------- Used by the bar

-- For the targeted bot; the window stays on it when the target changes. The button again closes it, or switches it to a new target.
function CommandShowSpellbook()
	local target = TofuBotTargetIsGroupBot() and UnitName("target") or nil;
	if (window and window:IsShown() and (target == nil or target == owner)) then
		window:Hide();
		return;
	end
	if (target == nil) then
		DisplayInfomation("Target one of your group's bots first.");
		return;
	end
	if (not window) then
		Build();
	end
	owner, book, incoming, answered, tab, page = target, {tabs = {}, spells = {}}, nil, false, 0, 1;
	Ask();
	Refresh();
	window:Show();
end

function TofuBotHideSpellbook()
	if (window) then
		window:Hide();
	end
end

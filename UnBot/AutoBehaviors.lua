-- The Manage Auto-Behaviors window (Tofu Worldview): turns what your bots do by themselves on or off, for the bot you had targeted when you opened it, or for every bot of yours in the group.
-- The server's mod-tofubots-adjustments (BotAutoBehaviors.cpp) keeps the settings. Requests are ".tofuauto state [name]" and ".tofuauto set <key> <on|off> [name]" on the core's addon command channel; the answer to both is an addon whisper with the prefix TofuAuto: B<name or empty>, R<bot>^<digits>~..., E. There is one digit per row with a key below, in this order, 1 for on.

local CMD_PREFIX = "AzerothCore";
local AUTO_PREFIX = "TofuAuto";
local WIDTH = 470;
local ROW_HEIGHT = 44;
local TOP = 66;
local ANSWER_WAIT = 4;       -- seconds without an answer before the window says so
local ROSTER_DELAY = 1;      -- seconds after a roster change before the state is asked again
local MAX_NAMES = 4;         -- more names than this go into the tooltip

local GOLD = {1, 0.82, 0};
local WHITE = {0.95, 0.94, 0.90};
local GREY = {0.50, 0.49, 0.46};
local SOFT = {0.73, 0.71, 0.67};
local YELLOW = {1, 1, 0.4};

local ROWS = {
	{key = "bank", title = "Deposit to Guild Bank", when = "when you open the guild bank", help = "Your bots deposit their spare items and gold when you open the guild bank."},
	{key = "vendor", title = "Sell and Restock", when = "when you open a vendor", help = "Your bots sell their junk, repair, and buy ammo and reagents when you open a vendor."},
	{key = "hearth", title = "Sync Hearthstone", when = "when you set yours", help = "Your bots set their hearthstone at the same inn when you set yours."},
	{key = "spells", title = "Learn Class Spells", when = "at level-up and at your class trainer", help = "Your bots buy their new class spells when they level up, and when you open your class trainer. After turning this back on, they catch up at the next of these."},
	{key = "talents", title = "Spend Talent Points", when = "at level-up", help = "Your bots spend their talent points when they level up. After turning this back on, they spend the saved points at the next level-up."},
	{key = "equip", title = "Equip Better Items", when = "when they get one", help = "Your bots put on quest rewards and loot that are better than what they wear. Ammo is always put on."},
	{key = "rest", title = "Rest Up", when = "at half health or mana, out of combat", help = "Your bots sit down when their health or mana is at half or less, and get up when both are full. Not on Passive, and not while they are more than 30 yards behind you. While this is on, a bot you call away from a meal sits down again. Off: they rest only when you press Rest Up."},
	{title = "Loot, Gather, and Roll", when = "work in progress", help = "Work in progress. Bots do not loot, gather, or roll on items by themselves yet. Loot Nearby and Gather do it on command."},
};

local window;
local scope;                 -- the bot's name, or "" for the group
local states = {};           -- list of {name = , on = {key = true or false}}
local incoming;
local counter = 0;
local askedAt, rosterDue;
local answered = false;

local function Send(command)
	counter = (counter % 9999) + 1;
	if (scope ~= "") then
		command = command .. " " .. scope;
	end
	SendAddonMessage(CMD_PREFIX, string.format("i%04dtofuauto %s", counter, command), "WHISPER", UnitName("player"));
	askedAt = GetTime();
end

local function JoinNames(names, limit)
	local count = #names;
	if (limit and count > limit) then
		return table.concat(names, ", ", 1, limit - 1) .. ", and " .. (count - limit + 1) .. " more";
	elseif (count > 2) then
		return table.concat(names, ", ", 1, count - 1) .. ", and " .. names[count];
	end
	return table.concat(names, " and ");
end

-- The names with this behavior on, and those with it off.
local function Sides(key)
	local on, off = {}, {};
	for _, bot in ipairs(states) do
		table.insert(bot.on[key] and on or off, bot.name);
	end
	return on, off;
end

local function PaintRow(row)
	local data = row.data;
	local button = row.button;
	local text, detail, color = "", data.when, SOFT;
	if (data.key == nil) then
		button:SetBackdropColor(0.11, 0.11, 0.13, 1);
		button:SetBackdropBorderColor(0.25, 0.25, 0.23, 1);
		button.text:SetTextColor(GREY[1], GREY[2], GREY[3]);
		text = "WIP";
		color = GREY;
	else
		local on, off = Sides(data.key);
		if (#states == 0) then
			text = "-";
			button:SetBackdropColor(0.11, 0.11, 0.15, 1);
			button:SetBackdropBorderColor(0.33, 0.32, 0.29, 1);
			button.text:SetTextColor(SOFT[1], SOFT[2], SOFT[3]);
		elseif (#off == 0) then
			text = "On";
			button:SetBackdropColor(0.10, 0.30, 0.12, 1);
			button:SetBackdropBorderColor(0.37, 0.88, 0.37, 1);
			button.text:SetTextColor(1, 1, 1);
		elseif (#on == 0) then
			text = "Off";
			button:SetBackdropColor(0.30, 0.10, 0.10, 1);
			button:SetBackdropBorderColor(0.88, 0.37, 0.37, 1);
			button.text:SetTextColor(1, 1, 1);
		else
			text = "Mixed";
			button:SetBackdropColor(0.36, 0.29, 0.07, 1);
			button:SetBackdropBorderColor(1, 0.82, 0, 1);
			button.text:SetTextColor(1, 1, 1);
			color = YELLOW;
			-- The smaller side is the one that differs.
			if (#off <= #on) then
				detail = "Off for " .. JoinNames(off, MAX_NAMES);
			else
				detail = "On for " .. JoinNames(on, MAX_NAMES);
			end
		end
	end
	button.text:SetText(text);
	row.detail:SetText(detail);
	row.detail:SetTextColor(color[1], color[2], color[3]);
end

local function ShowTip(row)
	local data = row.data;
	GameTooltip:SetOwner(row, "ANCHOR_RIGHT");
	GameTooltip:ClearLines();
	GameTooltip:AddLine(data.title, 1, 0.82, 0);
	GameTooltip:AddLine(data.help, 1, 1, 1, 1);
	if (data.key ~= nil) then
		local on, off = Sides(data.key);
		if (#on > 0 and #off > 0) then
			GameTooltip:AddLine("On: " .. JoinNames(on) .. ".", 0.37, 0.88, 0.37, 1);
			GameTooltip:AddLine("Off: " .. JoinNames(off) .. ".", 0.88, 0.45, 0.45, 1);
			GameTooltip:AddLine("Click to turn it on for all of them.", 0.65, 0.55, 0, 1);
		elseif (#states > 0) then
			GameTooltip:AddLine("Click to turn it " .. (#off == 0 and "off" or "on") .. ".", 0.65, 0.55, 0, 1);
		end
	end
	GameTooltip:Show();
end

local function Refresh()
	local who;
	if (not answered) then
		who = "Loading...";
	elseif (#states == 0) then
		who = scope ~= "" and (scope .. " is not one of your bots.") or "You have no bots of your own in the group.";
	elseif (scope ~= "") then
		who = "For " .. scope .. " only.";
	else
		who = "For your whole group: " .. #states .. (#states == 1 and " bot." or " bots.");
	end
	window.who:SetText(who);
	for _, row in ipairs(window.rows) do
		PaintRow(row);
		if (GameTooltip:IsOwned(row)) then
			ShowTip(row);
		end
	end
end

local function Click(row)
	local key = row.data.key;
	if (key == nil or #states == 0) then
		return;
	end
	local _, off = Sides(key);
	Send("set " .. key .. " " .. (#off == 0 and "off" or "on"));
end

local function Build()
	local parts = UnBotWindowParts;
	window = parts.Window("UnBotAutoBehaviors", "Manage Auto-Behaviors", WIDTH, TOP + #ROWS * ROW_HEIGHT + 44, "Off stops only what happens by itself; the buttons still work.");
	window.who = parts.Text(window, 12, WHITE);
	window.who:SetPoint("TOPLEFT", window, "TOPLEFT", 18, -40);
	window.rows = {};
	for i, data in ipairs(ROWS) do
		local row = CreateFrame("Button", nil, window);
		row.data = data;
		row:SetPoint("TOPLEFT", window, "TOPLEFT", 12, -TOP - (i - 1) * ROW_HEIGHT);
		row:SetWidth(WIDTH - 24);
		row:SetHeight(ROW_HEIGHT - 4);
		local light = row:CreateTexture(nil, "HIGHLIGHT");
		light:SetTexture(0.35, 0.33, 0.46, 0.3);
		light:SetAllPoints(row);
		row.title = parts.Text(row, 13, data.key and GOLD or GREY);
		row.title:SetPoint("TOPLEFT", row, "TOPLEFT", 8, -5);
		row.title:SetText(data.title);
		row.detail = parts.Text(row, 11, SOFT);
		row.detail:SetPoint("TOPLEFT", row, "TOPLEFT", 8, -22);
		row.detail:SetWidth(WIDTH - 24 - 96);
		row.detail:SetHeight(14);
		row.button = CreateFrame("Frame", nil, row);
		row.button:SetPoint("RIGHT", row, "RIGHT", -8, 0);
		row.button:SetWidth(66);
		row.button:SetHeight(24);
		parts.Flat(row.button, 0.11, 0.11, 0.15, {0.33, 0.32, 0.29});
		row.button.text = parts.Text(row.button, 12, WHITE, "CENTER");
		row.button.text:SetPoint("CENTER", row.button, "CENTER", 0, 0);
		row:SetScript("OnClick", Click);
		row:SetScript("OnEnter", ShowTip);
		row:SetScript("OnLeave", function() GameTooltip:Hide(); end);
		window.rows[i] = row;
	end
	window:SetScript("OnUpdate", function()
		local now = GetTime();
		if (rosterDue and now >= rosterDue) then
			rosterDue = nil;
			Send("state");
		end
		if (askedAt and now - askedAt > ANSWER_WAIT) then
			askedAt = nil;
			if (not answered) then
				window.who:SetText("The server did not answer.");
			end
		end
	end);
end

local function OnServerMessage(message)
	local kind, body = string.sub(message, 1, 1), string.sub(message, 2);
	if (kind == "B") then
		-- An answer for a window that was opened for someone else since.
		incoming = body == scope and {} or nil;
	elseif (kind == "R" and incoming) then
		for name, digits in string.gmatch(body, "([^~%^]+)%^(%d+)") do
			local bot = {name = name, on = {}};
			local i = 0;
			for _, data in ipairs(ROWS) do
				if (data.key ~= nil) then
					i = i + 1;
					bot.on[data.key] = string.sub(digits, i, i) ~= "0";
				end
			end
			table.insert(incoming, bot);
		end
	elseif (kind == "E" and incoming) then
		states, incoming, answered, askedAt = incoming, nil, true, nil;
		if (window and window:IsShown()) then
			Refresh();
		end
	end
end

local watcher = CreateFrame("Frame", "UnBotAutoWatcher", UIParent);
watcher:RegisterEvent("CHAT_MSG_ADDON");
watcher:RegisterEvent("PARTY_MEMBERS_CHANGED");
watcher:RegisterEvent("RAID_ROSTER_UPDATE");
watcher:SetScript("OnEvent", function(self, event, prefix, message, channel, sender)
	if (event == "CHAT_MSG_ADDON") then
		if (prefix == AUTO_PREFIX and message and sender == UnitName("player")) then
			OnServerMessage(message);
		end
	elseif (window and window:IsShown()) then
		rosterDue = GetTime() + ROSTER_DELAY;
	end
end);

-- ---------------- Used by the bar

function CommandShowAutoBehaviors()
	if (GetNumPartyMembers() == 0 and GetNumRaidMembers() == 0) then
		DisplayInfomation("You are not in a group with any bots.");
		return;
	end
	local wanted = UnBotTargetIsGroupBot() and UnitName("target") or "";
	if (window and window:IsShown() and wanted == scope) then
		window:Hide();
		return;
	end
	if (not window) then
		Build();
	end
	scope, states, answered, incoming, rosterDue = wanted, {}, false, nil, nil;
	Send("state");
	Refresh();
	window:Show();
end

function UnBotHideAutoBehaviors()
	if (window) then
		window:Hide();
	end
end

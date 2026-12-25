-- The Profession window (Tofu Worldview): one button per profession, and a switch between Train (level it) and Ply (use it). What each button sends is its command in Commands.lua (window = true there); this file only lays them out.
-- A row: title, icon (index into TofuBotCommandIconsPath), train = the command id under Train (none: the row is grey there), ply = the command ids under Ply, each a small button: the first column crafts, the second gathers, processes, or opens (false: none in that column).

local WIDTH = 520;
local COLUMN_WIDTH = 241;
local COLUMN_GAP = 14;
local ROW_HEIGHT = 46;
local ICON_SIZE = 32;
local TEXT_X = 46;
local ACTION_WIDTH = 94;
local LABEL_HEIGHT = 20;
local TOP = 98;              -- where the first group starts
local GROUP_GAP = 8;

local GOLD = {1, 0.82, 0};
local WHITE = {0.95, 0.94, 0.90};
local GREY = {0.50, 0.49, 0.46};
local SOFT = {0.73, 0.71, 0.67};
local WIP = " |cffe0a458WIP|r";

-- Left to right, then down: two groups on each line, which is as tall as the longer one.
local GROUPS = {
	{title = "Gear", rows = {
		{title = "Blacksmithing", icon = 5989, train = 131, ply = {192, false}},
		{title = "Leatherworking", icon = 5995, train = 137, ply = {193, 202}},
		{title = "Tailoring", icon = 5997, train = 140, ply = {194, false}},
		{title = "Jewelcrafting", icon = 3430, train = 136, ply = {195, 203}},
	}},
	{title = "Enhancement", rows = {
		{title = "Enchanting", icon = 5992, train = 132, ply = {174, 201}},
		{title = "Engineering", icon = 5991, train = 133, ply = {196, false}},
		{title = "Alchemy", icon = 5988, train = 130, ply = {197, false}},
		{title = "Inscription", icon = 2374, train = 135, ply = {198, 204}},
	}},
	{title = "Gathering", rows = {
		{title = "Herbalism", icon = 5994, ply = {false, 214}},
		{title = "Mining", icon = 5996, ply = {205, 215}},
		{title = "Skinning", icon = 3783, ply = {false, 216}},
		{title = "Fishing", icon = 5993, ply = {false, 106}},
		{title = "All Gathering", icon = 2894, ply = {false, 150}},
	}},
	{title = "Other", rows = {
		{title = "Cooking", icon = 3325, train = 141, ply = {199, false}},
		{title = "First Aid", icon = 5662, train = 142, ply = {200, false}},
		{title = "Lockpicking", icon = 5762, train = 220, ply = {false, 206}},
		{title = "Containers", icon = 1460, ply = {false, 207}},
		{title = "Motes and Essences", icon = 1785, ply = {false, 217}},
	}},
};

local window;
local mode = "train";        -- "train" or "ply"; kept until logout or /reload

local function HideTip()
	GameTooltip:Hide();
end

local function LabelOf(id)
	local command = TofuBotCommandById[id];
	return command.label .. (command.todo and WIP or "");
end

-- Under Train the row itself is the button; under Ply its small buttons are.
local function ClickRow(row)
	if (mode == "train" and row.data.train ~= nil) then
		SubCommandButton_OnLeftClick(row.data.train);
	end
end

local function EnterRow(row)
	if (mode ~= "train") then
		return;
	end
	if (row.data.train ~= nil) then
		CommandButton_OnEnter(row, row.data.train, 3);
		return;
	end
	GameTooltip:SetOwner(row, "ANCHOR_TOPRIGHT");
	GameTooltip:AddLine(row.data.title, 1, 0.82, 0, 1);
	GameTooltip:AddLine("No training here. Switch to Ply to use it.", 1, 1, 1, 1);
	GameTooltip:Show();
end

local function ClickAction(button)
	SubCommandButton_OnLeftClick(button.comIndex);
end

local function EnterAction(button)
	CommandButton_OnEnter(button, button.comIndex, 3);
end

local function PaintRow(row)
	local data = row.data;
	local ply = mode == "ply";
	local off = mode == "train" and data.train == nil;
	local shade = off and 0.45 or 1;
	row.icon:SetDesaturated(off and 1 or nil);
	row.icon:SetVertexColor(shade, shade, shade);
	local titleColor = off and GREY or GOLD;
	row.title:SetTextColor(titleColor[1], titleColor[2], titleColor[3]);
	local detailColor = off and GREY or SOFT;
	row.detail:SetTextColor(detailColor[1], detailColor[2], detailColor[3]);
	if (ply) then
		row.detail:SetText("");
		row.light:Hide();
	elseif (off) then
		row.detail:SetText("Ply only");
	else
		row.detail:SetText(LabelOf(data.train));
	end
	if (not ply) then
		row.light:Show();
	end
	for _, button in ipairs(row.actions) do
		if (ply) then
			button:Show();
		else
			button:Hide();
		end
	end
end

local function PaintToggle(button)
	if (button.mode == mode) then
		button:SetBackdropColor(0.36, 0.29, 0.07, 1);
		button:SetBackdropBorderColor(1, 0.82, 0, 1);
		button.text:SetTextColor(1, 1, 1);
	else
		button:SetBackdropColor(0.11, 0.11, 0.15, 1);
		button:SetBackdropBorderColor(0.33, 0.32, 0.29, 1);
		button.text:SetTextColor(SOFT[1], SOFT[2], SOFT[3]);
	end
end

-- Every button follows the target at the moment of the click, so the line under the title does too.
local function PaintWho()
	if (TofuBotTargetIsGroupBot()) then
		window.who:SetText("For " .. UnitName("target") .. " only.");
	elseif (GetNumPartyMembers() > 0 or GetNumRaidMembers() > 0) then
		window.who:SetText("For your whole group.");
	else
		window.who:SetText("You are not in a group with any bots.");
	end
end

local function Refresh()
	PaintWho();
	for _, button in ipairs(window.toggles) do
		PaintToggle(button);
	end
	for _, row in ipairs(window.rows) do
		PaintRow(row);
	end
	window.footer:SetText(mode == "train" and "Click a profession to level it." or "Click a button to put the profession to use.");
end

local function ClickToggle(button)
	mode = button.mode;
	Refresh();
end

local function BuildToggle(parts, index, key, text)
	local width = (WIDTH - 36 - 8) / 2;
	local button = CreateFrame("Button", nil, window);
	button.mode = key;
	button:SetWidth(width);
	button:SetHeight(26);
	button:SetPoint("TOPLEFT", window, "TOPLEFT", 18 + (index - 1) * (width + 8), -62);
	parts.Flat(button, 0.11, 0.11, 0.15, {0.33, 0.32, 0.29});
	button.text = parts.Text(button, 13, WHITE, "CENTER");
	button.text:SetPoint("CENTER", button, "CENTER", 0, 0);
	button.text:SetText(text);
	button:SetScript("OnClick", ClickToggle);
	return button;
end

local function BuildRow(parts, data, x, y)
	local row = CreateFrame("Button", nil, window);
	row.data = data;
	row:SetPoint("TOPLEFT", window, "TOPLEFT", x, y);
	row:SetWidth(COLUMN_WIDTH);
	row:SetHeight(ROW_HEIGHT - 2);
	row.light = row:CreateTexture(nil, "HIGHLIGHT");
	row.light:SetTexture(0.35, 0.33, 0.46, 0.3);
	row.light:SetAllPoints(row);
	row.icon = row:CreateTexture(nil, "ARTWORK");
	row.icon:SetWidth(ICON_SIZE);
	row.icon:SetHeight(ICON_SIZE);
	row.icon:SetPoint("LEFT", row, "LEFT", 6, 0);
	row.icon:SetTexture(GetIconPathByIndex(data.icon));
	row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92);
	row.title = parts.Text(row, 13, GOLD);
	row.title:SetPoint("TOPLEFT", row, "TOPLEFT", TEXT_X, -5);
	row.title:SetText(data.title);
	row.detail = parts.Text(row, 11, SOFT);
	row.detail:SetPoint("TOPLEFT", row, "TOPLEFT", TEXT_X, -23);
	row.actions = {};
	for i, id in ipairs(data.ply) do
		if (id) then
			local button = CreateFrame("Button", nil, row);
			button.comIndex = id;
			button:SetWidth(ACTION_WIDTH);
			button:SetHeight(20);
			button:SetPoint("TOPLEFT", row, "TOPLEFT", TEXT_X + (i - 1) * (ACTION_WIDTH + 4), -21);
			parts.Flat(button, 0.11, 0.11, 0.15, {0.43, 0.42, 0.38});
			local glow = button:CreateTexture(nil, "HIGHLIGHT");
			glow:SetTexture(1, 0.82, 0, 0.15);
			glow:SetAllPoints(button);
			button.text = parts.Text(button, 11, WHITE, "CENTER");
			button.text:SetPoint("CENTER", button, "CENTER", 0, 0);
			button.text:SetText(LabelOf(id));
			button:SetScript("OnClick", ClickAction);
			button:SetScript("OnEnter", EnterAction);
			button:SetScript("OnLeave", HideTip);
			table.insert(row.actions, button);
		end
	end
	row:SetScript("OnClick", ClickRow);
	row:SetScript("OnEnter", EnterRow);
	row:SetScript("OnLeave", HideTip);
	return row;
end

local function Build()
	local parts = TofuBotWindowParts;
	local tops, bottom = {}, TOP;
	for i = 1, #GROUPS, 2 do
		local rows = math.max(#GROUPS[i].rows, GROUPS[i + 1] and #GROUPS[i + 1].rows or 0);
		tops[i], tops[i + 1] = bottom, bottom;
		bottom = bottom + LABEL_HEIGHT + rows * ROW_HEIGHT + GROUP_GAP;
	end
	window = parts.Window("TofuBotProfession", "Profession", WIDTH, bottom + 30, "");
	window.who = parts.Text(window, 12, WHITE);
	window.who:SetPoint("TOPLEFT", window, "TOPLEFT", 18, -40);
	window.toggles = {BuildToggle(parts, 1, "train", "Train"), BuildToggle(parts, 2, "ply", "Ply")};
	window.rows = {};
	for i, group in ipairs(GROUPS) do
		local x = 12 + ((i - 1) % 2) * (COLUMN_WIDTH + COLUMN_GAP);
		local y = -tops[i];
		local label = parts.Text(window, 12, SOFT);
		label:SetPoint("TOPLEFT", window, "TOPLEFT", x + 6, y);
		label:SetText(group.title);
		local rule = window:CreateTexture(nil, "ARTWORK");
		rule:SetTexture(0.33, 0.32, 0.29, 1);
		rule:SetPoint("TOPLEFT", window, "TOPLEFT", x + 6, y - 15);
		rule:SetWidth(COLUMN_WIDTH - 12);
		rule:SetHeight(1);
		for k, data in ipairs(group.rows) do
			table.insert(window.rows, BuildRow(parts, data, x, y - LABEL_HEIGHT - (k - 1) * ROW_HEIGHT));
		end
	end
	window:RegisterEvent("PLAYER_TARGET_CHANGED");
	window:RegisterEvent("PARTY_MEMBERS_CHANGED");
	window:RegisterEvent("RAID_ROSTER_UPDATE");
	window:SetScript("OnEvent", PaintWho);
end

-- ---------------- Used by the bar

function CommandShowProfession()
	if (window and window:IsShown()) then
		window:Hide();
		return;
	end
	if (GetNumPartyMembers() == 0 and GetNumRaidMembers() == 0) then
		DisplayInfomation("You are not in a group with any bots.");
		return;
	end
	if (not window) then
		Build();
	end
	Refresh();
	window:Show();
end

function TofuBotHideProfession()
	if (window) then
		window:Hide();
	end
end

-- The Profession window (Tofu Worldview): one button per profession, and a switch between Train (level it) and Ply (use it). What each button sends is its command in Commands.lua (window = true there); this file only lays them out.
-- A row: title, icon (index into TofuBotCommandIconsPath), train = the command id under Train (none: the row is grey there), ply = the command ids under Ply. With two ply ids, the row shows one small button for each instead of being clickable itself.

local WIDTH = 520;
local COLUMN_WIDTH = 241;
local COLUMN_GAP = 14;
local ROW_HEIGHT = 46;
local ICON_SIZE = 32;
local TEXT_X = 46;
local ACTION_WIDTH = 94;
local LABEL_HEIGHT = 20;
local TOP = 98;              -- where the first group starts
local GROUP_ROWS = 4;        -- rows kept free for each group
local GROUP_GAP = 8;

local GOLD = {1, 0.82, 0};
local WHITE = {0.95, 0.94, 0.90};
local GREY = {0.50, 0.49, 0.46};
local SOFT = {0.73, 0.71, 0.67};
local WIP = " |cffe0a458WIP|r";

-- Left to right, then down: two groups on each line.
local GROUPS = {
	{title = "Gear", rows = {
		{title = "Blacksmithing", icon = 5989, train = 131, ply = {192}},
		{title = "Leatherworking", icon = 5995, train = 137, ply = {193, 202}},
		{title = "Tailoring", icon = 5997, train = 140, ply = {194}},
		{title = "Jewelcrafting", icon = 3430, train = 136, ply = {195, 203}},
	}},
	{title = "Enhancement", rows = {
		{title = "Enchanting", icon = 5992, train = 132, ply = {174, 201}},
		{title = "Engineering", icon = 5991, train = 133, ply = {196}},
		{title = "Alchemy", icon = 5988, train = 130, ply = {197}},
		{title = "Inscription", icon = 2374, train = 135, ply = {198, 204}},
	}},
	{title = "Gathering", rows = {
		{title = "Herbalism", icon = 5994, ply = {150}},
		{title = "Mining", icon = 5996, ply = {150, 205}},
		{title = "Fishing", icon = 5993, ply = {106}},
	}},
	{title = "Other", rows = {
		{title = "Cooking", icon = 3325, train = 141, ply = {199}},
		{title = "First Aid", icon = 5662, train = 142, ply = {200}},
		{title = "Lockpicking", icon = 5762, ply = {206}},
		{title = "Opening", icon = 1460, ply = {207}},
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

-- The command a click on the row itself runs now, or nil (grey under Train, or two buttons under Ply).
local function RowCommand(data)
	if (mode == "train") then
		return data.train;
	elseif (#data.ply == 1) then
		return data.ply[1];
	end
	return nil;
end

local function ClickRow(row)
	local id = RowCommand(row.data);
	if (id ~= nil) then
		SubCommandButton_OnLeftClick(id);
	end
end

local function EnterRow(row)
	local data = row.data;
	local id = RowCommand(data);
	if (id ~= nil) then
		CommandButton_OnEnter(row, id, 3);
	elseif (mode == "train") then
		GameTooltip:SetOwner(row, "ANCHOR_TOPRIGHT");
		GameTooltip:AddLine(data.title, 1, 0.82, 0, 1);
		GameTooltip:AddLine("No training here. Switch to Ply to use it.", 1, 1, 1, 1);
		GameTooltip:Show();
	end
end

local function ClickAction(button)
	SubCommandButton_OnLeftClick(button.comIndex);
end

local function EnterAction(button)
	CommandButton_OnEnter(button, button.comIndex, 3);
end

local function PaintRow(row)
	local data = row.data;
	local split = mode == "ply" and #data.ply > 1;
	local off = mode == "train" and data.train == nil;
	local shade = off and 0.45 or 1;
	row.icon:SetDesaturated(off and 1 or nil);
	row.icon:SetVertexColor(shade, shade, shade);
	local titleColor = off and GREY or GOLD;
	row.title:SetTextColor(titleColor[1], titleColor[2], titleColor[3]);
	local detailColor = off and GREY or SOFT;
	row.detail:SetTextColor(detailColor[1], detailColor[2], detailColor[3]);
	if (split) then
		row.detail:SetText("");
	elseif (off) then
		row.detail:SetText("Ply only");
	else
		row.detail:SetText(LabelOf(RowCommand(data)));
	end
	for _, button in ipairs(row.actions) do
		if (split) then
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
	window.footer:SetText(mode == "train" and "Click a profession to level it." or "Click a profession to use it.");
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
	local light = row:CreateTexture(nil, "HIGHLIGHT");
	light:SetTexture(0.35, 0.33, 0.46, 0.3);
	light:SetAllPoints(row);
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
	if (#data.ply > 1) then
		for i, id in ipairs(data.ply) do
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
			row.actions[i] = button;
		end
	end
	row:SetScript("OnClick", ClickRow);
	row:SetScript("OnEnter", EnterRow);
	row:SetScript("OnLeave", HideTip);
	return row;
end

local function Build()
	local parts = TofuBotWindowParts;
	local groupHeight = LABEL_HEIGHT + GROUP_ROWS * ROW_HEIGHT;
	local lines = math.ceil(#GROUPS / 2);
	window = parts.Window("TofuBotProfession", "Profession", WIDTH, TOP + lines * (groupHeight + GROUP_GAP) + 30, "");
	window.who = parts.Text(window, 12, WHITE);
	window.who:SetPoint("TOPLEFT", window, "TOPLEFT", 18, -40);
	window.toggles = {BuildToggle(parts, 1, "train", "Train"), BuildToggle(parts, 2, "ply", "Ply")};
	window.rows = {};
	for i, group in ipairs(GROUPS) do
		local x = 12 + ((i - 1) % 2) * (COLUMN_WIDTH + COLUMN_GAP);
		local y = -TOP - math.floor((i - 1) / 2) * (groupHeight + GROUP_GAP);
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

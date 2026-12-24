-- The Manage Inventory window (Tofu Worldview): one bot's worn gear, bags, and bank, and what a click does with them. It opens for the targeted bot and stays on that bot.
-- The server's mod-tofubots-adjustments (BotInventory.cpp) sends the state and does the work. Requests are ".tofubag open <bot>", ".tofubag close", and ".tofubag item <verb> <bot> <item GUID> [argument]" on the core's addon command channel; the answers are addon whispers with the prefix TofuBag, described at the top of that file. While the window is open the server sends a new state by itself whenever something changed.
-- TofuBotItemParts at the end gives other windows (crafting, later) the same item cells, panes, and links.

local CMD_PREFIX = "AzerothCore";
local BAG_PREFIX = "TofuBag";
local CELL = 32;
local PITCH = 34;
local ROWS = 12;             -- rows shown at once; the mouse wheel and the bar show the rest
local BAG_COLUMNS = 8;
local BANK_COLUMNS = 10;
local TOP = 122;             -- where the cells start
local GEAR_X = 18;
local BAGS_X = 172;
local MAX_FETCHES = 10;      -- an item the client never learns is not asked for forever
local ANSWER_WAIT = 4;       -- seconds without an answer before the window says so
local STATUS_TIME = 8;       -- seconds a result stays in the status line

local GOLD = {1, 0.82, 0};
local WHITE = {0.95, 0.94, 0.90};
local SOFT = {0.73, 0.71, 0.67};
local EDGE = {0.25, 0.25, 0.23};

local FLAG_MARKED, FLAG_CANNOT_WEAR, FLAG_GEAR, FLAG_OPENS, FLAG_USE, FLAG_LOCKED, FLAG_BINDS, FLAG_NO_SALE = 1, 2, 4, 8, 16, 32, 64, 128;

local LEFT_CLICKS = "Left-click or drag: pick an item up, then drop it on a gear slot, the bags, or the bank.";
local LINK_CLICK = "Shift-left-click: link it in chat.";
local MODES = {
	{key = "normal", title = "Normal", hint = "Right-click equips, opens, or uses. Drag to a gear slot, the bags, or the bank.", tip = {
		"Right-click an item in the bags: the bot equips it if it can wear it, opens it, or uses it.",
		"Right-click worn gear: the bot takes it off.",
		"Right-click an item in the bank: it goes to the bags.",
		LEFT_CLICKS, LINK_CLICK}},
	{key = "sell", title = "Sell", hint = "Right-click marks or unmarks a stack for the next Sell and Restock.", tip = {
		"Right-click an item in the bags: mark it for sale, or take the mark off.",
		"Marked items show a gold coin. The bot sells them with its junk at the next Sell and Restock, and never puts them in the guild bank.",
		LEFT_CLICKS, LINK_CLICK}},
	{key = "destroy", title = "Destroy", hint = "Right-click destroys a stack, after a Yes/No.", tip = {
		"Right-click an item in the bags or the bank: destroy the whole stack. You are asked first.",
		LEFT_CLICKS, LINK_CLICK}},
};

-- Equipment slots as the server counts them (from 0), with the client's slot names for the empty pictures.
local GEAR_LEFT = {{0, "HeadSlot"}, {1, "NeckSlot"}, {2, "ShoulderSlot"}, {14, "BackSlot"}, {4, "ChestSlot"}, {3, "ShirtSlot"}, {18, "TabardSlot"}, {8, "WristSlot"}};
local GEAR_RIGHT = {{9, "HandsSlot"}, {5, "WaistSlot"}, {6, "LegsSlot"}, {7, "FeetSlot"}, {10, "Finger0Slot"}, {11, "Finger1Slot"}, {12, "Trinket0Slot"}, {13, "Trinket1Slot"}};
local GEAR_BOTTOM = {{15, "MainHandSlot"}, {16, "SecondaryHandSlot"}, {17, "RangedSlot"}};

local window;
local scope;                 -- the bot's name
local mode = MODES[1];       -- kept until logout or /reload
local state;                 -- {level, class, copper, size = {b, k}, g = {[slot] = item}, b = {}, k = {}}
local incoming;
local counter = 0;
local askedAt, statusUntil, unknownAt;
local fetches = 0;           -- how often in a row unknown items were asked for
local carried;               -- {item, where}: what hangs on the cursor
local carry;                 -- its icon

local function Has(item, flag)
	return bit.band(item.flags, flag) ~= 0;
end

local function Send(command)
	counter = (counter % 9999) + 1;
	SendAddonMessage(CMD_PREFIX, string.format("i%04dtofubag %s", counter, command), "WHISPER", UnitName("player"));
end

local function Order(verb, item, argument)
	Send("item " .. verb .. " " .. scope .. " " .. item.guid .. (argument and (" " .. argument) or ""));
end

local function LinkString(item)
	return string.format("item:%d:%d:%d:%d:%d:0:%d:%d:%d", item.entry, item.enchant, item.gem1, item.gem2, item.gem3, item.random, item.factor, state and state.level or 0);
end

-- The full link and the quality, or nil while the client does not know the item yet.
local function KnownLink(item)
	local _, link, quality = GetItemInfo(LinkString(item));
	return link, quality;
end

-- ---------------- Status line

local function PaintHint()
	window.footer:SetText(mode.hint);
	window.footer:SetTextColor(SOFT[1], SOFT[2], SOFT[3]);
	statusUntil = nil;
end

local function Status(text)
	window.footer:SetText(text);
	window.footer:SetTextColor(WHITE[1], WHITE[2], WHITE[3]);
	statusUntil = GetTime() + STATUS_TIME;
end

-- ---------------- Carrying an item

local function DropCarried()
	carried = nil;
	if (carry) then
		carry:Hide();
	end
end

local function PickUp(cell)
	if (not cell.item) then
		return;
	end
	if (not carry) then
		carry = CreateFrame("Frame", nil, UIParent);
		carry:SetWidth(CELL);
		carry:SetHeight(CELL);
		carry:SetFrameStrata("TOOLTIP");
		carry.icon = carry:CreateTexture(nil, "ARTWORK");
		carry.icon:SetAllPoints(carry);
		carry:SetScript("OnUpdate", function(self)
			local x, y = GetCursorPosition();
			local scale = self:GetEffectiveScale();
			self:ClearAllPoints();
			self:SetPoint("CENTER", UIParent, "BOTTOMLEFT", x / scale, y / scale);
		end);
	end
	carried = {item = cell.item, where = cell.where};
	carry.icon:SetTexture(GetItemIcon(cell.item.entry));
	carry:Show();
	GameTooltip:Hide();
end

StaticPopupDialogs["TOFUBOT_BAG_BIND"] = {
	text = "Putting on %s binds it to %s. Do it?",
	button1 = YES,
	button2 = NO,
	OnAccept = function(self, data) Order("equip", data.item, data.slot); end,
	timeout = 0,
	whileDead = 1,
	hideOnEscape = 1,
};

StaticPopupDialogs["TOFUBOT_BAG_DESTROY"] = {
	text = "Destroy %s? It belongs to %s and cannot be brought back.",
	button1 = YES,
	button2 = NO,
	OnAccept = function(self, data) Order("destroy", data.item); end,
	timeout = 0,
	whileDead = 1,
	hideOnEscape = 1,
	showAlert = 1,
};

local function Ask(which, item, slot)
	local dialog = StaticPopup_Show(which, (KnownLink(item) or "this item") .. (item.count > 1 and " x" .. item.count or ""), scope);
	if (dialog) then
		dialog.data = {item = item, slot = slot};
	end
end

local function EquipIt(item, slot)
	if (Has(item, FLAG_BINDS)) then
		Ask("TOFUBOT_BAG_BIND", item, slot);
	else
		Order("equip", item, slot);
	end
end

-- target: a cell, or the box around a pane's cells.
local function DropOn(target)
	local from, item = carried.where, carried.item;
	local to, slot = target and target.where, target and target.slot;
	DropCarried();
	if (not to or (to == "g" and (not slot or (from == "g" and target.item == item)))) then
		return;
	elseif (to == "g") then
		EquipIt(item, slot);
	elseif (to == "b" and from == "g") then
		Order("takeoff", item);
	elseif (to ~= from) then
		Order("move", item, to == "b" and "bags" or "bank");
	end
end

-- ---------------- Clicks and tooltips on a cell

local function RightClick(cell)
	local item, where = cell.item, cell.where;
	if (mode.key == "sell") then
		Order("mark", item, Has(item, FLAG_MARKED) and "off" or "on");
	elseif (mode.key == "destroy") then
		if (where == "g") then
			Status("Take it off first.");
		else
			Ask("TOFUBOT_BAG_DESTROY", item);
		end
	elseif (where == "g") then
		Order("takeoff", item);
	elseif (where == "k") then
		Order("move", item, "bags");
	elseif (Has(item, FLAG_OPENS) or Has(item, FLAG_USE) or Has(item, FLAG_LOCKED)) then
		Order("use", item);
	elseif (Has(item, FLAG_GEAR)) then
		EquipIt(item);
	else
		Status("Nothing to do with that. Drag it to the bank, or pick Sell or Destroy.");
	end
end

local function RightClickText(cell)
	local item, where = cell.item, cell.where;
	if (mode.key == "sell") then
		if (where ~= "b") then
			return nil;
		elseif (Has(item, FLAG_NO_SALE)) then
			return "Cannot be marked for sale.";
		end
		return Has(item, FLAG_MARKED) and "Right-click to take the sale mark off" or "Right-click to mark it for sale";
	elseif (mode.key == "destroy") then
		return where ~= "g" and "Right-click to destroy it" or nil;
	elseif (where == "g") then
		return "Right-click to take it off";
	elseif (where == "k") then
		return "Right-click to move it to the bags";
	elseif (Has(item, FLAG_LOCKED)) then
		return "Locked.";
	elseif (Has(item, FLAG_OPENS)) then
		return "Right-click to open it";
	elseif (Has(item, FLAG_USE)) then
		return "Right-click to use it";
	elseif (Has(item, FLAG_CANNOT_WEAR)) then
		return scope .. " cannot wear this.";
	elseif (Has(item, FLAG_GEAR)) then
		return "Right-click to equip it";
	end
	return nil;
end

local function EnterCell(cell)
	if (carried) then
		return;
	end
	GameTooltip:SetOwner(cell, "ANCHOR_RIGHT");
	if (not cell.item) then
		if (cell.slotTitle) then
			GameTooltip:SetText(cell.slotTitle, 1, 1, 1);
			GameTooltip:Show();
		else
			GameTooltip:Hide();
		end
		return;
	end
	GameTooltip:SetHyperlink(LinkString(cell.item));
	if (Has(cell.item, FLAG_MARKED)) then
		GameTooltip:AddLine("Sold at the next Sell and Restock", 1, 0.82, 0);
	end
	local text = RightClickText(cell);
	if (text) then
		GameTooltip:AddLine(text, 0.65, 0.55, 0);
	end
	GameTooltip:Show();
end

local function HideTip()
	GameTooltip:Hide();
end

local function ClickCell(cell, button)
	if (button == "RightButton") then
		if (carried) then
			DropCarried();
		elseif (cell.item) then
			RightClick(cell);
		end
	elseif (carried) then
		DropOn(cell);
	elseif (cell.item and IsShiftKeyDown()) then
		local link = KnownLink(cell.item);
		if (link) then
			ChatEdit_InsertLink(link);
		end
	else
		PickUp(cell);
	end
end

-- ---------------- Cells and panes

-- An item button. handlers: click(cell, button), enter(cell), pick(cell) and drop(target) for dragging (optional).
local function NewCell(parent, handlers)
	local cell = CreateFrame("Button", nil, parent);
	cell:SetWidth(CELL);
	cell:SetHeight(CELL);
	TofuBotWindowParts.Flat(cell, 0.08, 0.08, 0.11, EDGE);
	cell.icon = cell:CreateTexture(nil, "ARTWORK");
	cell.icon:SetPoint("TOPLEFT", cell, "TOPLEFT", 2, -2);
	cell.icon:SetPoint("BOTTOMRIGHT", cell, "BOTTOMRIGHT", -2, 2);
	cell.count = cell:CreateFontString(nil, "OVERLAY", "NumberFontNormal");
	cell.count:SetPoint("BOTTOMRIGHT", cell, "BOTTOMRIGHT", -2, 2);
	cell.coin = cell:CreateTexture(nil, "OVERLAY");
	cell.coin:SetTexture("Interface\\MoneyFrame\\UI-GoldIcon");
	cell.coin:SetWidth(13);
	cell.coin:SetHeight(13);
	cell.coin:SetPoint("TOPLEFT", cell, "TOPLEFT", 2, -2);
	cell.coin:Hide();
	local light = cell:CreateTexture(nil, "HIGHLIGHT");
	light:SetTexture(1, 1, 1, 0.15);
	light:SetAllPoints(cell);
	cell:RegisterForClicks("LeftButtonUp", "RightButtonUp");
	cell:SetScript("OnClick", handlers.click);
	cell:SetScript("OnEnter", handlers.enter);
	cell:SetScript("OnLeave", HideTip);
	if (handlers.pick) then
		cell:RegisterForDrag("LeftButton");
		cell:SetScript("OnDragStart", handlers.pick);
		cell:SetScript("OnDragStop", handlers.drop);
	end
	return cell;
end

-- Shows an item (or nothing) in a cell. Returns false while the client does not know the item yet.
local function PaintCell(cell, item)
	cell.item = item;
	if (not item) then
		if (cell.emptyTexture) then
			cell.icon:SetTexture(cell.emptyTexture);
			cell.icon:SetVertexColor(0.55, 0.55, 0.55);
		else
			cell.icon:SetTexture(nil);
		end
		cell.count:SetText("");
		cell.coin:Hide();
		cell:SetBackdropBorderColor(EDGE[1], EDGE[2], EDGE[3], 1);
		return true;
	end
	cell.icon:SetTexture(GetItemIcon(item.entry) or "Interface\\Icons\\INV_Misc_QuestionMark");
	if (Has(item, FLAG_CANNOT_WEAR)) then
		cell.icon:SetVertexColor(1, 0.35, 0.35);
	else
		cell.icon:SetVertexColor(1, 1, 1);
	end
	cell.count:SetText(item.count > 1 and item.count or "");
	if (Has(item, FLAG_MARKED)) then
		cell.coin:Show();
	else
		cell.coin:Hide();
	end
	local link, quality = KnownLink(item);
	if (quality) then
		local r, g, b = GetItemQualityColor(quality);
		cell:SetBackdropBorderColor(r, g, b, 1);
	else
		cell:SetBackdropBorderColor(EDGE[1], EDGE[2], EDGE[3], 1);
	end
	return link ~= nil;
end

-- A box of cells with a scroll bar. pane.paint(items, size): items by index from 0, size the number of slots; returns false while an item is not known yet.
local function NewPane(name, parent, where, columns, rows, handlers)
	local pane = CreateFrame("Frame", name, parent);
	pane.where = where;
	pane:SetWidth(columns * PITCH + 2);
	pane:SetHeight(rows * PITCH + 2);
	TofuBotWindowParts.Flat(pane, 0.05, 0.05, 0.07, EDGE);
	pane:EnableMouse(true);
	pane:SetScript("OnMouseUp", handlers.box);
	pane.cells = {};
	pane.items, pane.size = {}, 0;
	pane.scroll = CreateFrame("ScrollFrame", name .. "Scroll", pane, "FauxScrollFrameTemplate");
	pane.scroll:SetPoint("TOPLEFT", pane, "TOPLEFT", 0, -2);
	pane.scroll:SetPoint("BOTTOMRIGHT", pane, "BOTTOMRIGHT", 0, 2);
	for i = 1, columns * rows do
		local cell = NewCell(pane, handlers);
		cell.where = where;
		cell:SetPoint("TOPLEFT", pane, "TOPLEFT", 2 + ((i - 1) % columns) * PITCH, -2 - math.floor((i - 1) / columns) * PITCH);
		cell:SetFrameLevel(pane.scroll:GetFrameLevel() + 2);
		cell:EnableMouseWheel(true);
		cell:SetScript("OnMouseWheel", function(self, delta) ScrollFrameTemplate_OnMouseWheel(pane.scroll, delta); end);
		pane.cells[i] = cell;
	end
	pane.repaint = function()
		local offset = FauxScrollFrame_GetOffset(pane.scroll) * columns;
		local known = true;
		for i, cell in ipairs(pane.cells) do
			local index = offset + i - 1;
			if (index < pane.size) then
				known = PaintCell(cell, pane.items[index]) and known;
				cell:Show();
				if (GameTooltip:IsOwned(cell)) then
					handlers.enter(cell);
				end
			else
				cell.item = nil;
				cell:Hide();
			end
		end
		return known;
	end;
	pane.paint = function(items, size)
		pane.items, pane.size = items, size;
		FauxScrollFrame_Update(pane.scroll, math.ceil(size / columns), rows, PITCH);
		return pane.repaint();
	end;
	pane.scroll:SetScript("OnVerticalScroll", function(self, offset)
		FauxScrollFrame_OnVerticalScroll(self, offset, PITCH, pane.repaint);
	end);
	return pane;
end

-- ---------------- Painting

local function Count(items)
	local used = 0;
	for _ in pairs(items) do
		used = used + 1;
	end
	return used;
end

local function PaintModes()
	for _, button in ipairs(window.modes) do
		if (button.data == mode) then
			button:SetBackdropColor(0.36, 0.29, 0.07, 1);
			button:SetBackdropBorderColor(1, 0.82, 0, 1);
			button.text:SetTextColor(1, 1, 1);
		else
			button:SetBackdropColor(0.11, 0.11, 0.15, 1);
			button:SetBackdropBorderColor(0.33, 0.32, 0.29, 1);
			button.text:SetTextColor(SOFT[1], SOFT[2], SOFT[3]);
		end
	end
end

-- The client asks the server for an item it does not know when a tooltip shows it.
local function FetchUnknown()
	for _, where in ipairs({"g", "b", "k"}) do
		for _, item in pairs(state[where]) do
			if (not KnownLink(item)) then
				window.fetcher:SetOwner(UIParent, "ANCHOR_NONE");
				window.fetcher:SetHyperlink("item:" .. item.entry);
			end
		end
	end
end

local function Refresh()
	local shown = state or {level = 0, copper = 0, size = {b = 0, k = 0}, g = {}, b = {}, k = {}};
	local known = true;
	for _, cell in ipairs(window.gear) do
		known = PaintCell(cell, shown.g[cell.slot]) and known;
		if (GameTooltip:IsOwned(cell)) then
			EnterCell(cell);
		end
	end
	known = window.bags.paint(shown.b, shown.size.b) and known;
	known = window.bank.paint(shown.k, shown.size.k) and known;
	if (state) then
		window.who:SetText(scope .. ", level " .. state.level .. ", " .. GetCoinTextureString(state.copper));
		window.bagsCount:SetText(Count(state.b) .. " of " .. state.size.b);
		window.bankCount:SetText(Count(state.k) .. " of " .. state.size.k);
		if (not known) then
			FetchUnknown();
		end
	else
		window.who:SetText(scope .. ": loading...");
		window.bagsCount:SetText("");
		window.bankCount:SetText("");
	end
	fetches = known and 0 or fetches + 1;
	unknownAt = not known and fetches < MAX_FETCHES and GetTime() + 1 or nil;
end

-- ---------------- Building the window

local function BuildMode(index, data)
	local button = CreateFrame("Button", nil, window);
	button.data = data;
	button:SetWidth(100);
	button:SetHeight(26);
	button:SetPoint("TOPLEFT", window, "TOPLEFT", 18 + (index - 1) * 106, -62);
	TofuBotWindowParts.Flat(button, 0.11, 0.11, 0.15, {0.33, 0.32, 0.29});
	button.text = TofuBotWindowParts.Text(button, 13, WHITE, "CENTER");
	button.text:SetPoint("CENTER", button, "CENTER", 0, 0);
	button.text:SetText(data.title);
	button:SetScript("OnClick", function()
		mode = data;
		DropCarried();
		PaintModes();
		PaintHint();
	end);
	button:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_BOTTOMRIGHT");
		GameTooltip:AddLine(data.title, 1, 0.82, 0);
		for _, line in ipairs(data.tip) do
			GameTooltip:AddLine(line, 1, 1, 1, 1);
		end
		GameTooltip:Show();
	end);
	button:SetScript("OnLeave", HideTip);
	return button;
end

local function BuildLabel(text, x)
	local label = TofuBotWindowParts.Text(window, 13, GOLD);
	label:SetPoint("TOPLEFT", window, "TOPLEFT", x, -TOP + 20);
	label:SetText(text);
	local count = TofuBotWindowParts.Text(window, 12, SOFT);
	count:SetPoint("LEFT", label, "RIGHT", 8, 0);
	return count;
end

local function Build()
	local bankX = BAGS_X + BAG_COLUMNS * PITCH + 2 + 34;
	local width = bankX + BANK_COLUMNS * PITCH + 2 + 34;
	window = TofuBotWindowParts.Window("TofuBotInventory", "Manage Inventory", width, TOP + ROWS * PITCH + 44, "");
	window.who = TofuBotWindowParts.Text(window, 12, WHITE);
	window.who:SetPoint("TOPLEFT", window, "TOPLEFT", 18, -40);
	window.modes = {};
	for i, data in ipairs(MODES) do
		window.modes[i] = BuildMode(i, data);
	end
	window.fetcher = CreateFrame("GameTooltip", "TofuBotInventoryFetcher", UIParent, "GameTooltipTemplate");

	local handlers = {
		click = ClickCell,
		enter = EnterCell,
		pick = PickUp,
		drop = function()
			if (carried) then
				DropOn(GetMouseFocus());
			end
		end,
		box = function(pane, button)
			if (carried and button == "LeftButton") then
				DropOn(pane);
			else
				DropCarried();
			end
		end,
	};

	BuildLabel("Gear", GEAR_X);
	window.gear = {};
	local function AddGear(list, place)
		for i, entry in ipairs(list) do
			local cell = NewCell(window, handlers);
			local _, texture = GetInventorySlotInfo(entry[2]);
			cell.where, cell.slot, cell.emptyTexture, cell.slotTitle = "g", entry[1], texture, _G[string.upper(entry[2])];
			local x, y = place(i);
			cell:SetPoint("TOPLEFT", window, "TOPLEFT", GEAR_X + x, -TOP - y);
			table.insert(window.gear, cell);
		end
	end
	AddGear(GEAR_LEFT, function(i) return 0, (i - 1) * PITCH; end);
	AddGear(GEAR_RIGHT, function(i) return 88, (i - 1) * PITCH; end);
	AddGear(GEAR_BOTTOM, function(i) return 10 + (i - 1) * PITCH, 8 * PITCH + 10; end);

	window.bagsCount = BuildLabel("Bags", BAGS_X);
	window.bags = NewPane("TofuBotInventoryBags", window, "b", BAG_COLUMNS, ROWS, handlers);
	window.bags:SetPoint("TOPLEFT", window, "TOPLEFT", BAGS_X, -TOP);
	window.bankCount = BuildLabel("Bank", bankX);
	window.bank = NewPane("TofuBotInventoryBank", window, "k", BANK_COLUMNS, ROWS, handlers);
	window.bank:SetPoint("TOPLEFT", window, "TOPLEFT", bankX, -TOP);

	window:SetScript("OnMouseUp", DropCarried);
	window:SetScript("OnShow", function()
		state, incoming = nil, nil;
		askedAt = GetTime();
		Send("open " .. scope);
		PaintModes();
		PaintHint();
		Refresh();
	end);
	window:SetScript("OnHide", function()
		DropCarried();
		StaticPopup_Hide("TOFUBOT_BAG_BIND");
		StaticPopup_Hide("TOFUBOT_BAG_DESTROY");
		Send("close");
	end);
	window:SetScript("OnUpdate", function()
		local now = GetTime();
		if (askedAt and now - askedAt > ANSWER_WAIT) then
			askedAt = nil;
			window.who:SetText("The server did not answer.");
		end
		if (statusUntil and now > statusUntil) then
			PaintHint();
		end
		if (unknownAt and now > unknownAt) then
			Refresh();
		end
	end);
end

-- ---------------- The server's answers

local function ReadItem(text)
	local where, index, rest = string.match(text, "^([gbk])(%d+),(.+)$");
	if (not where) then
		return;
	end
	local v = {};
	for number in string.gmatch(rest, "%-?%d+") do
		table.insert(v, tonumber(number));
	end
	if (#v < 4) then
		return;
	end
	incoming[where][tonumber(index)] = {guid = v[1], entry = v[2], count = v[3], flags = v[4], enchant = v[5] or 0, gem1 = v[6] or 0, gem2 = v[7] or 0, gem3 = v[8] or 0, random = v[9] or 0, factor = v[10] or 0};
end

local function OnServerMessage(message)
	local kind, body = string.sub(message, 1, 1), string.sub(message, 2);
	if (kind == "B") then
		local name, level, class, copper, bags, bank = string.match(body, "^([^%^]+)%^(%d+)%^(%d+)%^(%d+)%^(%d+)%^(%d+)$");
		-- An answer for a bot the window showed before.
		incoming = name == scope and {level = tonumber(level), class = tonumber(class), copper = tonumber(copper), size = {b = tonumber(bags), k = tonumber(bank)}, g = {}, b = {}, k = {}} or nil;
	elseif (kind == "I" and incoming) then
		for text in string.gmatch(body, "[^~]+") do
			ReadItem(text);
		end
	elseif (kind == "E" and incoming) then
		state, incoming, askedAt, fetches = incoming, nil, nil, 0;
		Refresh();
	elseif (kind == "S") then
		Status(body);
	elseif (kind == "X") then
		state, incoming, askedAt = nil, nil, nil;
		DropCarried();
		Refresh();
		window.who:SetText(body);
	end
end

local watcher = CreateFrame("Frame", "TofuBotInventoryWatcher", UIParent);
watcher:RegisterEvent("CHAT_MSG_ADDON");
watcher:SetScript("OnEvent", function(self, event, prefix, message, channel, sender)
	if (prefix == BAG_PREFIX and message and sender == UnitName("player") and window and window:IsShown()) then
		OnServerMessage(message);
	end
end);

-- ---------------- Used by the bar and other windows

TofuBotItemParts = {Cell = NewCell, PaintCell = PaintCell, Pane = NewPane, LinkString = LinkString};

function CommandShowInventory()
	if (not TofuBotTargetIsGroupBot()) then
		if (window and window:IsShown()) then
			window:Hide();
		else
			DisplayInfomation("Target one of your group's bots first.");
		end
		return;
	end
	local name = UnitName("target");
	if (window and window:IsShown()) then
		window:Hide();
		if (name == scope) then
			return;
		end
	end
	if (not window) then
		Build();
	end
	scope = name;
	window:Show();
end

function TofuBotHideInventory()
	if (window) then
		window:Hide();
	end
end


function TofuBotSplit(str, split_char)
    local sub_str_tab = {};
    while (true) do
        local pos = string.find(str, split_char);
        if (not pos) then
            sub_str_tab[#sub_str_tab + 1] = str;
            break;
        end
        local sub_str = string.sub(str, 1, pos - 1);
        sub_str_tab[#sub_str_tab + 1] = sub_str;
        str = string.sub(str, pos + 1, #str);
    end

    return sub_str_tab;
end

function TofuBotCloseAll()
	TofuBotHideAllSubFrame();
	TofuBotCloseAllBagsFrame();
	TofuBotClearAllQRFrame();
	TofuBotHideStrategyEditor();
	TofuBotHideSpellbook();
	TofuBotHideInviteWindows();
	TofuBotHideAutoBehaviors();
	TofuBotHideProfession();
	TofuBotHideInventory();
	TofuBotFrame:Hide();
	if (type(TofuBotCharConfig) ~= "table") then
		TofuBotCharConfig = {};
	end
	TofuBotCharConfig.hidden = true;
	DisplayInfomation("Bot action bar closed. It stays closed on this character until you type /tofubot in chat.");
end

-- ---------------- The bar (Tofu Worldview layout: slots from TofuBotSlots in Commands.lua)

local SLOT_PITCH = 36;      -- distance between slot buttons (slot names show only in the key bindings)
local BUTTON_SIZE = 32;
local FLYOUT_STEP = 34;     -- distance between buttons in a flyout
local FLYOUT_ROWS = 10;     -- a flyout starts a new column after this many buttons
local BAR_PAD = 6;
local ARROW_WIDTH = 16;     -- the arrow at the far right, half as wide as a slot
local ARROW_ICON = 20;

-- The targeting line of a button's tooltip, by command type; a command's own "targeting" replaces it.
local TARGET_BOT_OR_GROUP = "Send command to target bot only, or to the whole group if no target.";
local TARGETING = {
	[2] = "Target one of your bots first.",
	[3] = "Target an enemy first. Sent to the whole group.",
	[4] = "Sent to the whole group.",
	[5] = TARGET_BOT_OR_GROUP,
	[6] = TARGET_BOT_OR_GROUP,
};

-- Short text on the icon's corner (vehicle slot numbers, roles); digits use the large font.
local function SetBadge(fontString, text)
	if (fontString == nil) then
		return;
	end
	if (text == nil) then
		fontString:SetText("");
		return;
	end
	if (string.match(text, "^%d+$")) then
		fontString:SetFontObject(NumberFontNormalLarge);
	else
		fontString:SetFontObject(NumberFontNormal);
	end
	fontString:SetText(text);
end

local function DecorateButton(button, command)
	if (button.Icon == nil) then
		button.Icon = button:CreateTexture(nil, "BACKGROUND");
		button.Icon:SetAllPoints(button);
		button:SetPushedTexture([[Interface\Buttons\UI-Quickslot-Depress]]);
		button:SetHighlightTexture([[Interface\Buttons\UI-Common-MouseHilight]], "ADD");
		button.Badge = button:CreateFontString(nil, "OVERLAY");
		button.Badge:SetFontObject(NumberFontNormal);
		button.Badge:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", -2, 2);
		button.Badge:SetJustifyH("RIGHT");
	end
	button.Icon:SetTexture(command.texture or GetIconPathByIndex(command.icon));
	button.Icon:Show();
	-- Tofu: a button whose server command does not exist yet is grey.
	local shade = command.todo and 0.45 or 1;
	button.Icon:SetDesaturated(command.todo and 1 or nil);
	button.Icon:SetVertexColor(shade, shade, shade);
	SetBadge(button.Badge, command.badge);
end

function GetIconPathByIndex(index)
	return TofuBotCommandIconsPath[index];
end

local function SlotButton(slotIndex)
	return _G["TofuBotCommandButton"..tostring(slotIndex)];
end

-- Makes command id the slot's quick command (its icon and left click); save remembers it account-wide by slot name.
function TofuBotSetSlotCommand(slotButton, id, save)
	local command = TofuBotCommandById[id];
	if (slotButton == nil or slotButton.slot == nil or command == nil or command.slot ~= slotButton.slot.key) then
		return;
	end
	slotButton.comIndex = id;
	DecorateButton(slotButton, command);
	if (save == true) then
		TofuBotCommandBarConfig[slotButton.slot.key] = id;
	end
end

-- The Distance button: flips close and wide, tells the bots, and redraws itself (in the flyout, and on the bar when pinned there).
function CommandToggleFormationDistance(index)
	if (GetNumPartyMembers() == 0 and GetNumRaidMembers() == 0) then
		DisplayInfomation("You are not in a group with any bots.");
		return;
	end
	TofuBotSetFormationWide(not TofuBotFormationWide);
	TofuBotSendLines({"formation "..(TofuBotFormationWide and "wide" or "close")}, "PARTY");
	local command = TofuBotCommandById[index];
	local button = _G["TofuBotSubCommandButton"..tostring(index)];
	if (button ~= nil) then
		DecorateButton(button, command);
		if (GameTooltip:IsOwned(button)) then
			CommandButton_OnEnter(button, index, 2);
		end
	end
	local slotButton = SlotButton(TofuBotSlotByKey[command.slot].index);
	if (slotButton ~= nil and slotButton.comIndex == index) then
		DecorateButton(slotButton, command);
		if (GameTooltip:IsOwned(slotButton)) then
			CommandButton_OnEnter(slotButton, index, 1);
		end
	end
end

-- A flyout button's right click: it becomes its slot's quick command.
function ResetCommandToAction(self, index, save)
	TofuBotSetSlotCommand(SlotButton(self.groupIndex), index, save);
	TofuBotHideAllSubFrame();
end

local function BuildFlyout(slotButton, slot)
	local flyout = CreateFrame("Frame", "TofuBotSubFrame"..tostring(slot.index), slotButton);
	flyout.groupIndex = slot.index;
	flyout:EnableMouse(true);
	local count = #slot.commands;
	local columns = math.ceil(count / FLYOUT_ROWS);
	local rows = math.min(count, FLYOUT_ROWS);
	flyout:SetWidth(columns * FLYOUT_STEP - (FLYOUT_STEP - BUTTON_SIZE));
	flyout:SetHeight(rows * FLYOUT_STEP - (FLYOUT_STEP - BUTTON_SIZE));
	flyout:SetPoint("BOTTOMLEFT", slotButton, "TOPLEFT", 0, 4);
	for k, command in ipairs(slot.commands) do
		local button = CreateFrame("Button", "TofuBotSubCommandButton"..tostring(command.id), flyout, "TofuBotCommandSubButtonTemplate");
		button.groupIndex = slot.index;
		button.comIndex = command.id;
		local column = math.floor((k - 1) / FLYOUT_ROWS);
		local row = (k - 1) % FLYOUT_ROWS;
		button:SetPoint("BOTTOMLEFT", flyout, "BOTTOMLEFT", column * FLYOUT_STEP, row * FLYOUT_STEP);
		DecorateButton(button, command);
		button:Show();
	end
	flyout:Hide();
	return flyout;
end

local function BuildSlot(slot)
	local slotButton = CreateFrame("Button", "TofuBotCommandButton"..tostring(slot.index), TofuBotFrame, "TofuBotCommandButtonTemplate");
	slotButton.slot = slot;
	slotButton.groupIndex = slot.index;
	slotButton.showMenu = false;
	slotButton:SetPoint("TOPLEFT", TofuBotFrame, "TOPLEFT", BAR_PAD + (SLOT_PITCH - BUTTON_SIZE) / 2 + (slot.index - 1) * SLOT_PITCH, -6);
	slotButton.Label = slotButton:CreateFontString("TofuBotCommandButton"..tostring(slot.index).."Label", "OVERLAY", "NumberFontNormalSmallGray");
	slotButton.Label:SetPoint("TOPLEFT", slotButton, "TOPLEFT", 1, -2);
	slotButton.Label:SetJustifyH("LEFT");
	if (#slot.commands > 1) then
		slotButton.flyout = BuildFlyout(slotButton, slot);
	end
	local saved = TofuBotCommandBarConfig[slot.key];
	if (saved ~= nil and TofuBotCommandById[saved] ~= nil and TofuBotCommandById[saved].slot == slot.key) then
		TofuBotSetSlotCommand(slotButton, saved, false);
	else
		TofuBotCommandBarConfig[slot.key] = nil;
		TofuBotSetSlotCommand(slotButton, slot.default, false);
	end
	slotButton:Show();
	return slotButton;
end

local function BuildCloseButton()
	local button = CreateFrame("Button", "TofuBotCommandButtonFunc", TofuBotFrame, "TofuBotCommandButtonTemplate");
	button.groupIndex = 0;
	button.comIndex = 0;
	button.Label = button:CreateFontString("TofuBotCommandButtonFuncLabel", "OVERLAY", "NumberFontNormalSmallGray");
	button.Label:SetPoint("TOPLEFT", button, "TOPLEFT", 1, -2);
	DecorateButton(button, TofuBotCloseCommand);
	button:Show();
end

-- ---------------- Short and full bar: slots 1 to TofuBotShortBarSlots (Commands.lua), or all of them

-- Sets the bar's width and keeps its left end where it is on screen; it moves left only as far as it must to stay on the screen. Before the bar has a place on screen only the width is set.
local function SetBarWidth(width)
	local left, top = TofuBotFrame:GetLeft(), TofuBotFrame:GetTop();
	local screenRight = UIParent:GetRight();
	if (math.abs(TofuBotFrame:GetWidth() - width) < 0.5) then
		return;
	end
	TofuBotFrame:SetWidth(width);
	if (left == nil or top == nil or screenRight == nil) then
		return;
	end
	screenRight = screenRight * UIParent:GetEffectiveScale() / TofuBotFrame:GetEffectiveScale();
	left = math.max(0, math.min(left, screenRight - width));
	TofuBotFrame:ClearAllPoints();
	TofuBotFrame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top);
	-- The client saves the place of a frame only when the player placed it.
	TofuBotFrame:SetUserPlaced(true);
end

function TofuBotLayoutBar()
	local expanded = TofuBotCharConfig.expanded == true;
	local shown = expanded and #TofuBotSlots or TofuBotShortBarSlots;
	for i=1, #TofuBotSlots do
		local slotButton = SlotButton(i);
		if (i <= shown) then
			slotButton:Show();
		else
			slotButton:Hide();
			slotButton.showMenu = false;
			if (slotButton.flyout ~= nil) then
				slotButton.flyout:Hide();
			end
		end
	end
	local gap = (SLOT_PITCH - BUTTON_SIZE) / 2;
	local x = BAR_PAD + shown * SLOT_PITCH + gap;
	TofuBotCommandButtonFunc:ClearAllPoints();
	TofuBotCommandButtonFunc:SetPoint("TOPLEFT", TofuBotFrame, "TOPLEFT", x, -6);
	x = x + BUTTON_SIZE + gap;
	TofuBotExpandButton:ClearAllPoints();
	TofuBotExpandButton:SetPoint("TOPLEFT", TofuBotFrame, "TOPLEFT", x, -6);
	TofuBotExpandButton.Icon:SetTexture(expanded and [[Interface\Buttons\UI-SpellbookIcon-PrevPage-Up]] or [[Interface\Buttons\UI-SpellbookIcon-NextPage-Up]]);
	SetBarWidth(x + ARROW_WIDTH + gap + BAR_PAD);
end

function TofuBotToggleBar()
	TofuBotCharConfig.expanded = not TofuBotCharConfig.expanded or nil;
	GameTooltip:Hide();
	TofuBotLayoutBar();
end

local function BuildExpandButton()
	local button = CreateFrame("Button", "TofuBotExpandButton", TofuBotFrame);
	button:SetWidth(ARROW_WIDTH);
	button:SetHeight(BUTTON_SIZE);
	button.Icon = button:CreateTexture(nil, "ARTWORK");
	button.Icon:SetWidth(ARROW_ICON);
	button.Icon:SetHeight(ARROW_ICON);
	button.Icon:SetPoint("CENTER", button, "CENTER", 0, 0);
	button:SetHighlightTexture([[Interface\Buttons\UI-Common-MouseHilight]], "ADD");
	button:SetScript("OnClick", TofuBotToggleBar);
	button:SetScript("OnEnter", function(self)
		local first, last = TofuBotShortBarSlots + 1, #TofuBotSlots;
		GameTooltip:SetOwner(self, "ANCHOR_TOPRIGHT");
		GameTooltip:AddLine(TofuBotCharConfig.expanded and "Show Fewer Slots" or "Show More Slots", 1, 0.82, 0, 1);
		GameTooltip:AddLine((TofuBotCharConfig.expanded and "Hides" or "Shows").." slots "..first.." to "..last..", "..TofuBotSlots[first].name.." to "..TofuBotSlots[last].name..".", 1, 1, 1, 1);
		GameTooltip:AddLine("Key bindings of hidden slots keep working. The bar stays as you leave it on this character.", 0.6, 0.6, 0.6, 1);
		GameTooltip:Show();
	end);
	button:SetScript("OnLeave", function() GameTooltip:Hide(); end);
	button:Show();
end

-- The bar has no parent, so its size does not follow the UI scale; the client hides only UIParent for a race intro, other full-screen views, and Alt-Z. A child of UIParent takes the bar along. The player's own choice (TofuBotCharConfig.hidden) is not touched.
local function FollowInterfaceVisibility()
	local hiddenWithInterface = false;
	local watcher = CreateFrame("Frame", nil, UIParent);
	watcher:SetScript("OnHide", function()
		if (TofuBotFrame:IsShown()) then
			hiddenWithInterface = true;
			TofuBotFrame:Hide();
		end
	end);
	watcher:SetScript("OnShow", function()
		if (hiddenWithInterface) then
			hiddenWithInterface = false;
			if (not TofuBotCharConfig.hidden) then
				TofuBotFrame:Show();
			end
		end
	end);
end

function InitializeTofuBotFrame()
	if (TofuBotFrame.Inited == true) then
		return;
	end
	TofuBotFrame.Inited = true;

	if (type(TofuBotCommandBarConfig) ~= "table") then
		TofuBotCommandBarConfig = {};
	end
	if (type(TofuBotCharConfig) ~= "table") then
		TofuBotCharConfig = {};
	end
	-- Quick commands are saved by slot key; drop those of slots that do not exist.
	for key, _ in pairs(TofuBotCommandBarConfig) do
		if (TofuBotSlotByKey[key] == nil) then
			TofuBotCommandBarConfig[key] = nil;
		end
	end

	for _, slot in ipairs(TofuBotSlots) do
		BuildSlot(slot);
	end
	BuildCloseButton();
	BuildExpandButton();
	TofuBotFrame:SetHeight(6 + BUTTON_SIZE + 6);
	TofuBotLayoutBar();
	TofuBotUpdateHotkeys();
	FollowInterfaceVisibility();
end

-- kind 1: a slot on the bar (or the close button); kind 2: a button in a flyout; kind 3: a button in the Profession window.
function CommandButton_OnEnter(self, index, kind)
	local command = TofuBotCommandById[index];
	if (command == nil) then
		return;
	end
	GameTooltip:SetOwner(self, "ANCHOR_TOPRIGHT");
	-- The layout is described at the top of Commands.lua.
	GameTooltip:AddLine(command.title, 1, 0.82, 0, 1);
	if (command.family ~= nil) then
		GameTooltip:AddLine(command.family, 0.6, 0.6, 0.6, 1);
	end
	local targeting = command.targeting or TARGETING[command.type];
	if (targeting ~= nil) then
		GameTooltip:AddLine(targeting, 0, 0.85, 0.85, 1);
	end
	GameTooltip:AddLine(command.help, 1, 1, 1, 1);
	if (command.detail ~= nil) then
		GameTooltip:AddLine(command.detail, 0.6, 0.6, 0.6, 1);
	end
	if (command.todo) then
		GameTooltip:AddLine("Not built yet.", 1, 0.3, 0.3, 1);
		GameTooltip:Show();
		return;
	end
	local left = command.realize ~= nil and "Left-click to open window" or "Left-click to send command";
	left = command.clickText or left;
	local clicks = left..".";
	if (index == 0) then
		clicks = "Left-click to close windows; right-click to close the bar.";
	elseif (kind == 1 and self.flyout ~= nil) then
		clicks = left.."; right-click to open menu.";
	elseif (kind == 2) then
		clicks = left.."; right-click to pin command.";
	end
	GameTooltip:AddLine(clicks, 0.65, 0.55, 0, 1);
	GameTooltip:Show();
end

-- A slot's right click: opens its flyout (closing any other) or closes it.
function TofuBotToggleFlyout(slotButton)
	if (slotButton.groupIndex == 0) then
		TofuBotCloseAll();
		return;
	end
	local flyout = slotButton.flyout;
	if (flyout == nil) then
		return;
	end
	if (flyout:IsShown()) then
		TofuBotHideAllSubFrame();
	else
		TofuBotHideAllSubFrame();
		flyout:Show();
		slotButton.showMenu = true;
	end
end

function TofuBotHideAllSubFrame()
	for i=1, #TofuBotSlots do
		local slotButton = SlotButton(i);
		if (slotButton ~= nil) then
			slotButton.showMenu = false;
			if (slotButton.flyout ~= nil) then
				slotButton.flyout:Hide();
			end
		end
	end
end

function TofuBotUpdateHotkeys()
	for i=1, #TofuBotSlots do
		local label = _G["TofuBotCommandButton"..tostring(i).."Label"];
		if (label ~= nil) then
			local key = GetBindingKey("CLICK TofuBotCommandButton"..tostring(i)..":LeftButton");
			label:SetText(key and GetBindingText(key, "KEY_", 1) or "");
		end
	end
	local closeLabel = _G["TofuBotCommandButtonFuncLabel"];
	if (closeLabel ~= nil) then
		local key = GetBindingKey("CLICK TofuBotCommandButtonFunc:LeftButton");
		closeLabel:SetText(key and GetBindingText(key, "KEY_", 1) or "");
	end
end

-- ---------------- Sending

local function InGroup()
	return GetNumPartyMembers() > 0 or GetNumRaidMembers() > 0;
end

function TofuBotSendLines(lines, channel, target)
	for _, line in ipairs(lines) do
		SendChatMessage(line, channel, nil, target);
	end
end

-- True when the target is a member of your party or raid other than you (one of your bots).
function TofuBotTargetIsGroupBot()
	if (not UnitExists("target") or not UnitIsPlayer("target") or UnitIsUnit("target", "player")) then
		return false;
	end
	return UnitInParty("target") ~= nil or UnitInRaid("target") ~= nil;
end

-- Tofu: a command with a confirm text asks first ("%s" becomes the targeted bot or every bot in your group).
StaticPopupDialogs["TOFUBOT_CONFIRM_COMMAND"] = {
	text = "%s",
	button1 = YES,
	button2 = NO,
	OnAccept = function(self, data)
		TofuBotRunCommand(data);
	end,
	timeout = 0,
	whileDead = 1,
	hideOnEscape = 1,
};

function SubCommandButton_OnLeftClick(index)
	local command = TofuBotCommandById[index];
	if (command == nil) then
		DisplayInfomation("Command "..tostring(index).." not found.");
		return;
	end
	if (command.todo) then
		DisplayInfomation("'"..command.title.."' is not built yet.");
		return;
	end
	if (command.confirm ~= nil) then
		local who = "every bot in your group";
		if (TofuBotTargetIsGroupBot()) then
			who = UnitName("target");
		end
		local dialog = StaticPopup_Show("TOFUBOT_CONFIRM_COMMAND", string.format(command.confirm, who));
		if (dialog ~= nil) then
			dialog.data = index;
		end
		return;
	end
	TofuBotRunCommand(index);
end

function TofuBotRunCommand(index)
	local command = TofuBotCommandById[index];
	if (command == nil) then
		return;
	end
	if (command.realize ~= nil) then
		local realize = _G[command.realize];
		if (realize ~= nil) then
			realize(index);
		end
		return;
	end
	if (command.type == 1) then
		TofuBotSendLines(command.lines, "SAY");
	elseif (command.type == 2) then
		if (not UnitExists("target")) then
			DisplayInfomation("You have no target selected.");
			return;
		end
		if (UnitInParty("target") == nil and UnitInRaid("target") == nil) then
			DisplayInfomation("Target is not in your group.");
			return;
		end
		TofuBotSendLines(command.lines, "WHISPER", UnitName("target"));
	elseif (command.type == 3) then
		if (not UnitExists("target")) then
			DisplayInfomation("You have no target selected.");
			return;
		end
		if (not InGroup()) then
			DisplayInfomation("You are not in a group with any bots.");
			return;
		end
		TofuBotSendLines(command.lines, "PARTY");
	elseif (command.type == 4) then
		if (not InGroup()) then
			DisplayInfomation("You are not in a group with any bots.");
			return;
		end
		TofuBotSendLines(command.lines, "PARTY");
	elseif (command.type == 5) then
		if (TofuBotTargetIsGroupBot()) then
			TofuBotSendLines(command.lines, "WHISPER", UnitName("target"));
			DisplayInfomation("Sent '"..command.title.."' to "..UnitName("target")..".");
		elseif (InGroup()) then
			TofuBotSendLines(command.groupLines or command.lines, "PARTY");
		else
			DisplayInfomation("You are not in a group with any bots.");
		end
	elseif (command.type == 6) then
		if (TofuBotTargetIsGroupBot()) then
			SendChatMessage(string.format(command.sendTarget, UnitName("target")), "SAY");
			DisplayInfomation("Sent '"..command.title.."' to "..UnitName("target")..".");
		elseif (InGroup()) then
			TofuBotSendLines(command.lines, "SAY");
		else
			DisplayInfomation("You are not in a group with any bots.");
		end
	end
end

function InspectFrame_Show(unit)
	if(InspectFrame) then
		DoInspectFrameShow(unit);
	else
		if( IsAddOnLoaded("Blizzard_InspectUI") == nil) then
			local loaded, reason = LoadAddOn("Blizzard_InspectUI");
			if( loaded == nil) then
				DisplayInfomation("Window initialization failed: "..reason);
			else
				DoInspectFrameShow(unit);
			end
		end
	end
end

function DoInspectFrameShow(unit)
	if(InspectFrame) then
		HideUIPanel(InspectFrame);
		if ( CanInspect(unit, true) ) then
			NotifyInspect(unit);
			InspectFrame.unit = unit;
			InspectSwitchTabs(1);
			ShowUIPanel(InspectFrame);
			InspectFrame_UpdateTalentTab();
			DisplayInfomation("InspectFrame_Show "..UnitName(unit));
		end	
	end
end



function TofuBotClearAllQRFrame()
	for i=1, #(TofuBotFrame.ShowedQRs) do
		local qr = TofuBotFrame.ShowedQRs[i];
		qr.showTick = 0;
		qr:Hide();
		qr:SetParent(nil);
	end
	TofuBotFrame.ShowedQRs = {};
end

function TofuBotRemoveByQRFrame(targetQR)
	for i=1, #(TofuBotFrame.ShowedQRs) do
		if (TofuBotFrame.ShowedQRs[i]:GetName() == targetQR:GetName()) then
			table.remove(TofuBotFrame.ShowedQRs,i);
			return;
		end
	end
end

function DisplayInfomation(info)
	DEFAULT_CHAT_FRAME:AddMessage("|cff00cccc"..info.."|r");--ChatFrame1
end

function CanAddToTofuBotFrame(targetName)
	for i=1, #(TofuBotFrame.ShowedBags) do
		if (TofuBotFrame.ShowedBags[i]:GetName() == targetName) then
			return false;
		end
	end
	return true;
end

function AddToTofuBotFrame(bagsFrame, targetName)
	for i=1, #(TofuBotFrame.ShowedBags) do
		if (TofuBotFrame.ShowedBags[i]:GetName() == targetName) then
			return false;
		end
	end
	table.insert(TofuBotFrame.ShowedBags, bagsFrame);
	return true;
end

function RemoveFromTofuBotFrame(bagsFrame)
	for i=1, #(TofuBotFrame.ShowedBags) do
		if (TofuBotFrame.ShowedBags[i]:GetName() == bagsFrame:GetName()) then
			table.remove(TofuBotFrame.ShowedBags,i);
			return;
		end
	end
end

function TofuBotEnableAllFrameFlushButton()
	for i=1, #(TofuBotFrame.ShowedBags) do
		local flushButton = _G["BagsFrameFlush"..(TofuBotFrame.ShowedBags[i]:GetName())]
		if (flushButton ~= nil) then
			flushButton:Enable();
		end
	end
end
function TofuBotDisableAllFrameFlushButton()
	for i=1, #(TofuBotFrame.ShowedBags) do
		local flushButton = _G["BagsFrameFlush"..(TofuBotFrame.ShowedBags[i]:GetName())]
		if (flushButton ~= nil) then
			flushButton:Disable();
		end
	end
end

function CaseNormalWhisperMsg(name, info)
	local i1, i2 = string.find(info, "Select Reward");
	if (i1 ~= nil and i2 ~= nil) then
		RecvQuestReward(name, info);
	end
end

function TofuBotFrameUpdate(ubFrame, tick)
	if (ubFrame.DelayInitTime > 0 and tick > ubFrame.DelayInitTime) then
		ubFrame.DelayInitTime = 0;
		TofuBotInitInspectFrame();
	end
end

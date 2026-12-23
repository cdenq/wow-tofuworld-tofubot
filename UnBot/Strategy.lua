
local function GetClassFlag(className)
	if (className == "Warrior") then
		return 1;
	elseif (className == "Paladin") then
		return 2;
	elseif (className == "Rogue") then
		return 3;
	elseif (className == "Druid") then
		return 4;
	elseif (className == "Hunter") then
		return 5;
	elseif (className == "Shaman") then
		return 6;
	elseif (className == "Mage") then
		return 7;
	elseif (className == "Warlock") then
		return 8;
	elseif (className == "Priest") then
		return 9;
	else
		return nil;
	end
end

local function CreateStrategyFrame(name)
	local strategyFrame = CreateFrame("Frame","StrategyFrame"..name,UIParent,"StrategyFrameTemplate");
	strategyFrame.targetName = name;
	strategyFrame.recvType = 0;
	if (AddToUnBotStrategyFrame(strategyFrame, "StrategyFrame"..name) == false) then
		strategyFrame:Hide();
		strategyFrame:SetParent(nil);
		return nil;
	end

	strategyFrame.title = strategyFrame:CreateFontString(strategyFrame:GetName().."Title","ARTWORK");
	strategyFrame.title:SetFont("Fonts\\FRIZQT__.TTF",15);
	strategyFrame.title:SetTextColor(1,0.82,0,1);
	strategyFrame.title:SetText("|cff00ffff"..name.."|r".." Strategy Editor");
	strategyFrame.title:SetPoint("TOP",strategyFrame,"TOP",0,-1);
	strategyFrame.title:SetWidth(360);
	strategyFrame.title:SetShadowColor(0,0,0);
	strategyFrame.title:SetShadowOffset(1,-1);

	strategyFrame.leftText = strategyFrame:CreateFontString(strategyFrame:GetName().."LeftText","ARTWORK");
	strategyFrame.leftText:SetFont("Fonts\\FRIZQT__.TTF",14);
	strategyFrame.leftText:SetTextColor(1,0.3,0.3,1);
	strategyFrame.leftText:SetText("In Combat");
	strategyFrame.leftText:SetPoint("CENTER",strategyFrame,"TOPLEFT",150,-46);
	strategyFrame.leftText:SetShadowColor(0,0,0);
	strategyFrame.leftText:SetShadowOffset(1,-1);

	strategyFrame.rightText = strategyFrame:CreateFontString(strategyFrame:GetName().."RightText","ARTWORK");
	strategyFrame.rightText:SetFont("Fonts\\FRIZQT__.TTF",14);
	strategyFrame.rightText:SetTextColor(1,0.8,0,1);
	strategyFrame.rightText:SetText("Out of Combat");
	strategyFrame.rightText:SetPoint("CENTER",strategyFrame,"TOPRIGHT",-150,-46);

	strategyFrame.hint = strategyFrame:CreateFontString(strategyFrame:GetName().."Hint","ARTWORK","GameFontHighlightSmall");
	strategyFrame.hint:SetPoint("BOTTOM",strategyFrame,"BOTTOM",0,16);
	strategyFrame.hint:SetWidth(560);
	strategyFrame.hint:SetText("Click a strategy to turn it on (lit) or off for this bot. Grey rows are run by Dailies or Gathering while it is on. Hover a row for details.");
	strategyFrame.rightText:SetShadowColor(0,0,0);
	strategyFrame.rightText:SetShadowOffset(1,-1);

	strategyFrame.leftScrollFrame = CreateFrame("ScrollFrame", "StrategyListFrameLeft"..name, strategyFrame,"StrategyListFrameTemplate");
	strategyFrame.leftScrollFrame:SetPoint("TOPLEFT", strategyFrame, "TOPLEFT", 15, -58);
	strategyFrame.leftScrollFrame.strategyFrame = strategyFrame;
	strategyFrame.leftScrollFrame.slider = CreateFrame("Slider", "StrategyFrameChildLeftSlider"..name, strategyFrame.leftScrollFrame, "StrategyListFrameSlider");
	strategyFrame.leftScrollFrame.slider.scrollFrame = strategyFrame.leftScrollFrame;
	strategyFrame.leftScrollFrame.slider:SetPoint("TOPRIGHT", strategyFrame.leftScrollFrame, "TOPRIGHT", 0, 0);

	strategyFrame.rightScrollFrame = CreateFrame("ScrollFrame", "StrategyListFrameRight"..name, strategyFrame,"StrategyListFrameTemplate");
	strategyFrame.rightScrollFrame:SetPoint("TOPRIGHT", strategyFrame, "TOPRIGHT", -15, -58);
	strategyFrame.rightScrollFrame.strategyFrame = strategyFrame;
	strategyFrame.rightScrollFrame.slider = CreateFrame("Slider", "StrategyFrameChildLeftSlider"..name, strategyFrame.rightScrollFrame, "StrategyListFrameSlider");
	strategyFrame.rightScrollFrame.slider.scrollFrame = strategyFrame.rightScrollFrame;
	strategyFrame.rightScrollFrame.slider:SetPoint("TOPRIGHT", strategyFrame.rightScrollFrame, "TOPRIGHT", 0, 0);

	local childGap = 5;
	strategyFrame.leftScrollFrame.child = CreateFrame("Frame", "StrategyFrameChildLeft"..name, strategyFrame.leftScrollFrame);
	strategyFrame.leftScrollFrame.child.memberBars = {};
	strategyFrame.leftScrollFrame.child:SetPoint("TOPLEFT", strategyFrame.leftScrollFrame, "TOPLEFT", childGap, -childGap);
	strategyFrame.leftScrollFrame.child:SetWidth(strategyFrame.leftScrollFrame:GetWidth() - (childGap * 2));
	strategyFrame.leftScrollFrame.child:SetHeight(strategyFrame.leftScrollFrame:GetHeight() - (childGap * 2));
	strategyFrame.leftScrollFrame:SetScrollChild(strategyFrame.leftScrollFrame.child);

	strategyFrame.rightScrollFrame.child = CreateFrame("Frame", "StrategyFrameChildLeft"..name, strategyFrame.rightScrollFrame);
	strategyFrame.rightScrollFrame.child.memberBars = {};
	strategyFrame.rightScrollFrame.child:SetPoint("TOPLEFT", strategyFrame.rightScrollFrame, "TOPLEFT", childGap, -childGap);
	strategyFrame.rightScrollFrame.child:SetWidth(strategyFrame.rightScrollFrame:GetWidth() - (childGap * 2));
	strategyFrame.rightScrollFrame.child:SetHeight(strategyFrame.rightScrollFrame:GetHeight() - (childGap * 2));
	strategyFrame.rightScrollFrame:SetScrollChild(strategyFrame.rightScrollFrame.child);

	strategyFrame:Show();

	local closeFrame = CreateFrame("Button","StrategyFrameCloseBtn"..name,strategyFrame,"UIPanelCloseButton");
	closeFrame:SetWidth(32);
	closeFrame:SetHeight(32);
	closeFrame:Show();
	closeFrame:SetPoint("TOPRIGHT", strategyFrame, "TOPRIGHT", -4, -4);
	closeFrame:SetScript("OnClick", function()
		RemoveFromStrategyFrame(strategyFrame)
		strategyFrame:Hide()
		strategyFrame:SetParent(nil)
	end);

	return strategyFrame;
end

-- Rows for the bot's class: rows with no class list, or whose list has the class token.
local function FilterByClass(src, classToken)
	local out = {};
	for i=1, #src do
		local classes = src[i][4];
		if (classes == nil or classToken == nil or string.find(","..classes..",", ","..classToken..",", 1, true) ~= nil) then
			table.insert(out, src[i]);
		end
	end
	return out;
end

local CLASS_NAMES = {WARRIOR="Warrior", PALADIN="Paladin", HUNTER="Hunter", ROGUE="Rogue", PRIEST="Priest", DEATHKNIGHT="Death Knight", SHAMAN="Shaman", MAGE="Mage", WARLOCK="Warlock", DRUID="Druid"};

local function ClassListText(classes)
	if (classes == nil) then
		return "Every class";
	end
	local names = {};
	for token in string.gmatch(classes, "[^,]+") do
		table.insert(names, CLASS_NAMES[token] or token);
	end
	return table.concat(names, ", ");
end

local function CreateStrategyListItem(name, scrollFrame, src, strategyType)
	if (scrollFrame == nil or src == nil) then
		return;
	end
	local gap = 3;
	local onceHeight = 20 + gap;
	local srcHeight = scrollFrame.child:GetHeight();
	local newHeight = gap + (#src) * onceHeight;
	local useHeight = srcHeight;
	scrollFrame.slider:SetMinMaxValues(0, 0);
	scrollFrame.slider:SetValueStep(0);
	if (newHeight > srcHeight) then
		useHeight = newHeight;
		scrollFrame.slider:SetMinMaxValues(0, useHeight - srcHeight);
		scrollFrame.slider:SetValueStep((useHeight - srcHeight) / 10);
	end
	scrollFrame.child:SetHeight(useHeight);

	if (scrollFrame.strategies ~= nil) then
		for i=1, #(scrollFrame.strategies) do
			scrollFrame.strategies[i]:SetParent(nil);
			scrollFrame.strategies[i]:Hide();
			_G[scrollFrame.strategies[i]:GetName()] = nil;
		end
	end
	scrollFrame.strategies = {};

	for i=1, #src do
		local strategyOptionBtn = CreateFrame("Button","StrategyOption"..scrollFrame:GetName()..tostring(i),scrollFrame.child,"StrategyOptionTemplate");
		strategyOptionBtn:SetPoint("TOPLEFT", scrollFrame.child, "TOPLEFT", 8, (gap + onceHeight * (i - 1)) * (-1));
		strategyOptionBtn:Show();
		strategyOptionBtn.strategyFrame = scrollFrame.strategyFrame;
		strategyOptionBtn.targetName = name;
		strategyOptionBtn.use = false;
		strategyOptionBtn.data = src[i];
		strategyOptionBtn.strategyType = strategyType;
		strategyOptionBtn.managed = false;
		strategyOptionBtn.managedBy = nil;
		if (src[i][2] ~= nil) then
			strategyOptionBtn:SetText("|cff00ffff"..src[i][2].."|r");
		end
		-- One line, left aligned, cut with "..." when too long (the tooltip has the full text).
		local fontString = strategyOptionBtn:GetFontString();
		if (fontString ~= nil) then
			fontString:ClearAllPoints();
			fontString:SetPoint("LEFT", strategyOptionBtn, "LEFT", 8, 0);
			fontString:SetWidth(strategyOptionBtn:GetWidth() - 16);
			fontString:SetHeight(14);
			fontString:SetJustifyH("LEFT");
		end
		table.insert(scrollFrame.strategies, strategyOptionBtn);
	end
end

function UnBotShowStrategyFrame(name, classToken)
	local strategyFrame = CreateStrategyFrame(name);
	if (strategyFrame == nil) then
		return;
	end
	strategyFrame.classToken = classToken;
	CreateStrategyListItem(name, strategyFrame.leftScrollFrame, FilterByClass(ClassStrategyCO, classToken), 1);
	CreateStrategyListItem(name, strategyFrame.rightScrollFrame, FilterByClass(ClassStrategyNC, classToken), 2);

	UnBotFlushStrategyData(strategyFrame, name);
end

function UnBotFlushStrategyData(strategyFrame, name)
	if (name == nil) then
		return;
	end

	strategyFrame.recvType = 1;
	SendChatMessage("co ?", "WHISPER", nil, name);
end

function UnBotRecvStrategyCOInfo(strategyFrame, info)
	local textList = UnBotSplit(info, ",");
	local strategies = {};
	for i=1, #textList do
		local proText = strtrim(textList[i]);
		table.insert(strategies, proText);
	end
	
	-- Dailies is on when any listed strategy starts with "dailies "; while it is on, the strategies its current mode manages are greyed out.
	local dailiesOn = false;
	local managed = {};
	for i=1, #strategies do
		if (string.sub(strategies[i], 1, string.len(UnBotDailiesPrefix)) == UnBotDailiesPrefix) then
			dailiesOn = true;
			local list = UnBotDailiesManaged[strategies[i]];
			if (list ~= nil) then
				for j=1, #list do
					table.insert(managed, list[j]);
				end
			end
		end
	end
	strategyFrame.dailiesOn = dailiesOn;

	-- Gathering is on when "gathering defensive" or "gathering aggressive" is listed; while it is on, its managed rows are greyed out.
	local gatheringOn = false;
	for i=1, #strategies do
		if (string.sub(strategies[i], 1, string.len(UnBotGatheringPrefix)) == UnBotGatheringPrefix) then
			gatheringOn = true;
		end
	end
	strategyFrame.gatheringOn = gatheringOn;

	for i=1, #(strategyFrame.leftScrollFrame.strategies) do
		local strategy = strategyFrame.leftScrollFrame.strategies[i];
		local active = ExistByTable(strategy.data[1], strategies);
		if (strategy.data[5] == "dailies") then
			active = dailiesOn;
		end
		UnBotUpdateStrategyOptionBtnState(strategy, active);
		if (dailiesOn and ExistByTable(strategy.data[1], managed)) then
			UnBotSetStrategyManaged(strategy, "Dailies");
		elseif (gatheringOn and ExistByTable(strategy.data[1], UnBotGatheringManaged)) then
			UnBotSetStrategyManaged(strategy, "Gathering");
		else
			UnBotSetStrategyManaged(strategy, nil);
		end
	end
end

-- Greys out a row that Dailies or Gathering runs (managedBy names which), or restores it (managedBy nil).
function UnBotSetStrategyManaged(btn, managedBy)
	btn.managed = (managedBy ~= nil);
	btn.managedBy = managedBy;
	if (btn.managed) then
		btn:SetText("|cff808080"..btn.data[2].."|r");
	else
		btn:SetText("|cff00ffff"..btn.data[2].."|r");
	end
end

function UnBotRecvStrategyNCInfo(strategyFrame, info)
	local textList = UnBotSplit(info, ",");
	local strategies = {};
	for i=1, #textList do
		table.insert(strategies, strtrim(textList[i]));
	end
	
	for i=1, #(strategyFrame.rightScrollFrame.strategies) do
		local strategy = strategyFrame.rightScrollFrame.strategies[i];
		if (ExistByTable(strategy.data[1], strategies) == true) then
			UnBotUpdateStrategyOptionBtnState(strategy, true);
		else
			UnBotUpdateStrategyOptionBtnState(strategy, false);
		end
	end
end

function UnBotUpdateStrategyOptionBtnState(btn, state)
	if (state) then
		btn.use = true;
		btn:SetNormalTexture(btn.enableIcon);
	else
		btn.use = false;
		btn:SetNormalTexture(btn.disableIcon);
	end
end

function ExistByTable(target, tableData)
	for i=1, #tableData do
		if (tableData[i] == target) then
			return true;
		end
	end
	return false;
end

function StrategyOption_OnEnter(btn, name, use, strategyType, data)
	GameTooltip:SetOwner(btn, "ANCHOR_TOPRIGHT");
	GameTooltip:AddLine(data[2],1,1,1,1);
	if (use) then
		GameTooltip:AddLine("On",0.2,1,0.2,1);
	else
		GameTooltip:AddLine("Off",1,0.3,0.3,1);
	end
	GameTooltip:AddLine(data[3],1,0.8,0,1);
	GameTooltip:AddDoubleLine("Classes:",ClassListText(data[4]),0.6,0.6,0.6,1,1,1);
	GameTooltip:AddLine(" ",1,1,1,1);
	if (data[5] == "dailies") then
		GameTooltip:AddLine("Frost or Unholy death knight: replaces Blood, Frost, Frost AoE, Unholy, Unholy AoE, and Tank, and sets DPS Assist (or Tank and Tank Assist while it tanks for you); those rows are grey while Dailies is on. Everyone else: adds to the bot's normal strategies and replaces nothing.",1,0.5,0,1);
		GameTooltip:AddLine("Needs the server's dailies feature on. A Blood death knight plays its normal spec: there is no Blood variant.",1,0.5,0,1);
		GameTooltip:AddDoubleLine("Sends (whisper):","dailies",0,0.85,0.85,0,0.85,0.85);
		GameTooltip:AddLine("Click: turn Dailies on or off",0.65,0.55,0,1);
	elseif (data[5] == "gathering") then
		local mode = string.sub(data[1], string.len(UnBotGatheringPrefix) + 1);
		GameTooltip:AddLine("Paladins only. One Gathering mode at a time: turning one on turns the other off, and turns Dailies off (turning Dailies on turns Gathering off). While on, the paladin aura rows and Looting are grey: Gathering picks the aura itself and never loots.",1,0.5,0,1);
		GameTooltip:AddLine("Needs the server's gathering feature on. The bot replies in a whisper.",1,0.5,0,1);
		if (use) then
			GameTooltip:AddDoubleLine("Sends (whisper):","gathering off",0,0.85,0.85,0,0.85,0.85);
			GameTooltip:AddLine("Click: turn Gathering off",0.65,0.55,0,1);
		else
			GameTooltip:AddDoubleLine("Sends (whisper):","gathering "..mode,0,0.85,0.85,0,0.85,0.85);
			GameTooltip:AddLine("Click: switch to Gathering ("..mode..")",0.65,0.55,0,1);
		end
	elseif (btn.managed and btn.managedBy == "Gathering") then
		GameTooltip:AddLine("Overridden by Gathering right now: Gathering picks the aura itself and never loots, so this row does nothing while it is on. Turn Gathering off to use it.",1,0.5,0,1);
	elseif (btn.managed) then
		GameTooltip:AddLine("Run by Dailies right now: Dailies sets this itself and undoes manual changes within 2 seconds. Turn Dailies off to change it.",1,0.5,0,1);
	else
		GameTooltip:AddLine("Some strategies replace each other when you turn one on: Follow and Stay; DPS Assist, DPS AoE, and Tank Assist; and most class rotations. All others run at the same time.",1,0.5,0,1);
		if (strategyType == 1) then
			GameTooltip:AddDoubleLine("Sends (whisper):","co "..(use and "-" or "+")..data[1],0,0.85,0.85,0,0.85,0.85);
		else
			GameTooltip:AddDoubleLine("Sends (whisper):","nc "..(use and "-" or "+")..data[1],0,0.85,0.85,0,0.85,0.85);
		end
		if (use) then
			GameTooltip:AddLine("Click: turn off",0.65,0.55,0,1);
		else
			GameTooltip:AddLine("Click: turn on",0.65,0.55,0,1);
		end
	end
	GameTooltip:Show();
end

function StrategyOption_OnClick(btn, strategyFrame, use, name, strategyType, command)
	if (strategyFrame == nil or name == nil or command == nil) then
		return;
	end
	if (btn.managed) then
		DisplayInfomation(btn.data[2].." is run by "..(btn.managedBy or "Dailies").." right now. Turn "..(btn.managedBy or "Dailies").." off first.");
		return;
	end
	if (btn.data ~= nil and btn.data[5] == "dailies") then
		SendChatMessage("dailies", "WHISPER", nil, name);
		strategyFrame.tickTime = GetTime();
		return;
	end
	if (btn.data ~= nil and btn.data[5] == "gathering") then
		if (use == true) then
			SendChatMessage("gathering off", "WHISPER", nil, name);
		else
			SendChatMessage(tostring(command), "WHISPER", nil, name);
		end
		strategyFrame.tickTime = GetTime();
		return;
	end

	if (strategyType == 1) then
		if (use == true) then
			SendChatMessage("co -"..tostring(command), "WHISPER", nil, name);
			UnBotUpdateStrategyOptionBtnState(btn, false);
			strategyFrame.tickTime = GetTime();
		elseif (use == false) then
			SendChatMessage("co +"..tostring(command), "WHISPER", nil, name);
			UnBotUpdateStrategyOptionBtnState(btn, true);
			strategyFrame.tickTime = GetTime();
		end
	elseif (strategyType == 2) then
		if (use == true) then
			SendChatMessage("nc -"..tostring(command), "WHISPER", nil, name);
			UnBotUpdateStrategyOptionBtnState(btn, false);
			strategyFrame.tickTime = GetTime();
		elseif (use == false) then
			SendChatMessage("nc +"..tostring(command), "WHISPER", nil, name);
			UnBotUpdateStrategyOptionBtnState(btn, true);
			strategyFrame.tickTime = GetTime();
		end
	end
end

function UnBotStrategyFrameTick(strategyFrame, tick)
	if (strategyFrame.tickTime > 0) then
		if  ((tick - strategyFrame.tickTime) > strategyFrame.delayTime) then
			strategyFrame.tickTime = 0;
			UnBotFlushStrategyData(strategyFrame, strategyFrame.targetName);
		end
	end
end

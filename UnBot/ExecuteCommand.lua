
function CommandUnBotSetting(index)
	UnBotHideAllSubFrame();
	UnBotCloseAllBagsFrame();
	UnBotHideInviteWindows();
	UnBotHideAutoBehaviors();
	UnBotHideProfession();
	UnBotHideInventory();
	UnBotHideStrategyEditor();
	UnBotHideSpellbook();
	
	if (InspectFrame and InspectFrame:IsShown()) then
		DisplayInfomation("InspectFrame_Show "..UnitName(InspectFrame.unit)..", Name "..InspectFrame:GetName());
	end
end

function CommandListIcons(index)
	local iconsList = {};
	for i=1, #UnBotCommandIconsPath do iconsList[i] = {[1]=i} end
	CreateIconsByUnBotBagsFrame(0, "UnBotBagsFrameIcon",0,false,iconsList,UnitName("player"),UnitClass("player"),"All Icons Display",nil,nil,GetIconFunc);
end

-- ---------------- Tofu Worldview windows (mod-tofubots-adjustments)

local function NeedGroupBotTarget()
	if (not UnBotTargetIsGroupBot()) then
		DisplayInfomation("Target one of your group's bots first.");
		return nil;
	end
	return UnitName("target");
end

-- Window of the targeted bot's vehicle spells (from "vcast ?"); a click sends "vcast <spell ID>", cast on your target at that moment.
function CommandTofuVehicleSpells(index)
	local targetName = NeedGroupBotTarget();
	if (targetName == nil) then
		return;
	end
	local targetClass = UnitClass("target");
	CreateIconsByUnBotBagsFrame(0, "UnBotVehicleSpells"..targetName, 3, false, {}, targetName, targetClass, "Vehicle Spells", FlushItemsToBags, UnBotExecuteCommand[index], GetItemFunc);
end

-- Window of the targeted bot's usable quest items (from "qitem ?"); a click sends "qitem <link>", used on your target at that moment.
function CommandTofuQuestItems(index)
	local targetName = NeedGroupBotTarget();
	if (targetName == nil) then
		return;
	end
	local targetClass = UnitClass("target");
	CreateIconsByUnBotBagsFrame(0, "UnBotQuestItems"..targetName, 4, false, {}, targetName, targetClass, "Quest Items", FlushItemsToBags, UnBotExecuteCommand[index], GetItemFunc);
end

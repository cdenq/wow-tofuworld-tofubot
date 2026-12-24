
function CommandTofuBotSetting(index)
	TofuBotHideAllSubFrame();
	TofuBotCloseAllBagsFrame();
	TofuBotHideInviteWindows();
	TofuBotHideAutoBehaviors();
	TofuBotHideProfession();
	TofuBotHideInventory();
	TofuBotHideStrategyEditor();
	TofuBotHideSpellbook();
	
	if (InspectFrame and InspectFrame:IsShown()) then
		DisplayInfomation("InspectFrame_Show "..UnitName(InspectFrame.unit)..", Name "..InspectFrame:GetName());
	end
end

function CommandListIcons(index)
	local iconsList = {};
	for i=1, #TofuBotCommandIconsPath do iconsList[i] = {[1]=i} end
	CreateIconsByTofuBotBagsFrame(0, "TofuBotBagsFrameIcon",0,false,iconsList,UnitName("player"),UnitClass("player"),"All Icons Display",nil,nil,GetIconFunc);
end

-- ---------------- Tofu Worldview windows (mod-tofubots-adjustments)

local function NeedGroupBotTarget()
	if (not TofuBotTargetIsGroupBot()) then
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
	CreateIconsByTofuBotBagsFrame(0, "TofuBotVehicleSpells"..targetName, 3, false, {}, targetName, targetClass, "Vehicle Spells", FlushItemsToBags, TofuBotExecuteCommand[index], GetItemFunc);
end

-- Window of the targeted bot's usable quest items (from "qitem ?"); a click sends "qitem <link>", used on your target at that moment.
function CommandTofuQuestItems(index)
	local targetName = NeedGroupBotTarget();
	if (targetName == nil) then
		return;
	end
	local targetClass = UnitClass("target");
	CreateIconsByTofuBotBagsFrame(0, "TofuBotQuestItems"..targetName, 4, false, {}, targetName, targetClass, "Quest Items", FlushItemsToBags, TofuBotExecuteCommand[index], GetItemFunc);
end

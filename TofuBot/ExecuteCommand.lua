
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

-- ---------------- Tofu Worldview windows (mod-tofubots-adjustments)

local function NeedGroupBotTarget()
	if (not TofuBotTargetIsGroupBot()) then
		DisplayInfomation("Target one of your group's bots first.");
		return nil;
	end
	return UnitName("target");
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

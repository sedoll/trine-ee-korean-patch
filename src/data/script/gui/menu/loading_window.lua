module(..., package.seeall)
debug.ReloadScripts.allowReload(...)

require "gui.WindowUtils"
require "gui.TextLabelUtils"
require "gui.ButtonUtils"
require "gui.AlignmentUtils"
require "gui.cinematic.MissionLoadingCinematic"
require "gui.menu.MenuMusicUtil"
require "gui.hud.SubtitleText"
require "gui.WrappedWidgetUtils"
require "gui.hud.TouchscreenUse"

------------------------------------------------
-- Globals
------------------------------------------------
buttonArray = {}
buttonArrayIndex = 0

local thisModule = _M
local tm = thisModule

declareReload(thisModule, [[buttonArray]])
declareReload(thisModule, [[buttonArrayIndex]])
declareReload(thisModule, [[loadingWindow]])
declareReload(thisModule, [[windowDescriptor]])
declareReload(thisModule, [[startButton]])
declareReload(thisModule, [[progressBar]])
declareReload(thisModule, [[startButtonEnabled]])

-- these values should be set before switching to loadingWindow (using the appropriate setter function)
declareReload(thisModule, [[windowStateToSwitchTo]])
declareReload(thisModule, [[customMenuOpenParams]])
declareReload(thisModule, [[autoStartWhenReady]])
declareReload(thisModule, [[nextMissionLoadingWindowSecondary]])
declareReload(thisModule, [[missionId]])
declareReload(thisModule, [[loadReadyState]])
declareReload(thisModule, [[readyState]])
declareReload(thisModule, [[cinematicReadyState]])
declareReload(thisModule, [[lastNextMissionAutoStartWhenReady]])
declareReload(thisModule, [[lastNextMissionLoadingWindowSecondary]])
declareReload(thisModule, [[waitingForUnpause]])
declareReload(thisModule, [[currentlyOpenLoadingWindowKey]])
declareReload(thisModule, [[loadingWindowUpdate]])

startButtonEnabled = false
waitingForUnpause = false
currentlyOpenLoadingWindowKey = 0
loadingWindowUpdate = {isUpdating = false, updateDelay = 80 };
local startButtonPadding = nil

local pip = gui.menu.ProgressInfoPopup;

-------------------------------------------------
-- Loading window update system
-------------------------------------------------

-- Add item to the queue
function loadingWindowUpdate.add(missionId, nextMissionAutoStartWhenReady, nextMissionLoadingWindowSecondary, customMenuOpenParams)
	loadingWindowUpdate.item = {}
	loadingWindowUpdate.item.missionId                         = missionId;
	loadingWindowUpdate.item.nextMissionAutoStartWhenReady     = nextMissionAutoStartWhenReady;
	loadingWindowUpdate.item.nextMissionLoadingWindowSecondary = nextMissionLoadingWindowSecondary;
	loadingWindowUpdate.item.customMenuOpenParams              = customMenuOpenParams;
	loadingWindowUpdate.scheduleUpdate();
end


-- Schedule new update
function loadingWindowUpdate.scheduleUpdate()
	if loadingWindowUpdate.isUpdating then
		state:runLuaStringWithDelay("gui.menu.LoadingWindow.loadingWindowUpdate.update()", loadingWindowUpdate.updateDelay)
		loadingWindowUpdate.isUpdating = true;
	end
end


-- Update the loading window
function loadingWindowUpdate.update()
	if loadingWindowUpdate.isUpdating == false or loadingWindowUpdate.item == nil then
		return
	end
	loadingWindowUpdate.isUpdating = false;
	local item = loadingWindowUpdate.item;
	loadingWindowUpdate.item = nil;
	
	changeToLoadingWindow(item.missionId, item.nextMissionAutoStartWhenReady, item.nextMissionLoadingWindowSecondary, item.customMenuOpenParams);
end

-------------------------------------------------
-- The easy way to properly change to any mission
-------------------------------------------------

function incompatibleTypesError()
	gui.menu.mainmenu.multiplayermenu.JoinOnlineGameMenu.incompatibleTypesError();
end

function changeToLoadingWindow(missionId, nextMissionAutoStartWhenReady, nextMissionLoadingWindowSecondary, customMenuOpenParams)
	assert_string(missionId);
	assert_boolean_or_nil(nextMissionAutoStartWhenReady);
	assert_boolean_or_nil(nextMissionLoadingWindowSecondary);
	assert_table_or_nil(customMenuOpenParams);
	
	local localmissionId = missionId;
	if localmissionId == "castle1_pc_demo" then
		localmissionId = "castle1";
	end
	
	-- Cannot change the window, so change it later when we can.
	if gui.menu.Menus.isWindowStateInTransition([[subMenu1Level]]) or gui.menu.Menus.isWindowStateInTransition([[subMenu2Level]]) then
		loadingWindowUpdate.add(localmissionId, nextMissionAutoStartWhenReady, nextMissionLoadingWindowSecondary, customMenuOpenParams);
		return;
	end
	
	lastNextMissionAutoStartWhenReady = nextMissionAutoStartWhenReady
	lastNextMissionLoadingWindowSecondary = nextMissionLoadingWindowSecondary
	
	-- HACK: When change to mission is called, disable logos on start (we only wan't to see them once, when application is loaded)
	common.CommonUtils.setAllowLogosOnStart(false);
	
	if not state:isOffline() then
		if not state:isServer() then
			-- Client may have some pop up open and host decided to change the level, close the pop up
			if gui.menu.MessageBoxPopup.doesExist() then
				gui.menu.MessageBoxPopup.closeMessageBox();
			end
		end
	end
	
	if missionManager then
		--if(localmissionId ~= "dlc_level7_dwarven_caverns") then -- dlc_level7_dwarven_caverns is really Trine 2 specific level
			missionManager:setMissionUnlocked(localmissionId, true)
		--end
	end

	common.CommonUtils.resetGlobalSpawnerSpawnIgnoreTime()
	
	gui.menu.MenuMusicUtil.startMusic("menu")

	gui.hud.SubtitleText.setText("")
	gui.hud.TouchscreenUse.setAction(nil);

	-- TODO: Trine 2 specific level names here, replace with Trine 1 ones if needed!
	--gui.cinematic.BossFightEndCinematic.forceStop()
	--gui.cinematic.WitchCastle2EndCinematic.forceStop()
	
	--[[
	if(common.CommonUtils.getCurrentMissionID() == "dlc_level7_dwarven_caverns") then
		-- SVN log tells: Updated credits to open in multiplayer after game complete (that's why this is disabled apparently)
		-- NOTE: Enabling this for the dlc extra level (since after that credits shouldn't be played?)
		gui.cinematic.DlcLevel6BossEndCinematic.forceStop();
	end
	--]]
	
	-- HACK: ensuring that the GUI cinematic skipping flag gets cleared. 
	gui.cinematic.CinematicUtil.skippingGUICinematic = false

	--[[
	-- no point in this warning anymore, as these situatios are common due to restart level and net game, etc.
	if missionManager and missionManager:getCurrentMissionID() == localmissionId then
		if not common.CommonUtils.isMainMenuMission(localmissionId) then
			logger:warning("Notice, redundant change from mission id \"".. localmissionId .."\" to itself.")
		end
	end
	]]

	-- hack, should the loading window be already open, first close it, then re-open (to apply the new values)
	if (gui.menu.Menus.getWindowState([[bottomLevel]]) == [[loadingWindow]]) then
		logger:warning("The loading window was already open when changing a mission using the loading window.")
		gui.menu.Menus.switchToWindowStateImmediately([[bottomLevel]], [[game]])
	end	
	
	local pNextMissionAutoStartWhenReady = false;
	local pNextMissionLoadingWindowSecondary = false;
	if nextMissionAutoStartWhenReady ~= nil then pNextMissionAutoStartWhenReady = nextMissionAutoStartWhenReady; end	
	if nextMissionLoadingWindowSecondary ~= nil then pNextMissionLoadingWindowSecondary = nextMissionLoadingWindowSecondary; end
	
	-- select game or main menu window state based on mission id and automatically start in case of main menu
	if common.CommonUtils.isMainMenuMission(localmissionId) then
		pNextMissionAutoStartWhenReady = true;
		if common.CommonUtils.getMainMenuPlayable() then
			gui.menu.LoadingWindow.setValues(common.CommonUtils.getMainMenuPreWindowStateName(), customMenuOpenParams, pNextMissionAutoStartWhenReady, pNextMissionLoadingWindowSecondary, localmissionId)
		else
			gui.menu.LoadingWindow.setValues(common.CommonUtils.getMainMenuWindowStateName(), customMenuOpenParams, pNextMissionAutoStartWhenReady, pNextMissionLoadingWindowSecondary, localmissionId)
		end
	else
		gui.menu.LoadingWindow.setValues([[game]], customMenuOpenParams, pNextMissionAutoStartWhenReady, pNextMissionLoadingWindowSecondary, localmissionId)
	end

	-- close any main menu/pause menu sub-menus...
	if (gui.menu.Menus.getWindowState([[subMenu2Level]]) ~= [[emptySubMenu2]]) then
		gui.menu.Menus.switchToWindowStateImmediately(nil, [[emptySubMenu2]])
	end
	if (gui.menu.Menus.getWindowState([[subMenu1Level]]) ~= [[emptySubMenu1]]) then
		gui.menu.Menus.switchToWindowStateImmediately(nil, [[emptySubMenu1]])
	end

	-- if the pause menu happens to be open, forcibly close it
	if (gui.menu.Menus.getWindowState([[pauseMenuLevel]]) ~= [[emptyPauseMenu]]) then
		gui.menu.Menus.switchToWindowStateImmediately([[pauseMenuLevel]], [[emptyPauseMenu]])
	end

	-- close a possible controller selection dropdown popup
	if (gui.menu.Menus.getWindowState([[menuPopupLevel]]) == [[dropdownPopup]]) then
		gui.menu.Menus.switchToWindowStateImmediately([[menuPopupLevel]], [[emptyMenuPopup]])
	end

	-- ensuring no secret pick-up popups or such
	if (gui.menu.Menus.getWindowState([[pickupMessageLevel]]) ~= [[emptyPickupMessage]])
	then			
		gui.menu.Menus.switchToWindowStateImmediately(nil, [[emptyPickupMessage]])
	end
	
	-- Close save loading popup
	if pip.doesExist() then
		pip.closeWindow();
	end
	
	gui.menu.Menus.switchToWindowState([[bottomLevel]], [[loadingWindow]])
	
	local useDemoLoadingWindow = false;
	if gameBaseApplicationModule:getDemo() then
		if platformModule:isPlatformWiiU() then
			useDemoLoadingWindow = false;
		else
			useDemoLoadingWindow = true;
		end
	end
	
	if useDemoLoadingWindow then	
		local demoMissionId = localmissionId;
		if not common.CommonUtils.isMainMenuMission(demoMissionId) then
			demoMissionId = demoMissionId .. "_demo";
		end
		gui.cinematic.MissionLoadingCinematic.startLoadingCinematic(demoMissionId);
	else
		if pNextMissionLoadingWindowSecondary then
			local secondaryMissionId = localmissionId .. "_secondary";
			gui.cinematic.MissionLoadingCinematic.startLoadingCinematic(secondaryMissionId);
		else
			gui.cinematic.MissionLoadingCinematic.startLoadingCinematic(localmissionId);
		end
	end
	
	-- HACK: get past the audio manager getting stopped/started issue...
	local audioMan = common.CommonUtils.getAudioManager()
	if(audioMan) then
		audioMan:imGonnaRestartSoon()
	end
	
	availableControllersWhenReenumerationStarted = { }
	beginReenumerateBind = inputModule:connectBeginReenumerateSignal(saveControllerConf)
	doneReenumerateBind = inputModule:connectDoneReenumerateSignal(checkControllers)
	
	-- host will now consider all players unready
	if (state:isServer()) then
		local playerMan = common.CommonUtils.getPlayerManager()
		if playerMan ~= nil then 
			if playerMan.makeAllPlayersUnready ~= nil then
				playerMan:makeAllPlayersUnready()
			else
				logger:error("No such function: playerManager:makeAllPlayersUnready()")
			end
		else
			logger:error("No player manager available, cannot make the players unready.")
		end	
	end
	
	-- Display controller disconnection popup if necessary
	checkControllers()
end


function saveControllerConf()
	availableControllersWhenReenumerationStarted = { }
	for i = 0, guiRoot.getMaxCursorIndex() do
		if state:hasController(i) then
			availableControllersWhenReenumerationStarted[i] = i
		end
	end
end


function checkControllers()
	local missingController = nil
	if availableControllersWhenReenumerationStarted then
		for i, c in pairs(availableControllersWhenReenumerationStarted) do
			if not state:hasController(i) then
				missingController = i
				break
			end
		end
	end

	availableControllersWhenReenumerationStarted = nil	
	if not inputModule:hasControllers() then
		missingController = 0
	end

	if missingController then
		if (gui.menu.Menus.getWindowState([[controllerDisconnectedLevel]]) ~= [[controllerDisconnectedPopup]]) then
			gui.menu.ControllerDisconnectedPopup.openWindow("loadingWindow", -1, missingController)
		end
	end
end


function changeToMissionUsingLoadingWindow(missionId, missionFile, nextMissionAutoStartWhenReady, nextMissionLoadingWindowSecondary, customMenuOpenParams)
	assert_string(missionId);
	assert_string_or_nil(missionFile);
	assert_boolean_or_nil(nextMissionAutoStartWhenReady);
	assert_boolean_or_nil(nextMissionLoadingWindowSecondary);
	assert_table_or_nil(customMenuOpenParams);
	
	-- HACK: fail-safe to ensure none of these specific final version maps are allowed in the demo
	-- (this should never happen, but just in case someone manages to hack past some demo trigger or something)
	missionId = common.CommonUtils.changeMissionIDToDemoMissionID(missionId);
	assert_string(missionId);

	if not common.CommonUtils.doesMissionExistWithMissionID(missionId) then		
		logger:error("LoadingWindow:changeToMissionUsingLoadingWindow - No such mission exist with mission ID: \""..missionId.."\"");
		-- NOTE: Mission file could still exist but the mission isn't just enabled by the game
		-- TODO: Allow to continue still? Probably jams if allowed... Or just load some default mission?
		-- Fails on state:loadMission if file doesn't exist...
	end

	changeToLoadingWindow(missionId, nextMissionAutoStartWhenReady, nextMissionLoadingWindowSecondary, customMenuOpenParams)
	
	-- HACK: assuming that missionId == directory name and .fbe name!
	-- FIXME: should query the correct file from mission manager!	
	if(not missionFile)
	then
		missionFile = "data/mission/"..missionId.."/"..missionId..".fbe"
	end
	
	local success = state:loadMission(missionFile)
	
	if not(success) then
		-- oh boy, we're screwed now.
		logger:error("LoadingWindow:changeToMissionUsingLoadingWindow - Mission \""..missionId.."\" load failed. Mission file probably doesn't exist.")
		
		-- What to do? could perhaps try to fall back to main menu or something (assuming that this was not the main menu to begin with)
		-- TODO: we're screwed! do something!
		
		-- Okay, let's do something! Load the main menu... (if not trying to already load the main menu)
		if missionId ~= common.CommonUtils.getMainMenuMissionID() then
			-- Switch to game window state (close the loading screen)
			gui.menu.Menus.switchToWindowState(nil, [[game]]);
			
			-- Try to load again
			changeToMainMenuUsingLoadingWindowWithParams(true, nil, nil);
			
			-- TODO: Should present some error pop up for the player that level loading failed: "Please reinstall the game" or something...
			logger:info("LoadingWindow:changeToMissionUsingLoadingWindow - Mission loading failed, loading main menu mission.")
		end
	end	

	-- NOTE: don't do much stuff here, as the scenes are really loaded with a delay.
	-- so they don't really exist here (yet)
end

function changeToMainMenuUsingLoadingWindow()
	changeToMissionUsingLoadingWindow(common.CommonUtils.getMainMenuMissionID(), common.CommonUtils.getCurrentMainMenuMissionFilename(), nil, nil, nil);
end

function changeToMainMenuUsingLoadingWindowWithParams(nextMissionAutoStartWhenReady, nextMissionLoadingWindowSecondary, customMenuOpenParams)
	changeToMissionUsingLoadingWindow(common.CommonUtils.getMainMenuMissionID(), common.CommonUtils.getCurrentMainMenuMissionFilename(), nextMissionAutoStartWhenReady, nextMissionLoadingWindowSecondary, customMenuOpenParams);
end

------------------------------------------------
-- Set values for displaying the window (set these before switching to loading window)
------------------------------------------------

function setValues(windowStateToSwitchTo, customMenuOpenParams, autoStartWhenReady, nextMissionLoadingWindowSecondary, missionId)
	assert_string(windowStateToSwitchTo)
	assert_table_or_nil(customMenuOpenParams);
	assert_boolean(autoStartWhenReady)
	assert_boolean(nextMissionLoadingWindowSecondary)
	assert_string(missionId)
	
	local thisModule = _M
	thisModule.windowStateToSwitchTo = windowStateToSwitchTo
	thisModule.customMenuOpenParams = customMenuOpenParams
	thisModule.autoStartWhenReady = autoStartWhenReady
	thisModule.nextMissionLoadingWindowSecondary = nextMissionLoadingWindowSecondary
	thisModule.missionId = missionId
	readyState = false
	loadReadyState = false
	cinematicReadyState = false
end

function setProgress(progressPercentage)
	-- TODO: set the progress bar image stuff
end

function startButtonNoLongerSkips()
	-- called after the loading cinematic is done. (note, this occurs only if the loading is done as well)
	-- change the start button from "Press ? to skip" -> "Press ? to start" or something like that.	
	-- ...marvelously easy this is...
	if (startButton) then
		if (platformModule:isPlatformWiiU()) then
			startButton.widgetForButton:setFocusedFont("MenuActualButtonHoveredFontLarge");
		else
			startButton.widgetForButton:setFocusedFont("MenuActualButtonHoveredFont");
		end
		startButton.widgetForButton:setLocaleKey("menu.loadingwindow.startButtonNoSkip")
		startButton.widgetForButton:setHideForegroundImage(false)
		startButton.widgetForButton:setCollapseForegroundImage(false)
	end
end

function setSavingInProgress(val)
	if(loadReadyState and (not val)) then
		if (cinematicReadyState) then
			startButtonNoLongerSkips()
		else
			if (startButton) then
				if (platformModule:isPlatformWiiU()) then
					startButton.widgetForButton:setFocusedFont("MenuActualButtonHoveredFontLarge");
				else
					startButton.widgetForButton:setFocusedFont("MenuActualButtonHoveredFont");
				end
				startButton.widgetForButton:setLocaleKey("menu.loadingwindow.startButtonSkip")
				startButton.widgetForButton:setHideForegroundImage(false)
				startButton.widgetForButton:setCollapseForegroundImage(false)
			end
		end
	
		ready()
	end
end

-- keep hiding the loading... text while saving info is visible...
function hideLoadingWhileSavingVisibleUpdater()
	if (startButton and startButton.widgetForTransparency and startButton.widgetForButton) then
		if (startButton.widgetForButton:getLocaleKey() == "menu.loadingwindow.loading"
			or startButton.widgetForButton:getLocaleKey() == "menu.loadingwindow.startButtonSaving") then
			local shouldHide = false
			if (gui.menu.SaveInfoPopup and gui.menu.SaveInfoPopup.windowDescriptor and gui.menu.SaveInfoPopup.windowDescriptor.transparency) then
				if (gui.menu.SaveInfoPopup.windowDescriptor.transparency:getVisible()) then
					-- save info is visible, hide the loading text.
					shouldHide = true
				end
			end
			if (shouldHide) then
				startButton.widgetForTransparency:setTransparency(1.0)
			else
				startButton.widgetForTransparency:setTransparency(0.0)
			end
			-- still at loading, keep updating...
			state:runLuaStringWithDelay("gui.menu.LoadingWindow.hideLoadingWhileSavingVisibleUpdater()", 20)
		else
			-- loading window has non-loading text, stop this updating, make the button visible.
			startButton.widgetForTransparency:setTransparency(0.0)		
		end
	-- else loading window has gone away, stop this updating.
	end
end

-- this gets called when loading is complete (the loading cinematic may still be running though, cinematicReady gets called for that)
function loadReady()
	-- already called, just ignore any further calls
	if (loadReadyState) then
		return
	end	
	loadReadyState = true
	
	updateProgress(90)
	
	-- save game at the beginning of level
	if(gameState:saveLatestSave())
    then
		if (startButton) then
			startButton.widgetForTransparency:setTransparency(0.0)
			if (platformModule:isPlatformWiiU()) then
				startButton.widgetForButton:setFocusedFont("MenuActualButtonDisabledFontLarge");
			else
				startButton.widgetForButton:setFocusedFont("MenuActualButtonDisabledFont");
			end
			if gameState and gameState.isInNoSaveMode and gameState:isInNoSaveMode() then				
				startButton.widgetForButton:setLocaleKey("menu.loadingwindow.loading")
			else
				startButton.widgetForButton:setLocaleKey("menu.loadingwindow.startButtonSaving")
			end
			startButton.widgetForButton:setHideForegroundImage(true)
			startButton.widgetForButton:setCollapseForegroundImage(true)
			-- HACK: keep the loading hidden if saving popup appears...
			state:runLuaStringWithDelay("gui.menu.LoadingWindow.hideLoadingWhileSavingVisibleUpdater()", 20)
		end
	else
		ready()
	end

end

function ready()
	-- already called, just ignore any further calls
	if (readyState) then
		return
	end	
	readyState = true
	
	updateProgress(100)
	if (startButtonPadding) then
		local movement = VC2(0, 125)
		startButtonPadding:setWideForcedSize(startButtonPadding:getWideForcedSize() + movement)
		startButtonPadding:setForcedSize(startButtonPadding:getForcedSize() + movement)
	end

	if (autoStartWhenReady) then
		doStart()
	else
		enableStartButton()
		if (cinematicReadyState) then
			startButtonNoLongerSkips()
		end
	end	
end

-- This gets called if for example network connection breaks while scene is loading
function cancelMissionLoading()
	logger:debug("Loading window:cancelMissionLoading - Cancelling mission loading, going back to main menu hack in progress")
	-- Hack: I don't know how these menu utils are supposed to be used correctly, so just forcing this
	gameState:setSkipNextSave(true)
	changeToMainMenuUsingLoadingWindow();
end

function cancelMissionLoadingWithSaving()
	logger:debug("Loading window:cancelMissionLoadingWithSaving - Cancelling mission loading, going back to main menu hack in progress")
	changeToMainMenuUsingLoadingWindow();
end

-- this gets called when the loading cinematic is complete (note, )
function cinematicReady()
	if (cinematicReadyState) then
		return
	end
	cinematicReadyState = true
	
	if (readyState) then
		startButtonNoLongerSkips()
	end
end

function resetValues()
	thisModule.windowStateToSwitchTo = nil
	thisModule.customMenuOpenParams = nil
	thisModule.autoStartWhenReady = false
	thisModule.nextMissionLoadingWindowSecondary = false
	thisModule.missionId = nil
	readyState = false
	loadReadyState = false
	cinematicReadyState = false
end

------------------------------------------------
-- Helper functions
------------------------------------------------

function enableStartButton()
	if (startButton) then
		startButtonEnabled = true
		--gui.ButtonUtils.enableButton(startButton)
		startButton.widgetForTransparency:setTransparency(0.0)
		startButton.widgetForButton:setLocaleKey("menu.loadingwindow.startButtonSkip")
		startButton.widgetForButton:setHideForegroundImage(false)
		startButton.widgetForButton:setCollapseForegroundImage(false)
		
		-- HACK: this should really rather be handled properly by the window itself, but doing it manually for now.
		--local windowOwnerCursorIndex = guiRoot.getAllControllersCursorIndex()
		--guiRoot:setFocusedWidget(windowOwnerCursorIndex, startButton.widgetForButton:unwrap()) 
	end
	-- get rid of the loading bar
	-- this is done by updating the progress to 0 as progress bars don't have transparency...
	updateProgress(0)
	gui.menu.Menus.focusTopmostWindow()
end
	
function openCustomMenus(customMenuOpenParams)
	assert_table(customMenuOpenParams);
	
	local customMenuOpenMenuNames = customMenuOpenParams[1];
	local customMenuOpenMenuPreFuncStrings = customMenuOpenParams[2];
	
	assert_table(customMenuOpenMenuNames);
	assert_table(customMenuOpenMenuPreFuncStrings);
	
	local numCustomMenuOpenMenuNames = #customMenuOpenMenuNames
	local numCustomMenuOpenMenuPreFuncStrings = #customMenuOpenMenuPreFuncStrings
	
	if numCustomMenuOpenMenuNames ~= numCustomMenuOpenMenuPreFuncStrings then
		logger:error("LoadingWindow:openCustomMenus - customMenuOpenMenuNames table size doesn't match witch customMenuOpenMenuPreFuncStrings table size, cannot open custom menus.");
		return false;
	end
	
	local openedMenu = false;
	for i=1,numCustomMenuOpenMenuNames do			

		local customMenuOpenMenuName = customMenuOpenMenuNames[i]
		local customMenuOpenMenuPreFuncString = customMenuOpenMenuPreFuncStrings[i]
		
		-- Run possible function
		if customMenuOpenMenuPreFuncString ~= nil and string.len(customMenuOpenMenuPreFuncString) > 0 then
			state:runLuaString(customMenuOpenMenuPreFuncString);
		end
		
		-- Open the custom menu
		gui.menu.Menus.switchToWindowStateImmediately(nil, customMenuOpenMenuName);
		
		openedMenu = true;
	end
	
	state:runLuaStringWithDelay("gui.menu.Menus.focusTopmostWindow()", 30)
	return openedMenu;
end

function continueStartAfterUnpaused(cursorIndex, loadingWindowKey)
	if (loadingWindowKey ~= currentlyOpenLoadingWindowKey) then
		logger:warning("Aborting continueStartAfterUnpaused because the loading window validation key no longer matcher, probably switched to some other loading window.")
	end

	-- keep waiting for the host to actually unpause the game, then do the rest of the start stuff
	-- (which will apparently fail if the pause is still on while trying to that stuff)
	local startImmediatelyBecauseOfMainMenu = false
	if common.CommonUtils.isCurrentMissionMainMenuMission() then
		--if common.CommonUtils.getMainMenuPlayable() then
			-- start immediately, regardless of pause
		--else
			-- 
		--end
		startImmediatelyBecauseOfMainMenu = true
	end
	
	if (startImmediatelyBecauseOfMainMenu or (gameScene and not(gameScene:getIsPaused()))) then
		doStartAfterUnpaused(cursorIndex)
	else
		state:runLuaStringWithDelay("gui.menu.LoadingWindow.continueStartAfterUnpaused("..tostring(cursorIndex)..","..tostring(loadingWindowKey)..")", 50)
	end
end

function doStart(cursorIndex)	
	local playerMan = common.CommonUtils.getPlayerManager()
	if (playerMan) then
		-- anyone who clicks the ready button, will always make all of the players ready.
		-- We don't need this at the moment. Implement it if needed at some point.
		-- playerMan:makeAllPlayersReady()
	else
		logger:error("No player manager available, cannot make the players ready.")
	end	
	
	gui.menu.MenuMusicUtil.startCurrentMissionMusic();

	gui.cinematic.CinematicUtil.skipCinematicGUISpeech();
	
	-- Update main menu images
	gui.UI.updateMainMenuBGWithLogo();
	gui.UI.updateMainMenuBGNoLogo();

	-- Open automatically some custom menus if requested
	local customMenusOpened = false;	
	if customMenuOpenParams ~= nil then
		customMenusOpened = openCustomMenus(customMenuOpenParams);
	end
	
	if not customMenusOpened then
		-- Act normal
		gui.menu.Menus.switchToWindowState(nil, windowStateToSwitchTo);
	end
	
	-- hide all that crap that is going on before the player actually spawns and some updates have occurred
	-- (this mostly helps the client, the host generally has no issues anyways)	
	if (gui.menu.Menus.getWindowState([[startupFadeLevel]]) ~= [[startupFadeWindow]]) then
		if (not(gui.menu.Menus.isWindowStateInTransition([[startupFadeLevel]]))) then
			gui.menu.Menus.switchToWindowStateImmediately(nil, [[startupFadeWindow]])
		end
	end
	
	-- the rest of the stuff cannot be done while paused. thus, must wait for the host to allow unpausing...
	-- (due to net game, that might not happen immediately, so have to wait for a while)
	waitingForUnpause = true
	continueStartAfterUnpaused(cursorIndex, currentlyOpenLoadingWindowKey)
end

-- called once the game has unpaused
function doStartAfterUnpaused(cursorIndex)	
	waitingForUnpause = false
	
	if cursorIndex ~= nil then
		local replace = true
		if(platformModule:isPlatformTypePC()) then
			local kamController = cursorIndex >= engine.gui.WidgetTreeRoot.getFirstKAMCursorIndex() and cursorIndex <= engine.gui.WidgetTreeRoot.getLastKAMCursorIndex()
			if(kamController) then
				-- never change back to keyb&mouse
				replace = false
			elseif(gui.menu.mainmenu.multiplayermenu.HostGameMenu.controllerHasBeenChanged) then
				-- never change if controllers have been modified in this session
				replace = false
			end
			
			-- this is some kind of failsafe (usually will not go here)
			if not gameState:hasSelectedControllers() then
				replace = true
			end
		end
		if(replace) then
			gameState:replaceToSelectedControllers(cursorIndex)
		end
	end
	gameState:addPlayersWithSelectedControllers()

	-- fade in now...
	if (gui.menu.Menus.getWindowState([[startupFadeLevel]]) ~= [[emptyStartupFade]]) then
		if (not(gui.menu.Menus.isWindowStateInTransition([[startupFadeLevel]]))) then
			gui.menu.Menus.switchToWindowState(nil, [[emptyStartupFade]])
		else
			logger:warning("Should have changed to empty startup fade window state, but the window level is already in transition. (assuming it is already transitioning to the empty state)")
		end
	end
	-- HACK: Make sure character face HUD is up to date (it may not be if we are loading a game)
	gui.hud.CharacterInfo.createFaceTable()
end

-- returns <some containing crap to be set as child to the parent>, <the actual button>
-- old legacy
--[[
function createButton(name, func)
	local align = guiFactory:construct(engine.gui.Alignment.getStaticClassId())
	local theActualButton = guiFactory:construct(engine.gui.TextButton.getStaticClassId())
	
	theActualButton:setLocaleKey(name)
	align:setChild(theActualButton)
	
	if func then
		theActualButton.clickedBind = theActualButton:connectSignalClicked(func)
	end
	
	buttonArray[buttonArrayIndex] = theActualButton
	buttonArrayIndex = buttonArrayIndex + 1;
	
	return align, theActualButton
end
]]--

------------------------------------------------
-- Important functionality
------------------------------------------------

function doesExist()
	if loadingWindow then
		return true
	else
		return false
	end
end

function isLoading()
	return doesExist() and not startButtonEnabled
end

function createWindow(windowInput)
	assert_table(windowInput)
	
	currentlyOpenLoadingWindowKey = (currentlyOpenLoadingWindowKey + 1) % 10000
	
	-- failsafe
	state:runLuaStringWithDelay("gui.menu.ProgressInfoPopup.closeWindow()", 30)

	if loadingWindow then
		logger:error("Trying to create the loading window when it already exists.")
	end

	if (not(missionId) or not(windowStateToSwitchTo)) then
		logger:error("Required loading window values have not been set before opening it.")
	end
	
	local useSecondaryLoadingScreen = nextMissionLoadingWindowSecondary;
	-- HACK: Just a failsafe, reset now! (resetvalues() handles this but still) :)
	nextMissionLoadingWindowSecondary = false;

	-- background image rather from mission manager or something?
	local bgFileName = nil
	local fgFileName = nil
	
	local localmissionId = missionId;
	if localmissionId == "castle1_pc_demo" then
		localmissionId = "castle1";
	end
	
	local mainMenuMission = common.CommonUtils.isMainMenuMission(localmissionId);
	if mainMenuMission then
		bgFileName = "data/gui/menu/loadscreen/loadingscreen_mainmenu.tga"
	else	
		bgFileName = "data/gui/menu/loadscreen/loadingscreen_".. tostring(localmissionId) ..".tga"
	end
	
	loadingWindow = gui.WindowUtils.createWindow("LoadingWindow", windowInput, -1, nil, nil, bgFileName, nil, true)
	windowDescriptor = loadingWindow
	gui.WrappedWidgetUtils.decorateWithName(loadingWindow, "TargetSizeChange", { Name = "guiLoadingScreenSizeChangeFullscreenWindow" })
	
	local outerStack = guiFactory:construct(engine.gui.Stack.getStaticClassId())
	
	-- (this stuff is only for the start button)
	local align = guiFactory:construct(engine.gui.Alignment.getStaticClassId())
	align:setHorizontalAlignment(engine.gui.HorizontalAlignCenter)
	align:setVerticalAlignment(engine.gui.VerticalAlignCenter)
	local layout = guiFactory:construct(engine.gui.Table.getStaticClassId())
	
	local targetSize = guiRoot:getTargetSize()

	-- some crappy padding stuff to get the loading button at the correct location.
	local foo = guiFactory:construct(engine.gui.Panel.getStaticClassId())
	
	local startButtonHackOffset = 0
	if (platformModule:isPlatformWiiU()) then
		startButtonHackOffset = -20
		if (mainMenuMission) then
			startButtonHackOffset = -120
		end
	end
	
	-- Start button pos
	local fooY = getStartButtonPosY(targetSize.y, mainMenuMission)
	foo:setWideForcedSize(VC2(1, fooY + startButtonHackOffset))
	foo:setForcedSize(VC2(1, fooY + startButtonHackOffset))
	foo:setUseWideForcedSize(true)
	layout:addRow(foo)
	startButtonPadding = foo

	if (mainMenuMission) then
		-- Main menu / application progress bar
		progressBar = guiFactory:construct(engine.gui.ProgressBar.getStaticClassId())
		-- TODO: main menu loading bar looks?
		local progressBGFileName = ""
		local progressFGFileName = ""		
		--if platformModule:isPlatformWiiU() then
		--	progressBGFileName = "data/gui/menu/loadscreen/loadingbar_mainmenu_background.tga"
		--	progressFGFileName = "data/gui/menu/loadscreen/loadingbar_mainmenu_foreground.tga"
		--else
			progressBGFileName = "data/gui/menu/loadscreen/loadingbar_mainmenu_background.tga"
			progressFGFileName = "data/gui/menu/loadscreen/loadingbar_mainmenu_foreground.tga"
		--end
		progressBar:setBackgroundImage(progressBGFileName)
		progressBar:setFillImage(progressFGFileName)
	else
		-- Normal progress bar
		progressBar = guiFactory:construct(engine.gui.ProgressBar.getStaticClassId())
		local progressBGFileName = "data/gui/menu/loadscreen/loadingbar_levels_background.tga"
		local progressFGFileName = "data/gui/menu/loadscreen/loadingbar_levels_foreground.tga"
		progressBar:setBackgroundImage(progressBGFileName)
		progressBar:setFillImage(progressFGFileName)
	end
	
	
	local useDemoLoadingWindow = false;
	if gameBaseApplicationModule:getDemo() then
		if platformModule:isPlatformWiiU() then
			useDemoLoadingWindow = false;
		else
			useDemoLoadingWindow = true;
		end
	end	
	
	if useDemoLoadingWindow then	
		local demoMissionId = localmissionId;
		if not common.CommonUtils.isMainMenuMission(demoMissionId) then
			demoMissionId = demoMissionId .. "_demo";
		end
	end

	local headerLabel = guiFactory:construct(engine.gui.TextLabel.getStaticClassId())
	headerLabel:setDock(engine.gui.DockNone)
	headerLabel:setFont("LoadingScreenHeaderTextFont")
	headerLabel:setLocaleKey("menu.mission."..localmissionId)
	
	local headerPanel = guiFactory:construct(engine.gui.Panel.getStaticClassId())
	local headerAlign = guiFactory:construct(engine.gui.Alignment.getStaticClassId())
	headerAlign:setHorizontalAlignment(engine.gui.HorizontalAlignLeft)
	headerAlign:setVerticalAlignment(engine.gui.VerticalAlignTop)
	headerAlign:setDock(engine.gui.DockFill)
	headerAlign:setChild(headerLabel)
	headerPanel:setUseWidePosition(true)
	headerPanel:setForcedSize(VC2(522, 60))

	-- Map name text position
	local headerPanelPos = VC2(500, getMapNameY(targetSize.y))
	headerPanel:setWidePosition(headerPanelPos)
	headerPanel:setPosition(headerPanelPos)
	headerPanel:setChild(headerAlign)
	
	local progressBarPanel = guiFactory:construct(engine.gui.Panel.getStaticClassId())
	
	-- Side ways this seems to be ok but the vertical pos is way off
	progressBarPanel:setChild(progressBar)	
	progressBarPanel:setUseWidePosition(true)
	-- Progress bar position
	if (mainMenuMission) then
		progressBarPanel:setForcedSize(VC2(600, 100))
		local barPosX = (targetSize.x / 2.0) - 300
		progressBarPanel:setWidePosition(VC2(barPosX, getLoadingBarY(targetSize.y, true)))
		progressBarPanel:setPosition(VC2(barPosX, getLoadingBarY(targetSize.y, true)))
	else
		local barSize = VC2(570, 120)
		progressBarPanel:setForcedSize(barSize)
		local barPosX = (targetSize.x / 2.0) - (barSize.x / 2.0)
		local barPosY = getLoadingBarY(targetSize.y, false)
		progressBarPanel:setWidePosition(VC2(barPosX, barPosY))
		progressBarPanel:setPosition(VC2(barPosX, barPosY))
	end
	
	if platformModule:isPlatformWiiU() or platformModule:isPlatformPS4() then
		if(localeModule:getSubtitleLanguage() == "jp") then
			textPanel:setWidePosition(VC2(80, 264))
			textPanel:setPosition(VC2(80, 324))
		end
	end
	
	-- always create the start button, just to allow focus to this window
	startButton = gui.Trine2ButtonUtils.createTrine2LoadingScreenButton("StartButton", "menu.loadingwindow.loading")
	gui.WrappedWidgetUtils.wrapWidgetForTransparency(startButton)
	startButton.widgetForButton:setDisabledFont("")		
	startButton.widgetForButton:setHideForegroundImage(true)
	startButton.widgetForButton:setCollapseForegroundImage(true)
	gui.WrappedWidgetUtils.wrapWidgetForAlignment(startButton, gui.AlignmentUtils.getCenterMiddleAlignment())
	
	startButton.widgetForButton:setAudioEventClick("")
	gui.ButtonUtils.addButtonClickedEvent(startButton, function(cursorIndex) startClicked(cursorIndex) end)
	layout:addRow(startButton.bottomWidget)
	
	-- instead of disabling the start button, just making it fully transparent and handling click ignore manually (this allows it to be still focused)
	startButtonEnabled = false
	startButton.widgetForTransparency:setTransparency(0.0)
	if platformModule:isPlatformTypePC() then
		--local shortcutFunctionName = "shortcut_accept"
		--tm[shortcutFunctionName] = function (cursorIndex) startClickedWithShortcut(cursorIndex) return true end
		--gui.menu.Trine2MenuWindowUtil.addWindowShortcut(thisModule, "accept", shortcutFunctionName)
	end
	
	if platformModule:isPlatformWiiU() or platformModule:isPlatformPS4() then
		local shortcutFunctionName = "shortcut_accept"
		tm[shortcutFunctionName] = function (cursorIndex) startClickedWithShortcut(cursorIndex) return true end
		gui.menu.Trine2MenuWindowUtil.addWindowShortcut(tm, "accept", shortcutFunctionName)
	end		

	state:runLuaStringWithDelay("gui.menu.LoadingWindow.focusHax()", 100)
	
	align:setChild(layout)
	outerStack:push(headerPanel)
	outerStack:push(progressBarPanel)
	outerStack:push(align) -- the start button
	
	-- attach all the internal stuff to the base window
	loadingWindow.topWidget:push(outerStack)

	-- (ensuring this has not leaked from some previous start menu...)
	waitingForUnpause = false
	
	state:runLuaStringWithDelay("gui.menu.LoadingWindow.hideLoadingWhileSavingVisibleUpdater()", 20)	
	
	return loadingWindow.bottomWidget
end

function getMapNameY(targetSizeY)
	if targetSizeY < 1079 then
		logger:error("Unknown target size!")
	elseif targetSizeY < 1080.5 then 
		-- 16:9
		return 300
	elseif targetSizeY < 1200.5 then 
		--16:10
		return 300
	elseif targetSizeY < 1440.5 then 
		-- 4:3
		return 375
	elseif targetSizeY < 1536.5 then 
		-- 5:4
		return 375
	else
		logger:error("Unknown target size!")
	end
end

function getStartButtonPosY(targetSizeY, mainMenu)
	if targetSizeY < 1079 then
		logger:error("Unknown target size!")
	elseif targetSizeY < 1080.5 then 
		-- 16:9
		if mainMenu then return 884 end
		return 900
	elseif targetSizeY < 1200.5 then 
		--16:10
		if mainMenu then return 884 end
		return 900
	elseif targetSizeY < 1440.5 then 
		-- 4:3
		if mainMenu then return 1050 end
		return 1080
	elseif targetSizeY < 1536.5 then 
		-- 5:4
		if mainMenu then return 1050 end
		return 1080
	else
		logger:error("Unknown target size!")
	end
end

function getLoadingBarY(targetSizeY, mainMenu)
	if targetSizeY < 1079 then
		logger:error("Unknown target size!")
	elseif targetSizeY < 1080.5 then 
		-- 16:9
		if mainMenu then return 1000 end
		return 800
	elseif targetSizeY < 1200.5 then 
		--16:10
		if mainMenu then return 1000 end
		return 800
	elseif targetSizeY < 1440.5 then 
		-- 4:3
		if mainMenu then return 1250 end
		return 1050
	elseif targetSizeY < 1536.5 then 
		-- 5:4
		if mainMenu then return 1250 end
		return 1050
	else
		logger:error("Unknown target size!")
	end
end


function destroyWindow()
	if(missionManager) then
		--if(missionId ~= "dlc_level7_dwarven_caverns") then -- dlc_level7_dwarven_caverns is really Trine 2 specific level
			missionManager:setMissionUnlocked(missionId, true)
		--end
	end
	
	if (loadingWindow == nil) then
		logger:error("Attempt to destroyWindow for loadingWindow while the window does not exist.")
	end
	gui.WindowUtils.deleteWindow(loadingWindow)
	windowDescriptor = nil
	loadingWindow = nil
	startButton = nil
	progressBar = nil
	startButtonPadding = nil
	if beginReenumerateBind then beginReenumerateBind:disconnect() end
	beginReenumerateBind = nil
	if doneReenumerateBind then doneReenumerateBind:disconnect() end
	doneReenumerateBind = nil
	resetValues()
end


-- getter for the window descriptor
function getWindowDescriptor()
	if (loadingWindow == nil) then
		logger:error("Attempt to getWindowDescriptor for loading window while the window does not exist.")
	end
	return loadingWindow
end

function startClickedWithShortcut(cursorIndex)
	--if(gui.TouchscreenUtils.isCursorDRC(cursorIndex)) then
		startClicked(cursorIndex)
	--end
end

function startClicked(cursorIndex)
	if (not(startButtonEnabled)) then
		return false
	end
	
	-- already clicked this? don't allow multiple clicks if already starting up...
	if (waitingForUnpause) then
		return false
	end

	-- HACK: Make sure any trophy popup that may have been opened just before loading started, gets 
	-- hidden
	if gui.menu.TrophyPopup.doesExist() then
		gui.menu.Menus.switchToWindowState([[trophyLevel]], [[emptyTrophy]])
	end
-- 	logger:debug("StartClicked with cursorIndex " .. cursorIndex)
	if cursorIndex ~= guiRoot.getAllControllersCursorIndex() then
		doStart(cursorIndex)
	end
	return true
end

function updateProgress(progressPercentage)
	--logger:debug("Loading progress: " .. tostring(progressPercentage))
	if (progressBar) then
		progressBar:setProgress(progressPercentage)
	end
end

function focusHax()
	if startButton == nil then return end
	guiRoot:setFocusedWidgetForAllCursor(startButton.widgetForButton:unwrap())
	state:runLuaStringWithDelay("gui.menu.LoadingWindow.focusHax()", 100)
end


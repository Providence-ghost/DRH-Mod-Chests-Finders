package mods.chest_finder;

import brain.gameObject.GameObject;
import distributedObjects.DistributedDungeonFloor;
import distributedObjects.DistributedDungeonSummary;
import doobers.DooberGameObject;
import facade.DBFacade;
import gameMasterDictionary.GMMapNode;
import mods.api.Context;
import stateMachine.mainStateMachine.LoadingScreenState;
import stateMachine.mainStateMachine.TownState;

/**
 * The search: enter a run, read its chests, restart it until they match.
 *
 * IDLE: nothing to do. ENTERING: a run is loading. FOUND: the run matches, the player plays it. RESTARTING: leaving a run to enter a new one.
 */
class Searcher {
	static inline final IDLE = 0;

	static inline final ENTERING = 1;

	static inline final FOUND = 2;

	static inline final RESTARTING = 3;

	/** Seconds after the floor's objects are all in before its chests are read. */
	static inline final SETTLE = 0.8;

	static inline final ENTER_TIMEOUT = 120.0;

	/** The tries of one search: then it stops, until the player starts another. */
	static inline final MAX_TRIES = 30;

	/** The least seconds between entering two runs, so as never to be faster than a restart by hand. */
	static inline final ENTRY_GAP = 5.0;

	var context:Context;

	var options:Options;

	var banner:Banner;

	var phase:Int = 0;

	var node:Null<GMMapNode>;

	var tries:Int = 0;

	/** When the search last entered a run. Kept when a search stops, so the next one waits too. */
	var enteredAt:Float = -100.0;

	/** A run that does not match waits to be left, until ENTRY_GAP has passed. */
	var waiting:Bool = false;

	/** Chest ids seen in this run, and the objects they came from. */
	var found:Array<Int> = [];

	var seen:Map<String, Bool> = new Map();

	/** Where each chest seen lies, to tell the co-op rooms' once the floor is in. */
	var places:Array<{chest:Int, x:Float, y:Float}> = [];

	/** The last floor the game made. */
	var floorObject:Dynamic;

	/** When the floor's objects were all in, 0 while they are not. */
	var closedAt:Float = 0;

	/** When the phase began. */
	var since:Float = 0;

	/** The next loading screen is the search's own. */
	var expectLoading:Bool = false;

	var restart:Restart;

	/** The results screen of the found run. */
	var summary:Null<DistributedDungeonSummary>;

	/** When Auto restart starts again, 0 while the results screen is not done with. */
	var replayAt:Float = 0;

	public function new(context:Context, options:Options) {
		this.context = context;
		this.options = options;
		banner = new Banner(context, function() stop("Search stopped."));
		restart = new Restart(context, newAttempt, function(message) stop(message));
	}

	public var busy(get, never):Bool;

	function get_busy():Bool {
		return phase == ENTERING || phase == RESTARTING;
	}

	/** Whether a run was entered too recently to start a search, telling the player if so. */
	public function tooSoon():Bool {
		var left = enteredAt + ENTRY_GAP - haxe.Timer.stamp();
		if (left <= 0)
			return false;
		banner.show("Wait " + Math.ceil(left) + "s, then press Find Chests again.", false, 3);
		return true;
	}

	/** Starts a search on a dungeon the player can enter. */
	public function start(target:GMMapNode):Void {
		var problem = impossible(target);
		if (problem != null) {
			banner.show(problem, false, 6);
			return;
		}
		node = target;
		tries = 0;
		attempt();
	}

	public function stop(?message:String):Void {
		// A countdown of Auto restart is something to stop too.
		var wasActive = busy || replayAt > 0;
		phase = IDLE;
		waiting = false;
		expectLoading = false;
		summary = null;
		replayAt = 0;
		restart.cancel();
		if (message != null && wasActive)
			banner.show(message, false, 4);
		else
			banner.hide();
	}

	function tables():Dynamic {
		var facade = context.core.facade;
		return facade == null ? null : facade.gameMaster.mGameMasterJson;
	}

	/** A boss dungeon gives a fixed reward chest: there is nothing to search. */
	public function fixedReward(target:GMMapNode):Bool {
		var json = tables();
		var pages:Array<Dynamic> = json == null ? null : json.MapPage;
		if (pages != null)
			for (page in pages)
				if (page.Id == target.Id)
					return page.BossRewardTreasureId != null && page.BossRewardTreasureId != 0;
		return false;
	}

	/** The floors of a run of the dungeon, as the battle popup shows them. */
	public function floorsOf(target:GMMapNode):Int {
		var facade = context.core.facade;
		var tier:Dynamic = facade == null ? null : facade.gameMaster.coliseumTierByConstant.itemFor(target.TierRank);
		return tier == null ? 1 : tier.TotalFloors;
	}

	/** Why the wish can never come true on this dungeon, from the game's own tables, null if it can. */
	function impossible(target:GMMapNode):Null<String> {
		var json = tables();
		var rows:Array<Dynamic> = json == null ? null : json.RaritySpawn;
		if (rows == null)
			return null;
		var values = options.wantedValues();
		// On several floors one of two is enough, so one that never appears does not matter.
		var anyOne = values.length > 1 && floorsOf(target) > 1;
		for (row in rows)
			if (row.Constant == target.TierRank) {
				var never:Array<String> = [];
				for (value in values) {
					var odds:Dynamic = Reflect.field(row, Chests.column(value));
					if (odds != null && odds <= 0)
						never.push(Chests.label(Chests.id(value)));
				}
				if (never.length > 0 && (!anyOne || never.length == values.length))
					return never[0] + " chests never appear in this dungeon.";
			}
		return null;
	}

	/** The first run, from the world map. */
	function attempt():Void {
		var facade = context.core.facade;
		var target = node;
		if (facade == null || target == null) {
			stop();
			return;
		}
		newAttempt();
		facade.playerActivityCount.afterMaintenanceCheck(function() {
			// Stopped while the game was checking for maintenance.
			if (phase != ENTERING)
				return;
			expectLoading = true;
			enteredAt = haxe.Timer.stamp();
			// Always private: a public run could be one with other players, joined again each time.
			facade.mainStateMachine.enterLoadingScreenState(target.Id, target.NodeType, 0, 0, true, true);
		});
	}

	/** Forgets the last run, before the next one loads. */
	function newAttempt():Void {
		tries++;
		waiting = false;
		enteredAt = haxe.Timer.stamp();
		found = [];
		seen = new Map();
		places = [];
		closedAt = 0;
		summary = null;
		replayAt = 0;
		// A restart goes to the loading screen itself; the first run sets this later.
		expectLoading = phase == RESTARTING;
		setPhase(ENTERING);
		banner.show("Searching " + Chests.names(options.wanted()) + " - try " + tries, true);
	}

	function setPhase(next:Int):Void {
		phase = next;
		since = haxe.Timer.stamp();
	}

	public function objectReady(object:GameObject):Void {
		if (Std.isOfType(object, DistributedDungeonFloor))
			floorObject = object;
		if (phase == IDLE)
			return;
		if (Std.isOfType(object, DooberGameObject)) {
			var doober:DooberGameObject = cast object;
			var data = doober.mDooberData;
			if (data == null || data.ChestId == 0)
				return;
			var key = Std.string(doober.id);
			if (seen.exists(key))
				return;
			seen.set(key, true);
			var chestId:Int = data.ChestId;
			var position = doober.position;
			places.push({chest: chestId, x: position.x, y: position.y});
			context.log("try " + tries + ": " + Chests.label(chestId) + " chest at " + Std.int(position.x) + "," + Std.int(position.y)
				+ (closedAt > 0 ? " (after the floor loaded)" : ""));
		} else if (Std.isOfType(object, DistributedDungeonSummary)) {
			if (phase == FOUND)
				summary = cast object;
		}
	}

	/** The server has sent everything the floor starts with. */
	public function floorLoaded():Void {
		if (phase == ENTERING)
			closedAt = haxe.Timer.stamp();
	}

	public function stateEntered(state:Dynamic):Void {
		if (!Std.isOfType(state, LoadingScreenState))
			return;
		if (expectLoading)
			expectLoading = false;
		else
			// The player went into a dungeon by themselves: that run is not the search's.
			stop();
	}

	/** A run left for another state while a restart waits for the server: the restart is off. */
	public function stateExited(state:Dynamic):Void {
		if ((restart.pending || waiting) && state.name == "RunState")
			stop("Restart interrupted: search stopped.");
	}

	public function townEntered():Void {
		switch (phase) {
			case ENTERING:
				stop("Could not enter the dungeon: search stopped.");
			case RESTARTING:
				stop("Restart interrupted: search stopped.");
			case FOUND:
				stop();
			default:
		}
	}

	public function objectGone(object:GameObject):Void {
		if (object == floorObject)
			floorObject = null;
		if (object == summary) {
			summary = null;
			replayAt = 0;
		}
	}

	public function tick():Void {
		banner.tick();
		restart.tick();
		var facade = context.core.facade;
		if (facade == null)
			return;
		var now = haxe.Timer.stamp();
		switch (phase) {
			case ENTERING:
				if (closedAt > 0 && now - closedAt >= SETTLE && facade.mainStateMachine.currentStateName == "RunState")
					judge();
				else if (now - since > ENTER_TIMEOUT)
					stop("The dungeon did not load: search stopped.");
			case RESTARTING:
				if (waiting && now - enteredAt >= ENTRY_GAP)
					leave(facade);
			case FOUND:
				replay(facade, now);
			default:
		}
	}

	/** Auto restart: once the rewards are dealt with, a countdown, then a new search. */
	function replay(facade:DBFacade, now:Float):Void {
		if (summary == null)
			return;
		var settled = options.autoReplay.value && SummaryRules.blocked(summary) == null
			&& facade.menuNavigationController.getTopUILayer() == "DISTRIBUTED_DUNGEON_SUMMARY";
		if (!settled) {
			if (replayAt > 0)
				banner.hide();
			replayAt = 0;
			return;
		}
		if (replayAt == 0)
			replayAt = Math.max(now + options.restartDelay(), enteredAt + ENTRY_GAP);
		if (now < replayAt) {
			banner.show("Searching again in " + Math.ceil(replayAt - now) + "s", true);
			return;
		}
		var finished = summary;
		summary = null;
		replayAt = 0;
		tries = 0;
		setPhase(RESTARTING);
		restart.request(node, finished);
	}

	/** Leaves the run that did not match, for the next try. */
	function leave(facade:DBFacade):Void {
		waiting = false;
		if (facade.mainStateMachine.currentStateName != "RunState")
			stop("Restart interrupted: search stopped.");
		else
			restart.request(node, null);
	}

	/** The chests that count: not the co-op rooms' when the option skips them. */
	function countChests():Array<Int> {
		var tiles:Dynamic = floorObject == null ? null : floorObject.mTileNetworkComponents;
		var list:Array<Int> = [];
		for (place in places)
			if (options.skipCoop.value && CoopRooms.holds(tiles, place.x, place.y))
				context.log("try " + tries + ": " + Chests.label(place.chest) + " chest ignored, it is in a two-player room");
			else
				list.push(place.chest);
		return list;
	}

	/** Keeps the run or restarts it, on what floor 1 holds: later floors are the player's alone. */
	function judge():Void {
		closedAt = 0;
		found = countChests();
		var wanted = options.wanted();
		var missing = Chests.missing(wanted, found);
		var dungeon = context.state.dungeon;
		var count = dungeon == null ? 1 : dungeon.floorCount;
		context.log("try " + tries + ", floor 1/" + count + ": " + Chests.names(found));
		// Two chests over several floors: one of them is enough, as the player accepted.
		if (missing.length == 0 || (count > 1 && missing.length < wanted.length)) {
			setPhase(FOUND);
			banner.show("Found on try " + tries + ": " + Chests.names(found) + ". Have fun!", false, 6, true);
			return;
		}
		if (tries >= MAX_TRIES) {
			stop();
			banner.show("No match in " + MAX_TRIES + " tries: search stopped. To search again, leave the dungeon and press Find Chests.", false, 8);
			return;
		}
		setPhase(RESTARTING);
		// The next tick leaves the run, or a later one if it was entered just now.
		waiting = true;
		banner.show("Try " + tries + ": " + Chests.names(found) + ". Restarting...", true);
	}
}

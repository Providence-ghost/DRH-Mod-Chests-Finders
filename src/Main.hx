package mods.chests_finders;

import distributedObjects.PlayerGameObjectOwner;
import mods.api.Context;
import mods.api.Mod;
import openfl.utils.Timer;
import openfl.events.TimerEvent;
import town.MapTownSubState;

/**
 * Chests Finders. It reaches the game's classes (`extends`) for the battle popup, the chests a floor
 * holds, and entering and leaving a dungeon.
 */
class Main extends Mod {
	var options:Options;

	var searcher:Searcher;

	var button:FindButton;

	var timer:Null<Timer>;

	var closureListener:Null<Dynamic->Void>;

	var context:Context;

	override public function init(context:Context):Void {
		this.context = context;
		options = new Options(context);
		searcher = new Searcher(context, options);
		button = new FindButton(context, options, searcher);

		context.core.onObjectReady(function(object) {
			searcher.objectReady(object);
			if (Std.isOfType(object, PlayerGameObjectOwner))
				syncGold(cast object);
		});
		// A restart skips the town's account reload: the next HUD reads the gold kept here.
		context.core.onFieldReceived(function(object, field, name) {
			if (Std.isOfType(object, PlayerGameObjectOwner) && StringTools.endsWith(name, ".basicCurrency"))
				syncGold(cast object);
		});
		context.core.onObjectGone(function(object) {
			searcher.objectGone(object);
			if (Std.isOfType(object, PlayerGameObjectOwner))
				syncGold(cast object);
		});
		context.core.onStateEnter(function(machine, state) {
			if (Std.isOfType(state, MapTownSubState))
				button.mapEntered(cast state);
			searcher.stateEntered(state);
		});
		context.core.onStateExit(function(machine, state) {
			searcher.stateExited(state);
			if (Std.isOfType(state, MapTownSubState))
				button.mapExited();
		});
		context.onTownEnter(function() searcher.townEntered());
		// Up to DRH 21, leaving town from the map is not told by the map's own state.
		context.onTownExit(function() button.mapExited());
		context.keys.action("stop", "Stop search", "Stops the chest search.", 117).onPress(function() searcher.stop("Search stopped."));
	}

	function syncGold(owner:PlayerGameObjectOwner):Void {
		var facade = context.core.facade;
		if (facade != null && facade.dbAccountInfo != null)
			GoldCache.sync(facade.dbAccountInfo, owner.basicCurrency);
	}

	override public function ready(context:Context):Void {
		closureListener = function(_) searcher.floorLoaded();
		context.core.facade.eventManager.addEventListener("FLOOR_INTEREST_CLOSURE", closureListener);
		timer = new Timer(200);
		timer.addEventListener(TimerEvent.TIMER, function(_) {
			if (!context.core.alive)
				return;
			searcher.tick();
			button.tick();
		});
		timer.start();
	}

	override public function dispose():Void {
		if (searcher != null)
			searcher.stop();
		if (timer != null)
			timer.stop();
		if (closureListener != null && context.core.facade != null)
			context.core.facade.eventManager.removeEventListener("FLOOR_INTEREST_CLOSURE", closureListener);
	}
}

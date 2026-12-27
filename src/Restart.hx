/*
 * The restart method below (ExitHook, the two ways of leaving a run, the gold cache and the summary
 * checks) is adapted from Auto Dungeon / Loot Manager, under the MIT License:
 *
 * Copyright (c) 2026 Danny
 * Copyright (c) 2026 iClawSuit
 * Copyright (c) 2026 Drandox
 *
 * Permission is hereby granted, free of charge, to any person obtaining a copy
 * of this software and associated documentation files (the "Software"), to deal
 * in the Software without restriction, including without limitation the rights
 * to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
 * copies of the Software, and to permit persons to whom the Software is
 * furnished to do so, subject to the following conditions:
 *
 * The above copyright notice and this permission notice shall be included in all
 * copies or substantial portions of the Software.
 *
 * THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
 * IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
 * FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
 * AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
 * LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
 * OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
 * SOFTWARE.
 */
package mods.chests_finders;

import brain.event.EventComponent;
import distributedObjects.DistributedDungeonSummary;
import gameMasterDictionary.GMMapNode;
import mods.api.Context;
import openfl.events.Event;

/**
 * Leaves the run and enters the same dungeon again. From a floor, the next loading screen follows the
 * server's exit answer at once, without the town. From the results screen, the account is reloaded
 * first so that the rewards are in.
 */
class Restart {
	static inline final TIMEOUT = 15.0;

	public var pending(default, null):Bool = false;

	var context:Context;

	/** Called just before the loading screen of the new run. */
	var entering:Void->Void;

	var failed:String->Void;

	var hook:ExitHook = new ExitHook();

	var target:Null<GMMapNode>;

	var fromSummary:Bool = false;

	/** False once cancelled, for the account reload still on its way. */
	var wanted:Bool = false;

	var since:Float = 0;

	public function new(context:Context, entering:Void->Void, failed:String->Void) {
		this.context = context;
		this.entering = entering;
		this.failed = failed;
	}

	/** Leaves the current run, from its results screen when `summary` is given. */
	public function request(node:GMMapNode, summary:Null<DistributedDungeonSummary>):Void {
		var facade = context.core.facade;
		if (pending || facade == null || facade.mainStateMachine.currentStateName != "RunState")
			return;
		var callback:Dynamic = null;
		if (summary != null) {
			var section = Reflect.field(summary, "mNextFloorSection");
			callback = section == null ? null : Reflect.field(section, "mCallback");
			if (!Reflect.isFunction(callback)) {
				failed("The results screen could not be closed: search stopped.");
				return;
			}
		}
		var run = Reflect.field(facade.mainStateMachine, "mRunState");
		var events:EventComponent = cast Reflect.field(run, "mEventComponent");
		try {
			if (!hook.arm(events, exited)) {
				failed("Could not restart the dungeon: search stopped.");
				return;
			}
			target = node;
			fromSummary = summary != null;
			pending = true;
			wanted = true;
			since = haxe.Timer.stamp();
			if (summary != null) {
				// The results screen's own cleanup, without Next's other dungeon.
				Reflect.callMethod(summary, callback, []);
			} else {
				closeExitPopup();
				facade.dbAccountInfo.dbAccountParams.flushParams();
				facade.mDistributedObjectManager.mMatchMaker.RequestExit();
			}
		} catch (error:Dynamic) {
			context.log("restart: " + Std.string(error));
			cancel();
			failed("Could not restart the dungeon: search stopped.");
		}
	}

	/** An exit popup the player left open would outlive the floor. */
	function closeExitPopup():Void {
		var hud:Dynamic = context.core.facade.hud;
		if (hud == null)
			return;
		for (name in ["mLootLossPopup", "mInfiniteExitPopup"]) {
			var popup = Reflect.field(hud, name);
			if (popup != null)
				Reflect.callMethod(popup, Reflect.field(popup, "destroy"), []);
		}
	}

	function exited(event:Event):Void {
		if (!pending)
			return;
		pending = false;
		hook.restore();
		var machine = context.core.facade.mainStateMachine;
		try {
			if (fromSummary) {
				machine.setOneShotReloadTownCallback(function() {
					if (wanted && context.core.alive)
						enter();
					else
						machine.enterTownState();
				});
				machine.enterReloadTownState();
			} else
				enter();
		} catch (error:Dynamic) {
			context.log("restart: " + Std.string(error));
			failed("Could not enter the dungeon again: search stopped.");
			machine.enterReloadTownState();
		}
	}

	function enter():Void {
		wanted = false;
		var node = target;
		entering();
		// Always private: a public run could be one with other players, joined again each time.
		context.core.facade.mainStateMachine.enterLoadingScreenState(node.Id, node.NodeType, 0, 0, false, true);
	}

	/** Gives the game its own exit handler back. */
	public function cancel():Void {
		pending = false;
		wanted = false;
		hook.restore();
	}

	public function tick():Void {
		if (pending && haxe.Timer.stamp() - since > TIMEOUT) {
			cancel();
			failed("Could not leave the dungeon: search stopped.");
		}
	}
}

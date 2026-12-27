package mods.chests_finders;

import mods.api.Context;
import mods.api.settings.Choice;
import mods.api.settings.Flag;

/** The mod's rows in the game's MODS tab. */
class Options {
	static inline final DISABLED = "disabled";

	public var autoReplay:Flag;

	public var restartAfter:Choice;

	public var first:Choice;

	public var second:Choice;

	public var skipCoop:Flag;

	public function new(context:Context) {
		var settings = context.settings;
		autoReplay = settings.flag("auto_replay", "Auto restart", "Search again after you finish a found run.", false);
		restartAfter = settings.choice("restart_after", "Restart after", "", delays(), "6");
		first = settings.choice("first", "First chest", "", Chests.choices(), "royal");
		// A new id: the value an older version kept under "second" must not turn a second chest on.
		var seconds:Array<Dynamic> = [{value: DISABLED, label: "Disabled"}];
		second = settings.choice("second_chest", "Second chest", "", seconds.concat(Chests.choices()), DISABLED);
		skipCoop = settings.flag("skip_coop", "Skip co-op chests", "Ignore chests behind plates two players must hold.", true);
	}

	static function delays():Array<Dynamic> {
		var list:Array<Dynamic> = [];
		for (seconds in [0, 1, 2, 3, 4, 5, 6, 8, 10, 15, 20, 30])
			list.push({value: Std.string(seconds), label: seconds + (seconds == 1 ? " second" : " seconds")});
		return list;
	}

	/** Seconds Auto restart waits on the finished results screen. */
	public function restartDelay():Float {
		return Std.parseInt(restartAfter.value);
	}

	public function wanted():Array<Int> {
		var list:Array<Int> = [];
		for (value in wantedValues())
			list.push(Chests.id(value));
		return list;
	}

	public function wantedValues():Array<String> {
		var list = [first.value];
		if (second.value != DISABLED)
			list.push(second.value);
		return list;
	}
}

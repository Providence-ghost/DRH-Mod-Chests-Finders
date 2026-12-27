package mods.chests_finders;

/** The chests that can be searched for, and whether a set of found chests satisfies a wish. */
class Chests {
	/** The option's values, in the order the menu goes through them. */
	public static function choices():Array<Dynamic> {
		return [
			{value: "royal", label: "Royal"},
			{value: "small", label: "Small"},
			{value: "rare", label: "Rare"},
			{value: "uncommon", label: "Uncommon"},
			{value: "common", label: "Common"}
		];
	}

	/** The game's chest id (the `Chests` table of its GameMaster). */
	public static function id(value:String):Int {
		return switch (value) {
			case "royal": 60006;
			case "small": 60005;
			case "rare": 60003;
			case "uncommon": 60002;
			case "common": 60001;
			default: 0;
		}
	}

	/** The column of the game's `RaritySpawn` table for a choice. */
	public static function column(value:String):String {
		return switch (value) {
			case "royal": "ROYAL_ITEM_BOX";
			case "small": "SMALL_ITEM_BOX";
			case "rare": "RARE_CHEST";
			case "uncommon": "UNCOMMON_CHEST";
			default: "COMMON_CHEST";
		}
	}

	public static function label(chestId:Int):String {
		return switch (chestId) {
			case 60001: "Common";
			case 60002: "Uncommon";
			case 60003: "Rare";
			case 60004: "Legendary";
			case 60005: "Small";
			case 60006: "Royal";
			default: "Unknown";
		}
	}

	public static function names(chestIds:Array<Int>):String {
		if (chestIds.length == 0)
			return "none";
		var list:Array<String> = [];
		for (chestId in chestIds)
			list.push(label(chestId));
		return list.join(" + ");
	}

	/** The wanted chests that `found` does not cover. Each found chest counts once. */
	public static function missing(wanted:Array<Int>, found:Array<Int>):Array<Int> {
		var left = found.copy();
		var result:Array<Int> = [];
		for (chestId in wanted)
			if (!left.remove(chestId))
				result.push(chestId);
		return result;
	}
}

package mods.chests_finders;

/**
 * The rooms of the game's tile files whose reward opens only while two or more pressure plates are held
 * at once: each tile's id and where its chests can appear inside it. Taken from the `tiles.json` files of
 * DRH 21 (Resources/Levels). Plate puzzles with timers or switches, which one player can do, are not here.
 */
class CoopRooms {
	/** How far from its spot a chest still belongs to it. */
	static inline final REACH = 120.0;

	static var rooms:Map<String, Array<Array<Int>>>;

	static function all():Map<String, Array<Array<Int>>> {
		if (rooms == null)
			rooms = [
			"111.1311107315391" => [[120, 420], [120, 480]], // arena
			"1166.1364436050608" => [[450, 120]], // arena
			"13.1311963366708" => [[450, 390]], // arena
			"68.1313567789154" => [[450, 390]], // arena
			"799.1364424018418" => [[469, 382]], // arena
			"692.1343072027001" => [[450, 150]], // catacombs
			"11.1342039271866" => [[450, 60]], // prison
			"6.1341866237439" => [[450, 420]], // prison
			"316.1334787389358" => [[450, 622], [420, 690], [472, 690]], // aztec
			"124.1320354772680" => [[450, 390]], // dino
			"795.1327540179880" => [[539, 211]], // caves
			"4.1341268432630" => [[480, 120]], // village
			];
		return rooms;
	}

	/** Whether the point of the floor is a reward spot of such a room, given the floor's placed tiles. */
	public static function holds(tiles:Dynamic, x:Float, y:Float):Bool {
		if (tiles == null)
			return false;
		var count:Int = tiles.length;
		for (i in 0...count) {
			var tile:Dynamic = tiles[i];
			var spots:Null<Array<Array<Int>>> = all().get(Std.string(tile.tileId));
			if (spots == null)
				continue;
			var left:Float = tile.x;
			var top:Float = tile.y;
			for (spot in spots) {
				var dx = x - (left + spot[0]);
				var dy = y - (top + spot[1]);
				if (dx * dx + dy * dy <= REACH * REACH)
					return true;
			}
		}
		return false;
	}
}

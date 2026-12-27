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

/** Only leave a summary after its normal reward and inventory work has settled. */
class SummaryRules {
	public static function blocked(summary:Dynamic):String {
		if (summary == null)
			return "Dungeon summary is unavailable.";
		if (Reflect.field(summary, "mLeaving") == true)
			return "Already leaving this dungeon.";
		if (Reflect.field(summary, "mRevealState") != 12 || Reflect.field(summary, "mTownHeader") == null)
			return "Wait for the dungeon summary to finish.";
		var items:Dynamic = Reflect.field(summary, "mItemCount");
		if (items == null)
			return "Waiting for dungeon rewards.";
		if (items > 0)
			return "Keep, open or abandon your remaining crates before repeating.";
		if (chestsLeft(summary))
			return "Keep, open or abandon your remaining crates before repeating.";
		if (dialogsOpen(summary))
			return "Finish the open summary dialog before restarting.";
		return null;
	}

	/** A chest still in the run's report, as Auto Dungeon / Loot Manager checks before it restarts. */
	public static function chestsLeft(summary:Dynamic):Bool {
		var report:Dynamic = Reflect.field(summary, "mDungeonReport");
		var row:Dynamic = report == null ? null : report[0];
		if (row == null)
			return false;
		for (slot in 1...5) {
			var value:Dynamic = Reflect.field(row, "chest_type_" + slot);
			if (value != null && value != 0)
				return true;
		}
		return false;
	}

	public static function dialogsOpen(summary:Dynamic):Bool {
		for (name in [
			"mUIInventory",
			"mBoosterPopup",
			"mInfoPopup",
			"mTreasureFoundPopup",
			"mChestRevealPopUp",
			"mChestBuyKeysPopUp",
			"mStorageFullPopUp",
			"mChestTransactionFailedPopup",
			"mAbandonChestPopUp",
			"mDRFriendBlockPopup",
			"mDRReportPlayerPopup"
		])
			if (Reflect.field(summary, name) != null)
				return true;
		return false;
	}
}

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

/** Preserve authoritative player currency in the account cache used by new HUDs. */
class GoldCache {
	public static function sync(account:Dynamic, gold:UInt):Bool {
		if (account == null)
			return false;
		if (Reflect.field(account, "mBasicCurrency") == gold)
			return false;
		Reflect.setField(account, "mBasicCurrency", gold);
		return true;
	}
}

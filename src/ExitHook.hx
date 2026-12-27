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

/** Temporarily replaces only RunState's own exit handler, preserving other listeners. */
class ExitHook {
	var eventName:String;
	var component:EventComponent;
	var original:Dynamic;

	public function new(eventName:String = "CLIENT_EXIT_COMPLETE") {
		this.eventName = eventName;
	}

	public function arm(component:EventComponent, callback:Dynamic):Bool {
		if (this.component != null || component == null)
			return false;
		var listeners:Dynamic = Reflect.field(component, "mRegisteredListeners");
		if (listeners == null)
			return false;
		var previous:Dynamic = listeners.itemFor(eventName);
		if (!Reflect.isFunction(previous))
			return false;
		this.component = component;
		original = previous;
		component.removeListener(eventName);
		try {
			if (component.addListener(eventName, callback) == null)
				throw "exit listener could not be installed";
		} catch (error:Dynamic) {
			restore();
			throw error;
		}
		return true;
	}

	public function restore():Void {
		var previousComponent = component;
		var previous = original;
		component = null;
		original = null;
		if (previousComponent == null)
			return;
		var listeners:Dynamic = Reflect.field(previousComponent, "mRegisteredListeners");
		if (listeners == null)
			return;
		previousComponent.removeListener(eventName);
		if (previous != null)
			previousComponent.addListener(eventName, previous);
	}
}

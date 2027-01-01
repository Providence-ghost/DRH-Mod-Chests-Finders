package mods.chest_finder;

import brain.uI.UIButton;
import brain.utils.TextUtil;
import gameMasterDictionary.GMMapNode;
import mods.api.Context;
import openfl.display.DisplayObject;
import openfl.display.DisplayObjectContainer;
import openfl.display.MovieClip;
import openfl.text.TextField;
import town.MapTownSubState;
import uI.map.UIMapBattlePopup;

/** A second copy of the game's Battle button, labelled Find Chests, inside the dungeon's popup. */
@:privateAccess
class FindButton {
	static inline final SWF = "Resources/Art2D/UI/db_UI_screens.swf";

	static inline final SYMBOL = "battle_popup_consumables";

	/** Its size next to Battle's, and how far it sits below Battle's top, as a share of its height. */
	static inline final SCALE = 0.85;

	static inline final DROP = 0.16;

	var context:Context;

	var options:Options;

	var searcher:Searcher;

	var map:Null<MapTownSubState>;

	/** The popup clip the button is in, or is being made for. */
	var host:Dynamic;

	var clip:Null<MovieClip>;

	var button:Null<UIButton>;

	/** The warning before a two-chest search on a dungeon of several floors. */
	var confirm:Confirm;

	public function new(context:Context, options:Options, searcher:Searcher) {
		this.context = context;
		this.options = options;
		this.searcher = searcher;
		confirm = new Confirm(context);
	}

	public function mapEntered(state:MapTownSubState):Void {
		map = state;
	}

	public function mapExited():Void {
		map = null;
		remove();
	}

	/** The open map's ordinary popup; the infinite dungeons have their own, left alone. */
	function popup():Null<UIMapBattlePopup> {
		if (map == null || map.mWorldMap == null)
			return null;
		return map.mWorldMap.mRegularBattlePopup;
	}

	/** The popup is built once its file is loaded and rebuilt at times: looked at a few times a second. */
	public function tick():Void {
		var current:Null<UIMapBattlePopup> = popup();
		var panel:Dynamic = current == null ? null : current.mPopup;
		if (panel == null || current.mBattleButton == null) {
			remove();
			return;
		}
		if (panel != host) {
			remove();
			host = panel;
			make(current, panel);
		}
		if (clip != null) {
			var node:GMMapNode = current.mCurrentDungeon;
			clip.visible = node != null && map.mWorldMap.mapNodeOpen(node) && !searcher.busy && !fixedReward(node);
			// The question is about the dungeon it was asked on.
			if (confirm.open && node != asked)
				confirm.close();
		}
	}

	/** The last dungeon looked up, and whether its reward is fixed: it does not change. */
	var rewardNode:Null<GMMapNode>;

	var rewardFixed:Bool = false;

	function fixedReward(node:GMMapNode):Bool {
		if (node != rewardNode) {
			rewardNode = node;
			rewardFixed = searcher.fixedReward(node);
		}
		return rewardFixed;
	}

	function make(current:UIMapBattlePopup, panel:Dynamic):Void {
		context.art(SWF, SYMBOL, function(copy:Null<MovieClip>) {
			// The map may have closed while the file loaded.
			if (copy == null || host != panel || clip != null || popup() != current)
				return;
			var made = Std.downcast(copy.getChildByName("button_battle"), MovieClip);
			var original:DisplayObject = current.mBattleButton.root;
			var parent:DisplayObjectContainer = original.parent;
			if (made == null || parent == null) {
				context.log("the Battle button was not found");
				return;
			}
			made.scaleX = original.scaleX * SCALE;
			made.scaleY = original.scaleY * SCALE;
			parent.addChild(made);
			var target = original.getBounds(parent);
			var bounds = made.getBounds(parent);
			made.x += target.left - 4 - bounds.right;
			made.y += target.top + bounds.height * DROP - bounds.top;
			var label = find(made, "battle_text");
			if (label != null)
				label.mouseChildren = false;
			var created = new UIButton(context.core.facade, cast made);
			created.dontKillMyChildren = true;
			created.rollOverCursor = "POINT";
			created.releaseCallback = pressed;
			var text:Null<TextField> = label == null ? null : Std.downcast(label.getChildByName("battle_text"), TextField);
			if (text != null)
				TextUtil.setText(cast text, "FIND CHESTS");
			clip = made;
			button = created;
		});
	}

	static function find(parent:DisplayObjectContainer, name:String):Null<DisplayObjectContainer> {
		return Std.downcast(parent.getChildByName(name), DisplayObjectContainer);
	}

	/** The dungeon `confirm` asks about. */
	var asked:Null<GMMapNode>;

	/** The same checks as Battle's, then the search instead of one run. */
	function pressed():Void {
		var current = popup();
		var facade = context.core.facade;
		if (current == null || facade == null || searcher.busy || confirm.open)
			return;
		var node:GMMapNode = current.mCurrentDungeon;
		if (node == null || !map.mWorldMap.mapNodeOpen(node) || searcher.fixedReward(node))
			return;
		var account = facade.dbAccountInfo;
		var avatar = account.activeAvatarInfo;
		if (account.inventoryInfo.getEquipedItemsOnAvatar(avatar.id).length == 0) {
			facade.errorPopup("Warning", "Cannot enter dungeon with no weapons equipped.", "NO_WEAPONS_DUNGEON_ERROR_POPUP");
			return;
		}
		if (node.LevelRequirement > avatar.ogLevel || node.TrophyRequirement > account.trophies)
			return;
		if (searcher.tooSoon())
			return;
		var floors = searcher.floorsOf(node);
		if (floors > 1 && options.wanted().length > 1) {
			asked = node;
			confirm.ask("2 chests selected. This dungeon has " + floors
				+ " floors, so the search only checks floor 1 and stops when it finds one of your chests.", function() begin(current, node));
			return;
		}
		begin(current, node);
	}

	function begin(current:UIMapBattlePopup, node:GMMapNode):Void {
		current.removeNavigationLayer();
		searcher.start(node);
	}

	function remove():Void {
		confirm.close();
		if (button != null) {
			try {
				button.destroy();
			} catch (e:Dynamic) {
				context.log("button: " + Std.string(e));
			}
			button = null;
		}
		if (clip != null) {
			if (clip.parent != null)
				clip.parent.removeChild(clip);
			clip = null;
		}
		host = null;
	}
}

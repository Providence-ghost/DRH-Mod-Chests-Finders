package mods.chests_finders;

import mods.api.Context;
import openfl.display.Sprite;
import openfl.events.MouseEvent;
import openfl.text.TextField;
import openfl.text.TextFormat;
import openfl.text.TextFormatAlign;

/** A question in the middle of the screen with ACCEPT and CANCEL; it keeps clicks from the map behind. */
class Confirm {
	static inline final WIDTH = 760;

	static inline final HEIGHT = 300;

	var context:Context;

	var root:Sprite;

	var shade:Sprite;

	var panel:Sprite;

	var text:TextField;

	var accepted:Null<Void->Void>;

	public var open(get, never):Bool;

	public function new(context:Context) {
		this.context = context;
		root = new Sprite();
		shade = new Sprite();
		root.addChild(shade);
		panel = new Sprite();
		panel.graphics.beginFill(0x1a0d06, 0.97);
		panel.graphics.drawRoundRect(0, 0, WIDTH, HEIGHT, 24, 24);
		panel.graphics.endFill();
		root.addChild(panel);
		text = field(30, WIDTH - 60, 160);
		text.x = 30;
		text.y = 30;
		panel.addChild(text);
		var yes = button("ACCEPT", 0x2e7d32, function() {
			var run = accepted;
			close();
			if (run != null)
				run();
		});
		yes.x = 110;
		yes.y = HEIGHT - 90;
		panel.addChild(yes);
		var no = button("CANCEL", 0xa00000, close);
		no.x = WIDTH - 110 - 220;
		no.y = HEIGHT - 90;
		panel.addChild(no);
		root.visible = false;
		context.overlay.addChild(root);
	}

	function get_open():Bool {
		return root.visible;
	}

	static function field(size:Int, width:Float, height:Float):TextField {
		var result = new TextField();
		var format = new TextFormat("_sans", size, 0xffffff, true);
		format.align = TextFormatAlign.CENTER;
		result.defaultTextFormat = format;
		result.width = width;
		result.height = height;
		result.multiline = true;
		result.wordWrap = true;
		result.selectable = false;
		result.mouseEnabled = false;
		return result;
	}

	static function button(label:String, color:Int, run:Void->Void):Sprite {
		var result = new Sprite();
		result.graphics.beginFill(color);
		result.graphics.drawRoundRect(0, 0, 220, 64, 14, 14);
		result.graphics.endFill();
		var caption = field(28, 220, 44);
		caption.y = 14;
		caption.text = label;
		result.addChild(caption);
		result.buttonMode = true;
		result.mouseChildren = false;
		result.addEventListener(MouseEvent.CLICK, function(_) run());
		return result;
	}

	public function ask(message:String, onAccept:Void->Void):Void {
		accepted = onAccept;
		text.text = message;
		shade.graphics.clear();
		shade.graphics.beginFill(0x000000, 0.55);
		shade.graphics.drawRect(0, 0, context.viewWidth, context.viewHeight);
		shade.graphics.endFill();
		panel.x = (context.viewWidth - WIDTH) / 2;
		panel.y = (context.viewHeight - HEIGHT) / 2;
		root.visible = true;
	}

	public function close():Void {
		accepted = null;
		root.visible = false;
	}
}

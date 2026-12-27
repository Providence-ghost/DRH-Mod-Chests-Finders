package mods.chests_finders;

import mods.api.Context;
import openfl.display.Sprite;
import openfl.events.MouseEvent;
import openfl.text.TextField;
import openfl.text.TextFormat;
import openfl.text.TextFormatAlign;

/** The status line, at the top of the screen unless asked at the bottom, with its STOP button. */
class Banner {
	static inline final WIDTH = 900;

	static inline final HEIGHT = 110;

	/** Space left under a message shown at the bottom. */
	static inline final BOTTOM_MARGIN = 160;

	var context:Context;

	var root:Sprite;

	var text:TextField;

	var stopButton:Sprite;

	/** When the banner hides by itself, 0 for never. */
	var until:Float = 0;

	/** The message in `text`, so that it is only laid out again when it changes. */
	var shown:String = "";

	public function new(context:Context, onStop:Void->Void) {
		this.context = context;
		root = new Sprite();
		root.graphics.beginFill(0x1a0d06, 0.88);
		root.graphics.drawRoundRect(0, 0, WIDTH, HEIGHT, 18, 18);
		root.graphics.endFill();
		text = field(24, WIDTH - 200, HEIGHT - 16);
		text.x = 16;
		text.y = 8;
		root.addChild(text);
		stopButton = new Sprite();
		stopButton.graphics.beginFill(0xa00000);
		stopButton.graphics.drawRoundRect(0, 0, 150, 60, 14, 14);
		stopButton.graphics.endFill();
		var caption = field(28, 150, 44);
		caption.y = 12;
		caption.text = "STOP";
		stopButton.addChild(caption);
		stopButton.x = WIDTH - 166;
		stopButton.y = (HEIGHT - 60) / 2;
		stopButton.buttonMode = true;
		stopButton.mouseChildren = false;
		stopButton.addEventListener(MouseEvent.CLICK, function(_) onStop());
		root.addChild(stopButton);
		root.visible = false;
		context.overlay.addChild(root);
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

	/** Shows a message; `seconds` at 0 keeps it until the next one. */
	public function show(message:String, canStop:Bool, seconds:Float = 0, bottom:Bool = false):Void {
		if (message != shown) {
			shown = message;
			text.text = message;
		}
		stopButton.visible = canStop;
		root.x = (context.viewWidth - WIDTH) / 2;
		root.y = bottom ? context.viewHeight - HEIGHT - BOTTOM_MARGIN : 150;
		// At the bottom it must not take clicks meant for the game under it.
		root.mouseEnabled = !bottom;
		root.visible = true;
		until = seconds > 0 ? haxe.Timer.stamp() + seconds : 0;
	}

	public function hide():Void {
		root.visible = false;
		until = 0;
	}

	public function tick():Void {
		if (until > 0 && haxe.Timer.stamp() >= until)
			hide();
	}
}

package options;

import flixel.FlxG;
import flixel.FlxSprite;
import flixel.text.FlxText;
import flixel.util.FlxColor;
import flixel.graphics.FlxGraphic;
import flixel.input.keyboard.FlxKey;
import openfl.display.BitmapData;
import openfl.geom.Point;
import openfl.geom.Rectangle;

using StringTools;

//Options > Saw Colors
//Recolors every part of the saw separately. The saw is built piece by piece from the Animate spritemap (see SawAtlas),
//so every part is exact. Colors are saved in ClientPrefs.sawColors (part name => hex) and PlayState uses SawAtlas.buildFrames().
class SawColorSubState extends MusicBeatSubstate
{
	//---------------- Menu ----------------

	static inline var BOX_X:Int = 40;
	static inline var BOX_Y:Int = 100;
	static inline var BOX_W:Int = 1200;
	static inline var BOX_H:Int = 270;
	static inline var LIST_X:Int = 50;
	static inline var LIST_Y:Int = 410;
	static inline var ROW_H:Int = 25;
	static inline var WHEEL_X:Int = 400;
	static inline var WHEEL_Y:Int = 410;
	static inline var WHEEL_SIZE:Int = 210;
	static inline var SLIDER_X:Int = 628;
	static inline var SLIDER_Y:Int = 410;
	static inline var SLIDER_W:Int = 24;
	static inline var SLIDER_H:Int = 210;
	static inline var RIGHT_X:Int = 700;
	static inline var FRAME_TIME:Float = 1 / 24;
	static inline var HOLD_TIME:Float = 0.4;

	var mode:Int = 0; //0 Prepare, 1 Fire
	var cursor:Int = 0;
	var selected:Array<Int> = [];
	var table:Array<Int> = [];

	var hue:Float = 0;
	var sat:Float = 0.8;
	var bri:Float = 1;

	//Part list (10 rows max)
	var rowOuter:Array<FlxSprite> = [];
	var rowInner:Array<FlxSprite> = [];
	var rowSwatch:Array<FlxSprite> = [];
	var rowText:Array<FlxText> = [];
	var cursorText:FlxText;

	var tabPrepare:FlxText;
	var tabFire:FlxText;
	var tabLine:FlxSprite;

	var wheelCursor:FlxSprite;
	var sliderBmp:BitmapData;
	var sliderCursor:FlxSprite;
	var swatch:FlxSprite;
	var hexBox:FlxSprite;
	var hexText:FlxText;
	var resetSelText:FlxText;
	var resetAllText:FlxText;
	var selectionText:FlxText;

	//Animated preview: [0] Prepare, [1] Fire
	var srcBmp:BitmapData;
	var pieces:Map<String, BitmapData> = new Map<String, BitmapData>();
	var animStart:Array<Int> = [SawAtlas.FIRE_COUNT, 0];
	var animCount:Array<Int> = [SawAtlas.PREPARE_COUNT, SawAtlas.FIRE_COUNT];
	var canvas:Array<BitmapData> = [null, null];
	var canvasSpr:Array<FlxSprite> = [null, null];
	var unionX:Array<Int> = [0, 0];
	var unionY:Array<Int> = [0, 0];
	var animFrame:Int = 0;
	var animTimer:Float = 0;

	var dragging:Int = 0; //0 none, 1 wheel, 2 brightness
	var editing:Bool = false;
	var editBuffer:String = '';
	var oldMouseVisible:Bool = false;
	var savedMuteKeys:Array<FlxKey>;
	var savedVolUpKeys:Array<FlxKey>;
	var savedVolDownKeys:Array<FlxKey>;

	public function new()
	{
		super();

		if(ClientPrefs.sawColors == null) ClientPrefs.sawColors = new Map<String, String>();
		table = SawAtlas.colorTable();

		var bg:FlxSprite = new FlxSprite().loadGraphic(Paths.image('menuDesat'));
		bg.color = 0xFFea71fd;
		bg.screenCenter();
		bg.antialiasing = ClientPrefs.globalAntialiasing;
		addSpr(bg);

		addSpr(makeText(LIST_X, 24, "SAW COLORS", 40));

		//Prepare / Fire tabs
		tabPrepare = makeText(LIST_X + 330, 32, "PREPARE", 30);
		addSpr(tabPrepare);
		tabFire = makeText(LIST_X + 530, 32, "FIRE", 30);
		addSpr(tabFire);
		tabLine = new FlxSprite(LIST_X + 330, 68).makeGraphic(10, 3, FlxColor.WHITE, true);
		addSpr(tabLine);

		//Preview box
		var box:FlxSprite = new FlxSprite(BOX_X, BOX_Y).makeGraphic(BOX_W, BOX_H, FlxColor.BLACK, true);
		box.alpha = 0.55;
		addSpr(box);
		loadAnimations();

		//Part list
		addSpr(makeText(LIST_X, 380, "PARTS", 24));
		for (i in 0...10)
		{
			var y:Float = LIST_Y + i * ROW_H;
			var outer:FlxSprite = new FlxSprite(LIST_X + 14, y + 3).makeGraphic(18, 18, FlxColor.WHITE, true);
			var inner:FlxSprite = new FlxSprite(LIST_X + 17, y + 6).makeGraphic(12, 12, FlxColor.BLACK, true);
			var sw:FlxSprite = new FlxSprite(LIST_X + 40, y + 2).makeGraphic(20, 20, FlxColor.WHITE, true);
			var txt:FlxText = makeText(LIST_X + 70, y, "", 22);
			addSpr(outer);
			addSpr(inner);
			addSpr(sw);
			addSpr(txt);
			rowOuter.push(outer);
			rowInner.push(inner);
			rowSwatch.push(sw);
			rowText.push(txt);
		}
		cursorText = makeText(LIST_X - 12, LIST_Y, ">", 22);
		addSpr(cursorText);

		//Wheel (hue around, saturation towards the edge)
		var wheelBmp:BitmapData = new BitmapData(WHEEL_SIZE, WHEEL_SIZE, true, 0);
		var radius:Float = WHEEL_SIZE / 2;
		for (y in 0...WHEEL_SIZE)
		{
			for (x in 0...WHEEL_SIZE)
			{
				var dx:Float = x - radius + 0.5;
				var dy:Float = y - radius + 0.5;
				var dist:Float = Math.sqrt(dx * dx + dy * dy);
				if(dist > radius) continue;
				var h:Float = (Math.atan2(dy, dx) * 180 / Math.PI + 360) % 360;
				wheelBmp.setPixel32(x, y, FlxColor.fromHSB(h, dist / radius, 1));
			}
		}
		var wheel:FlxSprite = new FlxSprite(WHEEL_X, WHEEL_Y).loadGraphic(FlxGraphic.fromBitmapData(wheelBmp, false, null, false));
		wheel.antialiasing = ClientPrefs.globalAntialiasing;
		addSpr(wheel);

		wheelCursor = new FlxSprite().makeGraphic(16, 16, FlxColor.BLACK, true);
		wheelCursor.pixels.fillRect(new Rectangle(3, 3, 10, 10), FlxColor.WHITE);
		addSpr(wheelCursor);

		//Brightness bar
		addSpr(new FlxSprite(SLIDER_X - 3, SLIDER_Y - 3).makeGraphic(SLIDER_W + 6, SLIDER_H + 6, FlxColor.WHITE, true));
		sliderBmp = new BitmapData(SLIDER_W, SLIDER_H, true, 0xFF000000);
		addSpr(new FlxSprite(SLIDER_X, SLIDER_Y).loadGraphic(FlxGraphic.fromBitmapData(sliderBmp, false, null, false)));
		sliderCursor = new FlxSprite(SLIDER_X - 8).makeGraphic(SLIDER_W + 16, 8, FlxColor.WHITE, true);
		sliderCursor.pixels.fillRect(new Rectangle(2, 2, SLIDER_W + 12, 4), FlxColor.BLACK);
		addSpr(sliderCursor);

		//Color + hex
		addSpr(makeText(RIGHT_X, 420, "HEX", 26));
		swatch = new FlxSprite(RIGHT_X + 66, 414).makeGraphic(38, 38, FlxColor.WHITE, true);
		addSpr(swatch);
		hexBox = new FlxSprite(RIGHT_X + 116, 410).makeGraphic(220, 46, 0xFF2A2A2A, true);
		addSpr(hexBox);
		hexText = makeText(RIGHT_X + 128, 417, "", 30);
		addSpr(hexText);

		resetSelText = makeText(RIGHT_X, 478, "RESET PARTS  (R)", 24);
		addSpr(resetSelText);
		resetAllText = makeText(RIGHT_X, 514, "RESET ALL  (CTRL+R)", 24);
		addSpr(resetAllText);

		selectionText = new FlxText(RIGHT_X, 560, 540, "", 20);
		selectionText.setFormat(Paths.font("vcr.ttf"), 20, FlxColor.WHITE, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		addSpr(selectionText);

		var hint:FlxText = makeText(LIST_X, FlxG.height - 46, "UP/DOWN: part   CTRL+CLICK or CTRL+ARROWS and SPACE: select several   CTRL+A: all   TAB: Prepare/Fire\nLEFT/RIGHT: hue   SHIFT+UP/DOWN: brightness   ENTER: type hex   ESC: save and exit", 16);
		hint.alpha = 0.8;
		addSpr(hint);

		oldMouseVisible = FlxG.mouse.visible;
		FlxG.mouse.visible = true;

		setMode(0);
	}

	function makeText(x:Float, y:Float, text:String, size:Int):FlxText
	{
		var txt:FlxText = new FlxText(x, y, 0, text, size);
		txt.setFormat(Paths.font("vcr.ttf"), size, FlxColor.WHITE, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		return txt;
	}

	function addSpr(spr:FlxSprite):Void
	{
		spr.scrollFactor.set();
		add(spr);
	}

	//Builds a canvas big enough for the whole Prepare / Fire animation
	function loadAnimations():Void
	{
		try
		{
			srcBmp = SawAtlas.loadSpritemap();
			if(srcBmp == null) return;
			pieces = SawAtlas.makePieces(srcBmp, table);

			for (m in 0...2)
			{
				var minX:Int = 99999;
				var minY:Int = 99999;
				var maxX:Int = -99999;
				var maxY:Int = -99999;
				for (k in 0...animCount[m])
				{
					var r:Array<Int> = SawAtlas.frameRect(animStart[m] + k);
					if(r[4] < minX) minX = r[4];
					if(r[5] < minY) minY = r[5];
					if(r[4] + r[2] > maxX) maxX = r[4] + r[2];
					if(r[5] + r[3] > maxY) maxY = r[5] + r[3];
				}
				unionX[m] = minX;
				unionY[m] = minY;
				var w:Int = maxX - minX;
				var h:Int = maxY - minY;

				canvas[m] = new BitmapData(w, h, true, 0);
				var spr:FlxSprite = new FlxSprite().loadGraphic(FlxGraphic.fromBitmapData(canvas[m], false, null, false));
				var scale:Float = Math.min((BOX_W - 30) / w, (BOX_H - 30) / h);
				spr.setGraphicSize(Std.int(w * scale));
				spr.updateHitbox();
				spr.x = BOX_X + (BOX_W - spr.width) / 2;
				spr.y = BOX_Y + (BOX_H - spr.height) / 2;
				spr.antialiasing = ClientPrefs.globalAntialiasing;
				addSpr(spr);
				canvasSpr[m] = spr;
			}
		}
		catch(e:Dynamic)
		{
			trace('Saw colors preview error: ' + e);
		}
	}

	//Draws the current animation frame (with the current colors) into the canvas
	function drawFrame():Void
	{
		var cv:BitmapData = canvas[mode];
		if(cv == null || srcBmp == null) return;
		if(animFrame >= animCount[mode]) animFrame = 0;

		var index:Int = animStart[mode] + animFrame;
		var r:Array<Int> = SawAtlas.frameRect(index);
		cv.fillRect(cv.rect, 0);
		try
		{
			SawAtlas.drawFrame(index, cv, r[4] - unionX[mode], r[5] - unionY[mode], pieces);
		}
		catch(e:Dynamic) {}
	}

	//Recolors the pieces after a color change
	function rebuildPieces():Void
	{
		if(srcBmp == null) return;
		for (bmp in pieces) bmp.dispose();
		pieces = SawAtlas.makePieces(srcBmp, table);
	}

	//Loops the whole animation of the current tab
	function updateAnimation(elapsed:Float):Void
	{
		var count:Int = animCount[mode];
		if(count == 0) return;
		animTimer += elapsed;
		var changed:Bool = false;
		while(true)
		{
			var wait:Float = (animFrame >= count - 1) ? HOLD_TIME : FRAME_TIME;
			if(animTimer < wait) break;
			animTimer -= wait;
			animFrame++;
			if(animFrame >= count) animFrame = 0;
			changed = true;
		}
		if(changed) drawFrame();
	}

	function listParts():Array<Int>
	{
		return (mode == 0) ? SawAtlas.PREPARE_PARTS : SawAtlas.FIRE_PARTS;
	}

	function partHex(id:Int):String
	{
		var name:String = SawAtlas.PART_NAMES[id];
		if(!ClientPrefs.sawColors.exists(name)) return '';
		var hex:String = ClientPrefs.sawColors.get(name);
		if(SawAtlas.hexToRGB(hex) < 0) return '';
		return hex;
	}

	//Moves the wheel to the part's color (if it has one)
	function loadWheelFrom(id:Int):Void
	{
		var rgb:Int = SawAtlas.hexToRGB(partHex(id));
		if(rgb < 0) return;
		var c:FlxColor = FlxColor.fromInt(0xFF000000 | rgb);
		hue = c.hue;
		sat = c.saturation;
		bri = c.brightness;
	}

	function setMode(newMode:Int):Void
	{
		mode = newMode;
		var list:Array<Int> = listParts();
		if(cursor >= list.length) cursor = list.length - 1;
		if(cursor < 0) cursor = 0;

		//Drop selected parts that don't exist in this tab
		var keep:Array<Int> = [];
		for (id in selected) if(list.indexOf(id) >= 0) keep.push(id);
		selected = keep;
		if(selected.length == 0) selected.push(list[cursor]);
		else cursor = list.indexOf(selected[0]);
		loadWheelFrom(selected[0]);

		for (i in 0...canvasSpr.length)
			if(canvasSpr[i] != null) canvasSpr[i].visible = (i == mode);

		var active:FlxText = (mode == 0) ? tabPrepare : tabFire;
		tabPrepare.alpha = (mode == 0) ? 1 : 0.4;
		tabFire.alpha = (mode == 1) ? 1 : 0.4;
		tabLine.x = active.x;
		tabLine.setGraphicSize(Std.int(active.width), 3);
		tabLine.updateHitbox();

		animFrame = 0;
		animTimer = 0;
		refresh();
	}

	function selectOnly(index:Int):Void
	{
		var list:Array<Int> = listParts();
		cursor = index;
		selected = [list[index]];
		loadWheelFrom(list[index]);
		refresh();
	}

	function toggleSelect(index:Int):Void
	{
		var list:Array<Int> = listParts();
		var id:Int = list[index];
		cursor = index;
		if(selected.indexOf(id) >= 0)
		{
			if(selected.length > 1) selected.remove(id);
		}
		else
		{
			selected.push(id);
			loadWheelFrom(id);
		}
		refresh();
	}

	function selectAll():Void
	{
		selected = listParts().copy();
		refresh();
	}

	function moveCursor(change:Int, keepSelection:Bool):Void
	{
		var list:Array<Int> = listParts();
		var next:Int = cursor + change;
		if(next < 0) next = list.length - 1;
		if(next >= list.length) next = 0;
		FlxG.sound.play(Paths.sound('scrollMenu'), 0.4);
		if(keepSelection)
		{
			cursor = next;
			refresh();
		}
		else selectOnly(next);
	}

	//Wheel / brightness / hue changed: applies to every selected part
	function colorChanged():Void
	{
		var hex:String = AlertColorSubState.toHex(FlxColor.fromHSB(hue, sat, bri));
		for (id in selected) ClientPrefs.sawColors.set(SawAtlas.PART_NAMES[id], hex);
		refresh();
	}

	function resetSelected():Void
	{
		for (id in selected) ClientPrefs.sawColors.remove(SawAtlas.PART_NAMES[id]);
		FlxG.sound.play(Paths.sound('cancelMenu'), 0.5);
		refresh();
	}

	function resetAll():Void
	{
		ClientPrefs.sawColors = new Map<String, String>();
		FlxG.sound.play(Paths.sound('cancelMenu'), 0.5);
		refresh();
	}

	function refresh():Void
	{
		var list:Array<Int> = listParts();
		table = SawAtlas.colorTable();
		rebuildPieces();

		//List
		for (i in 0...rowText.length)
		{
			var show:Bool = i < list.length;
			rowOuter[i].visible = show;
			rowSwatch[i].visible = show;
			rowText[i].visible = show;
			rowInner[i].visible = show;
			if(!show) continue;

			var id:Int = list[i];
			var isSel:Bool = selected.indexOf(id) >= 0;
			rowInner[i].visible = !isSel; //Filled white box = selected
			rowText[i].text = SawAtlas.PART_NAMES[id];
			rowText[i].alpha = isSel ? 1 : 0.6;
			var rgb:Int = SawAtlas.hexToRGB(partHex(id));
			rowSwatch[i].color = (rgb >= 0) ? (0xFF000000 | rgb) : 0xFF777777;
			rowSwatch[i].alpha = (rgb >= 0) ? 1 : 0.5;
		}
		cursorText.y = LIST_Y + cursor * ROW_H;

		//Wheel and brightness
		var radius:Float = WHEEL_SIZE / 2;
		var ang:Float = hue * Math.PI / 180;
		wheelCursor.x = WHEEL_X + radius + Math.cos(ang) * sat * radius - wheelCursor.width / 2;
		wheelCursor.y = WHEEL_Y + radius + Math.sin(ang) * sat * radius - wheelCursor.height / 2;
		for (y in 0...SLIDER_H)
			sliderBmp.fillRect(new Rectangle(0, y, SLIDER_W, 1), FlxColor.fromHSB(hue, sat, 1 - (y / (SLIDER_H - 1))));
		sliderCursor.y = SLIDER_Y + (1 - bri) * SLIDER_H - sliderCursor.height / 2;

		//Hex of the selection
		var firstHex:String = partHex(selected[0]);
		var mixed:Bool = false;
		for (id in selected) if(partHex(id) != firstHex) mixed = true;
		if(mixed)
		{
			hexText.text = "MIXED";
			swatch.color = 0xFF777777;
		}
		else if(firstHex == '')
		{
			hexText.text = "ORIGINAL";
			swatch.color = 0xFF777777;
		}
		else
		{
			hexText.text = firstHex;
			swatch.color = 0xFF000000 | SawAtlas.hexToRGB(firstHex);
		}

		var names:Array<String> = [];
		for (id in selected) names.push(SawAtlas.PART_NAMES[id]);
		selectionText.text = "SELECTED: " + names.join(', ');

		drawFrame();
	}

	function inRect(spr:FlxSprite, mx:Float, my:Float):Bool
	{
		return mx >= spr.x && mx <= spr.x + spr.width && my >= spr.y && my <= spr.y + spr.height;
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);

		updateAnimation(elapsed);

		if(editing)
		{
			updateEditing();
			return;
		}

		var ctrl:Bool = FlxG.keys.pressed.CONTROL;
		var shift:Bool = FlxG.keys.pressed.SHIFT;
		var list:Array<Int> = listParts();

		//---- Mouse ----
		var mx:Float = FlxG.mouse.screenX;
		var my:Float = FlxG.mouse.screenY;
		var radius:Float = WHEEL_SIZE / 2;
		var dx:Float = mx - (WHEEL_X + radius);
		var dy:Float = my - (WHEEL_Y + radius);

		if(FlxG.mouse.justPressed)
		{
			if(Math.sqrt(dx * dx + dy * dy) <= radius) dragging = 1;
			else if(mx >= SLIDER_X - 8 && mx <= SLIDER_X + SLIDER_W + 8 && my >= SLIDER_Y && my <= SLIDER_Y + SLIDER_H) dragging = 2;
			else if(inRect(hexBox, mx, my)) startEditing();
			else if(inRect(resetSelText, mx, my)) resetSelected();
			else if(inRect(resetAllText, mx, my)) resetAll();
			else if(inRect(tabPrepare, mx, my)) { if(mode != 0) setMode(0); }
			else if(inRect(tabFire, mx, my)) { if(mode != 1) setMode(1); }
			else if(mx >= LIST_X - 20 && mx <= LIST_X + 300 && my >= LIST_Y)
			{
				var index:Int = Std.int((my - LIST_Y) / ROW_H);
				if(index >= 0 && index < list.length)
				{
					if(ctrl) toggleSelect(index);
					else selectOnly(index);
				}
			}
		}
		if(!FlxG.mouse.pressed) dragging = 0;

		if(dragging == 1)
		{
			sat = Math.min(1, Math.sqrt(dx * dx + dy * dy) / radius);
			hue = (Math.atan2(dy, dx) * 180 / Math.PI + 360) % 360;
			colorChanged();
		}
		else if(dragging == 2)
		{
			bri = 1 - Math.max(0, Math.min(1, (my - SLIDER_Y) / SLIDER_H));
			colorChanged();
		}

		//---- Keyboard ----
		var changed:Bool = false;
		if(shift)
		{
			if(FlxG.keys.pressed.UP) { bri = Math.min(1, bri + 0.6 * elapsed); changed = true; }
			if(FlxG.keys.pressed.DOWN) { bri = Math.max(0, bri - 0.6 * elapsed); changed = true; }
		}
		else
		{
			if(FlxG.keys.justPressed.UP) moveCursor(-1, ctrl);
			if(FlxG.keys.justPressed.DOWN) moveCursor(1, ctrl);
		}
		if(FlxG.keys.pressed.LEFT) { hue = (hue - 90 * elapsed + 360) % 360; changed = true; }
		if(FlxG.keys.pressed.RIGHT) { hue = (hue + 90 * elapsed) % 360; changed = true; }
		if(changed) colorChanged();

		if(FlxG.keys.justPressed.SPACE) toggleSelect(cursor);
		else if(ctrl && FlxG.keys.justPressed.A) selectAll();
		else if(FlxG.keys.justPressed.TAB) setMode(mode == 0 ? 1 : 0);
		else if(FlxG.keys.justPressed.ENTER) startEditing();
		else if(FlxG.keys.justPressed.R)
		{
			if(ctrl) resetAll();
			else resetSelected();
		}
		else if(FlxG.keys.justPressed.ESCAPE || FlxG.keys.justPressed.BACKSPACE) exitMenu();
	}

	//---- Typing a hex code ----
	function startEditing():Void
	{
		editing = true;
		editBuffer = '';
		//Disable the volume keys while typing (0, + and - change the volume)
		savedMuteKeys = FlxG.sound.muteKeys;
		savedVolUpKeys = FlxG.sound.volumeUpKeys;
		savedVolDownKeys = FlxG.sound.volumeDownKeys;
		FlxG.sound.muteKeys = [];
		FlxG.sound.volumeUpKeys = [];
		FlxG.sound.volumeDownKeys = [];
		hexBox.color = 0xFFB44DFF;
		hexText.text = '#_';
	}

	function stopEditing():Void
	{
		editing = false;
		FlxG.sound.muteKeys = savedMuteKeys;
		FlxG.sound.volumeUpKeys = savedVolUpKeys;
		FlxG.sound.volumeDownKeys = savedVolDownKeys;
		hexBox.color = FlxColor.WHITE;
		refresh();
	}

	function updateEditing():Void
	{
		var key:Int = FlxG.keys.firstJustPressed();
		if(key == -1) return;

		if(key == 13) //ENTER
		{
			var rgb:Int = SawAtlas.hexToRGB(editBuffer);
			if(rgb >= 0)
			{
				var c:FlxColor = FlxColor.fromInt(0xFF000000 | rgb);
				hue = c.hue;
				sat = c.saturation;
				bri = c.brightness;
				var hex:String = AlertColorSubState.toHex(c);
				for (id in selected) ClientPrefs.sawColors.set(SawAtlas.PART_NAMES[id], hex);
				FlxG.sound.play(Paths.sound('confirmMenu'), 0.5);
			}
			stopEditing();
			return;
		}
		if(key == 27) //ESC: cancel
		{
			stopEditing();
			return;
		}

		if(key == 8) //BACKSPACE
		{
			if(editBuffer.length > 0) editBuffer = editBuffer.substr(0, editBuffer.length - 1);
		}
		else if(editBuffer.length < 6)
		{
			var ch:String = '';
			if(key >= 48 && key <= 57) ch = String.fromCharCode(key);			//0-9
			else if(key >= 96 && key <= 105) ch = String.fromCharCode(key - 48);	//Numpad 0-9
			else if(key >= 65 && key <= 70) ch = String.fromCharCode(key);		//A-F
			editBuffer += ch;
		}
		hexText.text = '#' + editBuffer + '_';
	}

	function exitMenu():Void
	{
		if(editing) stopEditing();
		ClientPrefs.saveSettings();
		FlxG.mouse.visible = oldMouseVisible;
		FlxG.sound.play(Paths.sound('cancelMenu'), 0.6);
		close();
	}
}

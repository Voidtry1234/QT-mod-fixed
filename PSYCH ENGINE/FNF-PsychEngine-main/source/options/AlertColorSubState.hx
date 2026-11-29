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

//Options > Alerts Color
//Ruleta de colores + brillo + codigo hex para cada alerta (single, double, triple, quad, quintuple, sextuple) o todas a la vez.
//Los colores se guardan en ClientPrefs.alertColors y PlayState los aplica a attack_alert_NEW con applyToSprite().
class AlertColorSubState extends MusicBeatSubstate
{
	//---------------- Funciones que tambien usa PlayState ----------------

	public static var TYPES:Array<String> = ['single', 'double', 'triple', 'quad', 'quintuple', 'sextuple'];
	static var TYPE_LABELS:Array<String> = ['SINGLE', 'DOUBLE', 'TRIPLE', 'QUAD', 'QUINTUPLE', 'SEXTUPLE'];
	public static inline var ALERT_IMAGE:String = 'hazard/qt-port/attack_alert_NEW';

	//Copia original (sin recolorear) de cada imagen de alerta, para poder recolorear varias veces sin perder el original
	static var originals:Map<String, BitmapData> = new Map<String, BitmapData>();

	public static function parseHex(hex:String):Null<FlxColor>
	{
		var rgb:Int = hexToRGB(hex);
		if(rgb < 0) return null;
		return FlxColor.fromInt(0xFF000000 | rgb);
	}

	//'#RRGGBB' -> 0xRRGGBB  (-1 si no es valido)
	public static function hexToRGB(hex:String):Int
	{
		if(hex == null) return -1;
		hex = hex.trim().replace('#', '').toUpperCase();
		if(hex.length != 6) return -1;
		var value:Int = 0;
		for (i in 0...6)
		{
			var d:Int = '0123456789ABCDEF'.indexOf(hex.charAt(i));
			if(d < 0) return -1;
			value = value * 16 + d;
		}
		return value;
	}

	public static function toHex(c:FlxColor):String
	{
		return '#' + StringTools.hex(c.red, 2) + StringTools.hex(c.green, 2) + StringTools.hex(c.blue, 2);
	}

	//Hex guardado de un tipo de alerta ('' = original)
	public static function typeHex(type:String):String
	{
		if(ClientPrefs.alertColors != null && ClientPrefs.alertColors.exists(type))
		{
			var hex:String = ClientPrefs.alertColors.get(type);
			if(hexToRGB(hex) >= 0) return hex;
			return '';
		}
		//Color viejo (antes habia un solo color para todas)
		if(hexToRGB(ClientPrefs.alertColorHex) >= 0) return ClientPrefs.alertColorHex;
		return '';
	}

	//'kb_attack_animation_alert-quintuple0003' -> 'quintuple'
	public static function typeOfFrame(name:String):String
	{
		if(name == null) return null;
		var n:String = name.toLowerCase();
		if(n.indexOf('alert-sext') >= 0) return 'sextuple';
		if(n.indexOf('alert-quint') >= 0) return 'quintuple';
		if(n.indexOf('alert-quad') >= 0) return 'quad';
		if(n.indexOf('alert-triple') >= 0) return 'triple';
		if(n.indexOf('alert-double') >= 0) return 'double';
		if(n.indexOf('alert-single') >= 0) return 'single';
		return null;
	}

	//Cambia el tono de las partes de color (lo rojo) y mantiene sombras, brillos y bordes negros/grises
	public static function recolorRect(bmp:BitmapData, rx:Int, ry:Int, rw:Int, rh:Int, target:FlxColor):Void
	{
		var th:Float = target.hue;
		var ts:Float = target.saturation;
		var tv:Float = target.brightness;

		if(rx < 0) { rw += rx; rx = 0; }
		if(ry < 0) { rh += ry; ry = 0; }
		if(rx + rw > bmp.width) rw = bmp.width - rx;
		if(ry + rh > bmp.height) rh = bmp.height - ry;
		if(rw <= 0 || rh <= 0) return;

		bmp.lock();
		for (y in ry...(ry + rh))
		{
			for (x in rx...(rx + rw))
			{
				var p:Int = bmp.getPixel32(x, y);
				var a:Int = (p >> 24) & 0xFF;
				if(a == 0) continue;

				var r:Int = (p >> 16) & 0xFF;
				var g:Int = (p >> 8) & 0xFF;
				var b:Int = p & 0xFF;
				var max:Int = r > g ? r : g;
				if(b > max) max = b;
				var min:Int = r < g ? r : g;
				if(b < min) min = b;
				if(max == 0 || max - min < 8) continue; //Negro / gris (bordes): se queda igual

				var s:Float = (max - min) / max;
				var v:Float = max / 255;
				bmp.setPixel32(x, y, hsvToARGB(th, s * ts, v * tv, a));
			}
		}
		bmp.unlock();
	}

	public static function recolorBitmap(bmp:BitmapData, target:FlxColor):Void
	{
		recolorRect(bmp, 0, 0, bmp.width, bmp.height, target);
	}

	static function hsvToARGB(h:Float, s:Float, v:Float, a:Int):Int
	{
		var c:Float = v * s;
		var hh:Float = (h % 360) / 60;
		var xx:Float = c * (1 - Math.abs((hh % 2) - 1));
		var m:Float = v - c;
		var r:Float = 0;
		var g:Float = 0;
		var b:Float = 0;
		if(hh < 1) { r = c; g = xx; }
		else if(hh < 2) { r = xx; g = c; }
		else if(hh < 3) { g = c; b = xx; }
		else if(hh < 4) { g = xx; b = c; }
		else if(hh < 5) { r = xx; b = c; }
		else { r = c; b = xx; }

		var ri:Int = clampByte((r + m) * 255);
		var gi:Int = clampByte((g + m) * 255);
		var bi:Int = clampByte((b + m) * 255);
		return (a << 24) | (ri << 16) | (gi << 8) | bi;
	}

	static function clampByte(value:Float):Int
	{
		var i:Int = Std.int(value + 0.5);
		if(i < 0) return 0;
		if(i > 255) return 255;
		return i;
	}

	//PlayState: aplica a una alerta (de PlayState o de Lua) el color de cada tipo, o la devuelve a su color original
	public static function applyToSprite(spr:FlxSprite):Void
	{
		try
		{
			if(spr == null || spr.graphic == null) return;
			var graphic:FlxGraphic = spr.graphic;
			if(graphic.bitmap == null || graphic.key == null) return;

			var any:Bool = false;
			for (t in TYPES) if(typeHex(t) != '') any = true;

			var original:BitmapData = originals.get(graphic.key);
			if(original == null)
			{
				if(!any) return; //Nunca recoloreada y sin colores: nada que hacer
				original = graphic.bitmap.clone();
				originals.set(graphic.key, original);
			}
			graphic.bitmap.copyPixels(original, original.rect, new Point(0, 0));
			if(!any) return;

			var matched:Int = 0;
			var done:Array<String> = [];
			if(spr.frames != null)
			{
				for (frame in spr.frames.frames)
				{
					if(frame == null || frame.frame == null) continue;
					var type:String = typeOfFrame(frame.name);
					if(type == null) continue;
					matched++;
					var c:Null<FlxColor> = parseHex(typeHex(type));
					if(c == null) continue;

					var fx:Int = Std.int(frame.frame.x);
					var fy:Int = Std.int(frame.frame.y);
					var fw:Int = Std.int(frame.frame.width);
					var fh:Int = Std.int(frame.frame.height);
					var id:String = fx + ',' + fy + ',' + fw + ',' + fh;
					if(done.indexOf(id) >= 0) continue;
					done.push(id);
					recolorRect(graphic.bitmap, fx, fy, fw, fh, c);
				}
			}

			//Sin nombres de animacion: se usa el color de single para toda la imagen
			if(matched == 0)
			{
				var single:Null<FlxColor> = parseHex(typeHex('single'));
				if(single != null) recolorBitmap(graphic.bitmap, single);
			}
		}
		catch(e:Dynamic)
		{
			trace('Alert colors error: ' + e);
		}
	}

	//---------------- Menu ----------------

	static inline var WHEEL_X:Int = 110;
	static inline var WHEEL_Y:Int = 160;
	static inline var WHEEL_SIZE:Int = 330;
	static inline var SLIDER_X:Int = 480;
	static inline var SLIDER_Y:Int = 160;
	static inline var SLIDER_W:Int = 36;
	static inline var SLIDER_H:Int = 330;
	static inline var PREVIEW_X:Int = 640;
	static inline var PREVIEW_Y:Int = 150;
	static inline var CANVAS_W:Int = 520;
	static inline var CANVAS_H:Int = 360;
	static inline var FRAME_COUNT:Int = 6;
	static inline var FRAME_TIME:Float = 1 / 24;
	static inline var HOLD_TIME:Float = 0.35;

	var sel:Int = 0; //0 = todas, 1..6 = TYPES[sel - 1]
	var hue:Float = 0;
	var sat:Float = 0.8;
	var bri:Float = 1;

	var typeTexts:Array<FlxText> = [];
	var typeLine:FlxSprite;
	var wheelCursor:FlxSprite;
	var sliderBmp:BitmapData;
	var sliderCursor:FlxSprite;
	var swatch:FlxSprite;
	var hexBox:FlxSprite;
	var hexText:FlxText;
	var resetText:FlxText;
	var playingText:FlxText;

	//Vista previa animada
	var canvas:BitmapData;
	var canvasSpr:FlxSprite;
	var frameSrc:Array<Array<BitmapData>> = [];	//Frames originales de cada tipo
	var frameBmp:Array<Array<BitmapData>> = [];	//Frames recoloreados
	var frameOffX:Array<Array<Int>> = [];
	var frameOffY:Array<Array<Int>> = [];
	var typeW:Array<Int> = [];
	var typeH:Array<Int> = [];
	var dirty:Array<Bool> = [];
	var animType:Int = 0;
	var animFrame:Int = 0;
	var animTimer:Float = 0;

	var dragging:Int = 0; //0 nada, 1 ruleta, 2 brillo
	var editing:Bool = false;
	var editBuffer:String = '';
	var oldMouseVisible:Bool = false;
	var savedMuteKeys:Array<FlxKey>;
	var savedVolUpKeys:Array<FlxKey>;
	var savedVolDownKeys:Array<FlxKey>;

	public function new()
	{
		super();

		//Pasar el color viejo (uno solo para todas) a cada tipo
		if(ClientPrefs.alertColors == null) ClientPrefs.alertColors = new Map<String, String>();
		if(hexToRGB(ClientPrefs.alertColorHex) >= 0)
		{
			for (t in TYPES)
				if(!ClientPrefs.alertColors.exists(t)) ClientPrefs.alertColors.set(t, ClientPrefs.alertColorHex);
		}
		ClientPrefs.alertColorHex = '';

		//Fondo: menuDesat (assets/preload/images), igual que SawColorSubState
		var bg:FlxSprite = new FlxSprite().loadGraphic(Paths.image('menuDesat'));
		bg.color = 0xFFea71fd;
		bg.screenCenter();
		bg.antialiasing = ClientPrefs.globalAntialiasing;
		addSpr(bg);
		addSpr(makeText(WHEEL_X, 36, "ALERTS COLOR", 40));

		//Selector de tipo: ALL SINGLE DOUBLE ...
		var tx:Float = WHEEL_X;
		var names:Array<String> = ['ALL'].concat(TYPE_LABELS);
		for (i in 0...names.length)
		{
			var txt:FlxText = makeText(tx, 96, names[i], 24);
			addSpr(txt);
			typeTexts.push(txt);
			tx += txt.width + 26;
		}
		typeLine = new FlxSprite(WHEEL_X, 126).makeGraphic(10, 3, FlxColor.WHITE, true);
		addSpr(typeLine);

		//Ruleta (tono alrededor, saturacion hacia el borde)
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

		//Barra de brillo
		addSpr(new FlxSprite(SLIDER_X - 3, SLIDER_Y - 3).makeGraphic(SLIDER_W + 6, SLIDER_H + 6, FlxColor.WHITE, true));
		sliderBmp = new BitmapData(SLIDER_W, SLIDER_H, true, 0xFF000000);
		addSpr(new FlxSprite(SLIDER_X, SLIDER_Y).loadGraphic(FlxGraphic.fromBitmapData(sliderBmp, false, null, false)));
		sliderCursor = new FlxSprite(SLIDER_X - 8).makeGraphic(SLIDER_W + 16, 8, FlxColor.WHITE, true);
		sliderCursor.pixels.fillRect(new Rectangle(2, 2, SLIDER_W + 12, 4), FlxColor.BLACK);
		addSpr(sliderCursor);

		//Vista previa animada
		addSpr(new FlxSprite(PREVIEW_X, PREVIEW_Y).makeGraphic(CANVAS_W, CANVAS_H, 0xFF161616, true));
		canvas = new BitmapData(CANVAS_W, CANVAS_H, true, 0);
		canvasSpr = new FlxSprite(PREVIEW_X, PREVIEW_Y).loadGraphic(FlxGraphic.fromBitmapData(canvas, false, null, false));
		canvasSpr.antialiasing = ClientPrefs.globalAntialiasing;
		addSpr(canvasSpr);
		playingText = makeText(PREVIEW_X + 10, PREVIEW_Y + 8, "", 18);
		playingText.alpha = 0.6;
		addSpr(playingText);
		loadFrames();

		//Color actual + codigo hex
		addSpr(makeText(PREVIEW_X, 538, "HEX", 28));
		swatch = new FlxSprite(PREVIEW_X + 80, 532).makeGraphic(44, 44, FlxColor.WHITE, true);
		addSpr(swatch);
		hexBox = new FlxSprite(PREVIEW_X + 140, 530).makeGraphic(250, 48, 0xFF2A2A2A, true);
		addSpr(hexBox);
		hexText = makeText(PREVIEW_X + 152, 538, "", 32);
		addSpr(hexText);

		resetText = makeText(PREVIEW_X + 410, 538, "RESET (R)", 28);
		addSpr(resetText);

		var hint:FlxText = makeText(WHEEL_X, FlxG.height - 60, "TAB / SHIFT+TAB or CLICK: alert   MOUSE: wheel and brightness   LEFT/RIGHT: hue   UP/DOWN: brightness\nENTER or CLICK on the box: type hex   R: reset   ESC: save and exit", 18);
		hint.alpha = 0.6;
		addSpr(hint);

		oldMouseVisible = FlxG.mouse.visible;
		FlxG.mouse.visible = true;

		setSelection(0);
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

	//Copia los 6 frames de cada tipo de alerta (desde la imagen original)
	function loadFrames():Void
	{
		var alertFrames:flixel.graphics.frames.FlxAtlasFrames = null;
		try { alertFrames = Paths.getSparrowAtlas(ALERT_IMAGE); } catch(e:Dynamic) {}

		for (t in 0...TYPES.length)
		{
			var srcList:Array<BitmapData> = [];
			var bmpList:Array<BitmapData> = [];
			var offXList:Array<Int> = [];
			var offYList:Array<Int> = [];
			var w:Int = 0;
			var h:Int = 0;

			if(alertFrames != null)
			{
				for (i in 0...FRAME_COUNT)
				{
					var frame = alertFrames.getByName('kb_attack_animation_alert-' + TYPES[t] + StringTools.lpad(Std.string(i), '0', 4));
					if(frame == null || frame.parent == null || frame.parent.bitmap == null) continue;

					var src:BitmapData = frame.parent.bitmap;
					if(frame.parent.key != null && originals.exists(frame.parent.key)) src = originals.get(frame.parent.key);

					var fw:Int = Std.int(frame.frame.width);
					var fh:Int = Std.int(frame.frame.height);
					var crop:BitmapData = new BitmapData(fw, fh, true, 0);
					crop.copyPixels(src, new Rectangle(frame.frame.x, frame.frame.y, fw, fh), new Point(0, 0));
					srcList.push(crop);
					bmpList.push(crop.clone());
					offXList.push(Std.int(frame.offset.x));
					offYList.push(Std.int(frame.offset.y));
					w = Std.int(frame.sourceSize.x);
					h = Std.int(frame.sourceSize.y);
				}
			}

			frameSrc.push(srcList);
			frameBmp.push(bmpList);
			frameOffX.push(offXList);
			frameOffY.push(offYList);
			typeW.push(w);
			typeH.push(h);
			dirty.push(true);
		}
	}

	//Recolorea los frames de un tipo (solo cuando se van a mostrar)
	function prepareType(t:Int):Void
	{
		if(!dirty[t]) return;
		dirty[t] = false;
		var c:Null<FlxColor> = parseHex(typeHex(TYPES[t]));
		for (i in 0...frameSrc[t].length)
		{
			var src:BitmapData = frameSrc[t][i];
			var dst:BitmapData = frameBmp[t][i];
			dst.copyPixels(src, src.rect, new Point(0, 0));
			if(c != null) recolorBitmap(dst, c);
		}
	}

	function drawCanvas():Void
	{
		canvas.fillRect(canvas.rect, 0);
		if(animType < 0 || animType >= TYPES.length) return;
		var list:Array<BitmapData> = frameBmp[animType];
		if(list.length == 0) return;
		prepareType(animType);

		var i:Int = animFrame;
		if(i >= list.length) i = list.length - 1;
		var baseX:Int = Std.int((CANVAS_W - typeW[animType]) / 2);
		var baseY:Int = Std.int((CANVAS_H - typeH[animType]) / 2);
		canvas.copyPixels(list[i], list[i].rect, new Point(baseX + frameOffX[animType][i], baseY + frameOffY[animType][i]), null, null, true);
		playingText.text = TYPE_LABELS[animType];
	}

	//Animacion en loop: el tipo elegido, o todos uno detras de otro si esta en TODAS
	function updateAnimation(elapsed:Float):Void
	{
		animTimer += elapsed;
		var changed:Bool = false;
		while(true)
		{
			var wait:Float = (animFrame >= FRAME_COUNT - 1) ? HOLD_TIME : FRAME_TIME;
			if(animTimer < wait) break;
			animTimer -= wait;
			animFrame++;
			if(animFrame >= FRAME_COUNT)
			{
				animFrame = 0;
				if(sel == 0) animType = (animType + 1) % TYPES.length;
			}
			changed = true;
		}
		if(changed) drawCanvas();
	}

	function selectedTypes():Array<Int>
	{
		if(sel == 0) return [0, 1, 2, 3, 4, 5];
		return [sel - 1];
	}

	function setSelection(newSel:Int):Void
	{
		sel = newSel;
		for (i in 0...typeTexts.length) typeTexts[i].alpha = (i == sel) ? 1 : 0.4;
		var active:FlxText = typeTexts[sel];
		typeLine.x = active.x;
		typeLine.setGraphicSize(Std.int(active.width), 3);
		typeLine.updateHitbox();

		//Poner la ruleta en el color de la alerta elegida (si tiene uno)
		var types:Array<Int> = selectedTypes();
		var c:Null<FlxColor> = null;
		for (t in types)
		{
			c = parseHex(typeHex(TYPES[t]));
			if(c != null) break;
		}
		if(c != null)
		{
			var cc:FlxColor = c;
			hue = cc.hue;
			sat = cc.saturation;
			bri = cc.brightness;
		}

		animType = (sel == 0) ? 0 : sel - 1;
		animFrame = 0;
		animTimer = 0;
		updateAll();
	}

	function setSelectedColor(hex:String):Void
	{
		for (t in selectedTypes())
		{
			if(hex == '') ClientPrefs.alertColors.remove(TYPES[t]);
			else ClientPrefs.alertColors.set(TYPES[t], hex);
			dirty[t] = true;
		}
	}

	//El usuario movio la ruleta, el brillo o el tono
	function colorChanged():Void
	{
		setSelectedColor(toHex(FlxColor.fromHSB(hue, sat, bri)));
		updateAll();
	}

	function updateAll():Void
	{
		//Cursor de la ruleta
		var radius:Float = WHEEL_SIZE / 2;
		var ang:Float = hue * Math.PI / 180;
		wheelCursor.x = WHEEL_X + radius + Math.cos(ang) * sat * radius - wheelCursor.width / 2;
		wheelCursor.y = WHEEL_Y + radius + Math.sin(ang) * sat * radius - wheelCursor.height / 2;

		//Degradado de la barra de brillo
		for (y in 0...SLIDER_H)
			sliderBmp.fillRect(new Rectangle(0, y, SLIDER_W, 1), FlxColor.fromHSB(hue, sat, 1 - (y / (SLIDER_H - 1))));
		sliderCursor.y = SLIDER_Y + (1 - bri) * SLIDER_H - sliderCursor.height / 2;

		//Texto hex y muestra
		var types:Array<Int> = selectedTypes();
		var firstHex:String = typeHex(TYPES[types[0]]);
		var mixed:Bool = false;
		for (t in types) if(typeHex(TYPES[t]) != firstHex) mixed = true;
		if(mixed)
		{
			hexText.text = "MIXED";
			swatch.color = 0xFF777777;
		}
		else if(firstHex == '')
		{
			hexText.text = "ORIGINAL";
			swatch.color = 0xFFFF3333;
		}
		else
		{
			hexText.text = firstHex;
			swatch.color = 0xFF000000 | hexToRGB(firstHex);
		}

		drawCanvas();
	}

	function resetColor():Void
	{
		setSelectedColor('');
		hue = 0;
		sat = 0.8;
		bri = 1;
		FlxG.sound.play(Paths.sound('cancelMenu'), 0.5);
		updateAll();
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

		var mx:Float = FlxG.mouse.screenX;
		var my:Float = FlxG.mouse.screenY;
		var radius:Float = WHEEL_SIZE / 2;
		var dx:Float = mx - (WHEEL_X + radius);
		var dy:Float = my - (WHEEL_Y + radius);

		if(FlxG.mouse.justPressed)
		{
			var clickedType:Int = -1;
			for (i in 0...typeTexts.length) if(inRect(typeTexts[i], mx, my)) clickedType = i;

			if(clickedType >= 0) { FlxG.sound.play(Paths.sound('scrollMenu'), 0.4); setSelection(clickedType); }
			else if(Math.sqrt(dx * dx + dy * dy) <= radius) dragging = 1;
			else if(mx >= SLIDER_X - 8 && mx <= SLIDER_X + SLIDER_W + 8 && my >= SLIDER_Y && my <= SLIDER_Y + SLIDER_H) dragging = 2;
			else if(inRect(hexBox, mx, my)) startEditing();
			else if(inRect(resetText, mx, my)) resetColor();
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

		var changed:Bool = false;
		if(FlxG.keys.pressed.LEFT) { hue = (hue - 90 * elapsed + 360) % 360; changed = true; }
		if(FlxG.keys.pressed.RIGHT) { hue = (hue + 90 * elapsed) % 360; changed = true; }
		if(FlxG.keys.pressed.UP) { bri = Math.min(1, bri + 0.6 * elapsed); changed = true; }
		if(FlxG.keys.pressed.DOWN) { bri = Math.max(0, bri - 0.6 * elapsed); changed = true; }
		if(changed) colorChanged();

		if(FlxG.keys.justPressed.TAB)
		{
			var count:Int = typeTexts.length;
			var next:Int = FlxG.keys.pressed.SHIFT ? sel - 1 : sel + 1;
			if(next < 0) next = count - 1;
			if(next >= count) next = 0;
			FlxG.sound.play(Paths.sound('scrollMenu'), 0.4);
			setSelection(next);
		}
		else if(FlxG.keys.justPressed.ENTER) startEditing();
		else if(FlxG.keys.justPressed.R) resetColor();
		else if(FlxG.keys.justPressed.ESCAPE || FlxG.keys.justPressed.BACKSPACE) exitMenu();
	}

	//---- Escribir codigo hex ----
	function startEditing():Void
	{
		editing = true;
		editBuffer = '';
		//Quitar las teclas de volumen mientras se escribe (el 0, + y - cambian el volumen)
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
		updateAll();
	}

	function updateEditing():Void
	{
		var key:Int = FlxG.keys.firstJustPressed();
		if(key == -1) return;

		if(key == 13) //ENTER
		{
			var rgb:Int = hexToRGB(editBuffer);
			if(rgb >= 0)
			{
				var c:FlxColor = FlxColor.fromInt(0xFF000000 | rgb);
				hue = c.hue;
				sat = c.saturation;
				bri = c.brightness;
				setSelectedColor(toHex(c));
				FlxG.sound.play(Paths.sound('confirmMenu'), 0.5);
			}
			stopEditing();
			return;
		}
		if(key == 27) //ESC: cancelar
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

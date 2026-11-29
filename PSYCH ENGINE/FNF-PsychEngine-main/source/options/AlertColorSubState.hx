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

//Ajustes > Gameplay > Alerts Color
//Ruleta de colores + brillo + codigo hex. El color se guarda en ClientPrefs.alertColorHex y PlayState lo aplica a attack_alert_NEW.
class AlertColorSubState extends MusicBeatSubstate
{
	//---------------- Funciones que tambien usa PlayState ----------------

	//Copia original (sin recolorear) de cada imagen de alerta, para poder recolorear varias veces sin perder el original
	static var originals:Map<String, BitmapData> = new Map<String, BitmapData>();

	public static function parseHex(hex:String):Null<FlxColor>
	{
		if(hex == null) return null;
		hex = hex.trim().replace('#', '');
		if(hex.length != 6) return null;
		return FlxColor.fromString('#' + hex);
	}

	public static function toHex(c:FlxColor):String
	{
		return '#' + StringTools.hex(c.red, 2) + StringTools.hex(c.green, 2) + StringTools.hex(c.blue, 2);
	}

	//Cambia el tono de las partes de color (lo rojo) y mantiene sombras, brillos y bordes negros/grises
	public static function recolorBitmap(bmp:BitmapData, target:FlxColor):Void
	{
		var th:Float = target.hue;
		var ts:Float = target.saturation;
		var tv:Float = target.brightness;

		bmp.lock();
		for (y in 0...bmp.height)
		{
			for (x in 0...bmp.width)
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

	//PlayState: aplica el color guardado a una imagen de alerta (o la devuelve a su color original)
	public static function applyToGraphic(graphic:FlxGraphic):Void
	{
		if(graphic == null || graphic.bitmap == null || graphic.key == null) return;
		var key:String = graphic.key;
		var target:Null<FlxColor> = parseHex(ClientPrefs.alertColorHex);

		var original:BitmapData = originals.get(key);
		if(original == null)
		{
			if(target == null) return; //Color original y nunca recoloreada: no hay nada que hacer
			original = graphic.bitmap.clone();
			originals.set(key, original);
		}

		graphic.bitmap.copyPixels(original, original.rect, new Point(0, 0));
		if(target != null) recolorBitmap(graphic.bitmap, target);
	}

	//---------------- Menu ----------------

	static inline var WHEEL_X:Int = 110;
	static inline var WHEEL_Y:Int = 150;
	static inline var WHEEL_SIZE:Int = 360;
	static inline var SLIDER_X:Int = 510;
	static inline var SLIDER_Y:Int = 150;
	static inline var SLIDER_W:Int = 36;
	static inline var SLIDER_H:Int = 360;
	static inline var PREVIEW_X:Int = 700;
	static inline var PREVIEW_Y:Int = 130;

	var hue:Float = 0;
	var sat:Float = 0.8;
	var bri:Float = 1;
	var custom:Bool = false;

	var wheelCursor:FlxSprite;
	var sliderBmp:BitmapData;
	var sliderCursor:FlxSprite;
	var preview:FlxSprite;
	var previewOriginal:BitmapData;
	var previewBmp:BitmapData;
	var swatch:FlxSprite;
	var hexBox:FlxSprite;
	var hexText:FlxText;
	var resetText:FlxText;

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

		var c:Null<FlxColor> = parseHex(ClientPrefs.alertColorHex);
		if(c != null)
		{
			custom = true;
			hue = c.hue;
			sat = c.saturation;
			bri = c.brightness;
		}

		var bg:FlxSprite = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, FlxColor.BLACK, true);
		bg.alpha = 0.9;
		addSpr(bg);
		addSpr(new FlxSprite(0, 0).makeGraphic(FlxG.width, 6, 0xFFB44DFF, true));

		addSpr(makeText(WHEEL_X, 50, "ALERTS COLOR", 48));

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

		//Vista previa de la alerta
		addSpr(makeText(PREVIEW_X, PREVIEW_Y - 40, "PREVIEW", 24));
		loadPreview();

		//Color actual + codigo hex
		addSpr(makeText(PREVIEW_X, 500, "HEX", 28));
		swatch = new FlxSprite(PREVIEW_X + 80, 494).makeGraphic(44, 44, FlxColor.WHITE, true);
		addSpr(swatch);
		hexBox = new FlxSprite(PREVIEW_X + 140, 492).makeGraphic(250, 48, 0xFF2A2A3A, true);
		addSpr(hexBox);
		hexText = makeText(PREVIEW_X + 152, 500, "", 32);
		addSpr(hexText);

		resetText = makeText(PREVIEW_X, 570, "RESET  (R)", 32);
		addSpr(resetText);

		var hint:FlxText = makeText(WHEEL_X, FlxG.height - 60, "MOUSE: ruleta y brillo   IZQ/DER: tono   ARRIBA/ABAJO: brillo\nENTER o clic en el cuadro: escribir hex   R: reset   ESC: guardar y salir", 18);
		hint.alpha = 0.6;
		addSpr(hint);

		oldMouseVisible = FlxG.mouse.visible;
		FlxG.mouse.visible = true;
		updateAll();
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

	function loadPreview():Void
	{
		var alertFrames = Paths.getSparrowAtlas('hazard/qt-port/attack_alert_NEW');
		if(alertFrames == null) return;
		var frame = alertFrames.getByName('kb_attack_animation_alert-single0000');
		if(frame == null || frame.parent == null || frame.parent.bitmap == null) return;

		var src:BitmapData = frame.parent.bitmap;
		if(frame.parent.key != null && originals.exists(frame.parent.key)) src = originals.get(frame.parent.key);

		var w:Int = Std.int(frame.frame.width);
		var h:Int = Std.int(frame.frame.height);
		previewOriginal = new BitmapData(w, h, true, 0);
		previewOriginal.copyPixels(src, new Rectangle(frame.frame.x, frame.frame.y, w, h), new Point(0, 0));
		previewBmp = previewOriginal.clone();

		preview = new FlxSprite(PREVIEW_X, PREVIEW_Y).loadGraphic(FlxGraphic.fromBitmapData(previewBmp, false, null, false));
		preview.setGraphicSize(Std.int(w * 1.35));
		preview.updateHitbox();
		preview.antialiasing = ClientPrefs.globalAntialiasing;
		addSpr(preview);
	}

	function currentColor():FlxColor
	{
		return FlxColor.fromHSB(hue, sat, bri);
	}

	//El usuario movio la ruleta, el brillo o el tono
	function colorChanged():Void
	{
		custom = true;
		ClientPrefs.alertColorHex = toHex(currentColor());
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
		var target:Null<FlxColor> = custom ? parseHex(ClientPrefs.alertColorHex) : null;
		hexText.text = (target != null) ? ClientPrefs.alertColorHex : "ORIGINAL";
		if(target != null) swatch.color = target;
		else swatch.color = 0xFFFF3333;

		//Vista previa
		if(previewBmp != null && previewOriginal != null)
		{
			previewBmp.copyPixels(previewOriginal, previewOriginal.rect, new Point(0, 0));
			if(target != null) recolorBitmap(previewBmp, target);
		}
	}

	function resetColor():Void
	{
		custom = false;
		ClientPrefs.alertColorHex = '';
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
			if(Math.sqrt(dx * dx + dy * dy) <= radius) dragging = 1;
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

		if(FlxG.keys.justPressed.ENTER) startEditing();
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
			var c:Null<FlxColor> = parseHex(editBuffer);
			if(c != null)
			{
				custom = true;
				hue = c.hue;
				sat = c.saturation;
				bri = c.brightness;
				ClientPrefs.alertColorHex = toHex(c);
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

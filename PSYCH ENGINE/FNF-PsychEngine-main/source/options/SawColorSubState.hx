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
//Colorea cada pieza de la sierra (attackv6) por separado. Usa el mapa de piezas images/hazard/qt-port/attackv6_parts.png
//Los colores se guardan en ClientPrefs.sawColors (nombre de pieza => hex) y PlayState los aplica con applyToSprite().
class SawColorSubState extends MusicBeatSubstate
{
	//---------------- Funciones que tambien usa PlayState ----------------

	//El numero de cada pieza es el mismo que usa attackv6_parts.png (rojo = numero * 20)
	public static var PART_NAMES:Array<String> = ['', 'Disk', 'Blades', 'Spinning Blades', 'Stick 1', 'Stick 2', 'Stick 3', 'Stick 4', 'Ball 1', 'Ball 2', 'Ball 3'];
	//Gris "normal" de cada pieza en la imagen original: ese gris queda exactamente del color elegido, lo mas oscuro/claro mantiene las sombras y brillos
	static var PART_REF:Array<Float> = [128, 165, 222, 160, 128, 128, 128, 128, 140, 140, 140];
	static var PREPARE_PARTS:Array<Int> = [1, 2, 4, 5, 6, 8, 9];
	static var FIRE_PARTS:Array<Int> = [1, 3, 4, 5, 6, 7, 8, 9, 10];

	public static inline var SAW_IMAGE:String = 'hazard/qt-port/attackv6';
	public static inline var PARTS_IMAGE:String = 'hazard/qt-port/attackv6_parts';

	//Copia original (sin recolorear) de la imagen de la sierra
	static var originals:Map<String, BitmapData> = new Map<String, BitmapData>();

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

	//Color de cada pieza (indice = numero de pieza), -1 = color original
	public static function colorTable():Array<Int>
	{
		var table:Array<Int> = [];
		for (i in 0...PART_NAMES.length)
		{
			var rgb:Int = -1;
			if(i > 0 && ClientPrefs.sawColors != null && ClientPrefs.sawColors.exists(PART_NAMES[i]))
				rgb = hexToRGB(ClientPrefs.sawColors.get(PART_NAMES[i]));
			table.push(rgb);
		}
		return table;
	}

	static function loadPartsBitmap():BitmapData
	{
		var raw:Dynamic = Paths.image(PARTS_IMAGE);
		if(raw == null || !Std.isOfType(raw, FlxGraphic)) return null;
		var graphic:FlxGraphic = cast raw;
		return graphic.bitmap;
	}

	//Recolorea la zona 'rect' de src usando el mapa de piezas (misma zona) y escribe el resultado en dst (dx, dy)
	//dimMask: piezas que se dibujan casi transparentes (para resaltar las seleccionadas en el menu)
	static function recolorArea(src:BitmapData, parts:BitmapData, rect:Rectangle, dst:BitmapData, dx:Int, dy:Int, table:Array<Int>, dimMask:Array<Bool>):Void
	{
		var srcPix:openfl.Vector<UInt> = src.getVector(rect);
		var partPix:openfl.Vector<UInt> = parts.getVector(rect);
		var len:Int = srcPix.length;
		if(partPix.length < len) len = partPix.length;

		for (i in 0...len)
		{
			var p:Int = srcPix[i];
			var a:Int = (p >> 24) & 0xFF;
			if(a == 0) continue;

			var q:Int = partPix[i];
			if(((q >> 24) & 0xFF) == 0) continue;
			var id:Int = Std.int((((q >> 16) & 0xFF) + 10) / 20);
			if(id <= 0 || id >= table.length) continue;

			var col:Int = table[id];
			var dim:Bool = (dimMask != null && id < dimMask.length && dimMask[id] == true);
			if(col < 0 && !dim) continue;

			var r:Int = (p >> 16) & 0xFF;
			var g:Int = (p >> 8) & 0xFF;
			var b:Int = p & 0xFF;

			if(col >= 0)
			{
				var cr:Int = (col >> 16) & 0xFF;
				var cg:Int = (col >> 8) & 0xFF;
				var cb:Int = col & 0xFF;
				var ref:Float = PART_REF[id];
				var f:Float = (r * 0.299 + g * 0.587 + b * 0.114) / ref;
				if(f <= 1)
				{
					r = Std.int(cr * f);
					g = Std.int(cg * f);
					b = Std.int(cb * f);
				}
				else
				{
					//Brillos: del color elegido hacia blanco
					var t:Float = (f - 1) / (255 / ref - 1);
					if(t > 1) t = 1;
					r = Std.int(cr + (255 - cr) * t);
					g = Std.int(cg + (255 - cg) * t);
					b = Std.int(cb + (255 - cb) * t);
				}
			}
			if(dim) a = Std.int(a * 0.22);

			srcPix[i] = (a << 24) | (r << 16) | (g << 8) | b;
		}
		dst.setVector(new Rectangle(dx, dy, rect.width, rect.height), srcPix);
	}

	//PlayState: aplica los colores guardados a la sierra (kb_attack_saw) o la devuelve a su color original
	public static function applyToSprite(spr:FlxSprite):Void
	{
		try
		{
			if(spr == null || spr.frames == null || spr.graphic == null) return;
			var graphic:FlxGraphic = spr.graphic;
			if(graphic.bitmap == null || graphic.key == null) return;

			var table:Array<Int> = colorTable();
			var any:Bool = false;
			for (c in table) if(c >= 0) any = true;

			var original:BitmapData = originals.get(graphic.key);
			if(original == null)
			{
				if(!any) return; //Nunca recoloreada y sin colores: nada que hacer
				original = graphic.bitmap.clone();
				originals.set(graphic.key, original);
			}
			graphic.bitmap.copyPixels(original, original.rect, new Point(0, 0));
			if(!any) return;

			var parts:BitmapData = loadPartsBitmap();
			if(parts == null || parts.width != original.width || parts.height != original.height) return;

			var done:Array<String> = [];
			for (frame in spr.frames.frames)
			{
				if(frame == null || frame.frame == null) continue;
				var fx:Int = Std.int(frame.frame.x);
				var fy:Int = Std.int(frame.frame.y);
				var fw:Int = Std.int(frame.frame.width);
				var fh:Int = Std.int(frame.frame.height);
				if(fw <= 0 || fh <= 0 || fx < 0 || fy < 0 || fx + fw > original.width || fy + fh > original.height) continue;
				var id:String = fx + ',' + fy + ',' + fw + ',' + fh;
				if(done.indexOf(id) >= 0) continue;
				done.push(id);
				recolorArea(original, parts, new Rectangle(fx, fy, fw, fh), graphic.bitmap, fx, fy, table, null);
			}
		}
		catch(e:Dynamic)
		{
			trace('Saw colors error: ' + e);
		}
	}

	//---------------- Menu ----------------

	static inline var LIST_X:Int = 50;
	static inline var LIST_Y:Int = 150;
	static inline var ROW_H:Int = 40;
	static inline var WHEEL_X:Int = 330;
	static inline var WHEEL_Y:Int = 150;
	static inline var WHEEL_SIZE:Int = 280;
	static inline var SLIDER_X:Int = 632;
	static inline var SLIDER_Y:Int = 150;
	static inline var SLIDER_W:Int = 28;
	static inline var SLIDER_H:Int = 280;
	static inline var BOX_X:Int = 700;
	static inline var BOX_Y:Int = 130;
	static inline var BOX_W:Int = 550;
	static inline var BOX_H:Int = 400;

	var mode:Int = 0; //0 Prepare, 1 Fire
	var cursor:Int = 0;
	var selected:Array<Int> = [];

	var hue:Float = 0;
	var sat:Float = 0.8;
	var bri:Float = 1;

	//Lista de piezas (9 filas como maximo)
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

	//Vista previa: [0] Prepare, [1] Fire
	var previewSpr:Array<FlxSprite> = [null, null];
	var previewSrc:Array<BitmapData> = [null, null];
	var previewParts:Array<BitmapData> = [null, null];
	var previewBmp:Array<BitmapData> = [null, null];
	var flashTimer:Float = 0;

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

		if(ClientPrefs.sawColors == null) ClientPrefs.sawColors = new Map<String, String>();

		addSpr(new FlxSprite().makeGraphic(FlxG.width, FlxG.height, FlxColor.BLACK, true));
		addSpr(makeText(LIST_X, 30, "SAW COLORS", 40));

		//Pestañas Prepare / Fire
		tabPrepare = makeText(BOX_X, 86, "PREPARE", 28);
		addSpr(tabPrepare);
		tabFire = makeText(BOX_X + 190, 86, "FIRE", 28);
		addSpr(tabFire);
		tabLine = new FlxSprite(BOX_X, 120).makeGraphic(10, 3, FlxColor.WHITE, true);
		addSpr(tabLine);

		//Lista de piezas
		addSpr(makeText(LIST_X, 106, "PIEZAS", 24));
		for (i in 0...9)
		{
			var y:Float = LIST_Y + i * ROW_H;
			var outer:FlxSprite = new FlxSprite(LIST_X + 14, y + 4).makeGraphic(20, 20, FlxColor.WHITE, true);
			var inner:FlxSprite = new FlxSprite(LIST_X + 17, y + 7).makeGraphic(14, 14, FlxColor.BLACK, true);
			var sw:FlxSprite = new FlxSprite(LIST_X + 44, y + 2).makeGraphic(24, 24, FlxColor.WHITE, true);
			var txt:FlxText = makeText(LIST_X + 80, y, "", 26);
			addSpr(outer);
			addSpr(inner);
			addSpr(sw);
			addSpr(txt);
			rowOuter.push(outer);
			rowInner.push(inner);
			rowSwatch.push(sw);
			rowText.push(txt);
		}
		cursorText = makeText(LIST_X - 14, LIST_Y, ">", 26);
		addSpr(cursorText);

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

		//Color + hex
		addSpr(makeText(WHEEL_X, 462, "HEX", 24));
		swatch = new FlxSprite(WHEEL_X + 62, 456).makeGraphic(38, 38, FlxColor.WHITE, true);
		addSpr(swatch);
		hexBox = new FlxSprite(WHEEL_X + 112, 452).makeGraphic(210, 46, 0xFF2A2A2A, true);
		addSpr(hexBox);
		hexText = makeText(WHEEL_X + 122, 459, "", 30);
		addSpr(hexText);

		resetSelText = makeText(WHEEL_X, 522, "RESET PIEZAS  (R)", 24);
		addSpr(resetSelText);
		resetAllText = makeText(WHEEL_X, 558, "RESET TODO  (CTRL+R)", 24);
		addSpr(resetAllText);

		//Vista previa
		addSpr(new FlxSprite(BOX_X, BOX_Y).makeGraphic(BOX_W, BOX_H, 0xFF161616, true));
		loadPreview(0, 'kb_attack_animation_prepare0000');
		loadPreview(1, 'kb_attack_animation_fire0001');

		selectionText = new FlxText(BOX_X, BOX_Y + BOX_H + 12, BOX_W, "", 20);
		selectionText.setFormat(Paths.font("vcr.ttf"), 20, FlxColor.WHITE, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		addSpr(selectionText);

		var hint:FlxText = makeText(LIST_X, FlxG.height - 66, "ARRIBA/ABAJO: pieza   CTRL+clic o CTRL+flechas y ESPACIO: varias piezas   CTRL+A: todas\nTAB: Prepare/Fire   IZQ/DER: tono   SHIFT+ARRIBA/ABAJO: brillo   ENTER: hex   ESC: guardar", 16);
		hint.alpha = 0.6;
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

	function loadPreview(index:Int, frameName:String):Void
	{
		try
		{
			var sawFrames = Paths.getSparrowAtlas(SAW_IMAGE);
			if(sawFrames == null) return;
			var frame = sawFrames.getByName(frameName);
			if(frame == null || frame.parent == null || frame.parent.bitmap == null) return;

			var src:BitmapData = frame.parent.bitmap;
			if(frame.parent.key != null && originals.exists(frame.parent.key)) src = originals.get(frame.parent.key);

			var fx:Int = Std.int(frame.frame.x);
			var fy:Int = Std.int(frame.frame.y);
			var w:Int = Std.int(frame.frame.width);
			var h:Int = Std.int(frame.frame.height);
			var rect:Rectangle = new Rectangle(fx, fy, w, h);

			previewSrc[index] = new BitmapData(w, h, true, 0);
			previewSrc[index].copyPixels(src, rect, new Point(0, 0));
			previewBmp[index] = previewSrc[index].clone();

			var parts:BitmapData = loadPartsBitmap();
			if(parts != null && parts.width == src.width && parts.height == src.height)
			{
				previewParts[index] = new BitmapData(w, h, true, 0);
				previewParts[index].copyPixels(parts, rect, new Point(0, 0));
			}

			var spr:FlxSprite = new FlxSprite().loadGraphic(FlxGraphic.fromBitmapData(previewBmp[index], false, null, false));
			var scale:Float = Math.min((BOX_W - 30) / w, (BOX_H - 30) / h);
			spr.setGraphicSize(Std.int(w * scale));
			spr.updateHitbox();
			spr.x = BOX_X + (BOX_W - spr.width) / 2;
			spr.y = BOX_Y + (BOX_H - spr.height) / 2;
			spr.antialiasing = ClientPrefs.globalAntialiasing;
			addSpr(spr);
			previewSpr[index] = spr;
		}
		catch(e:Dynamic)
		{
			trace('Saw colors preview error: ' + e);
		}
	}

	function listParts():Array<Int>
	{
		return (mode == 0) ? PREPARE_PARTS : FIRE_PARTS;
	}

	function partHex(id:Int):String
	{
		var name:String = PART_NAMES[id];
		if(!ClientPrefs.sawColors.exists(name)) return '';
		var hex:String = ClientPrefs.sawColors.get(name);
		if(hexToRGB(hex) < 0) return '';
		return hex;
	}

	//Pone la ruleta en el color de la pieza (si tiene uno)
	function loadWheelFrom(id:Int):Void
	{
		var rgb:Int = hexToRGB(partHex(id));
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

		//Quitar de la seleccion las piezas que no existen en este modo
		var keep:Array<Int> = [];
		for (id in selected) if(list.indexOf(id) >= 0) keep.push(id);
		selected = keep;
		if(selected.length == 0) selected.push(list[cursor]);
		else cursor = list.indexOf(selected[0]);
		loadWheelFrom(selected[0]);

		for (i in 0...previewSpr.length)
			if(previewSpr[i] != null) previewSpr[i].visible = (i == mode);

		var active:FlxText = (mode == 0) ? tabPrepare : tabFire;
		tabPrepare.alpha = (mode == 0) ? 1 : 0.35;
		tabFire.alpha = (mode == 1) ? 1 : 0.35;
		tabLine.x = active.x;
		tabLine.setGraphicSize(Std.int(active.width), 3);
		tabLine.updateHitbox();

		flashTimer = 0;
		refresh();
	}

	function selectOnly(index:Int):Void
	{
		var list:Array<Int> = listParts();
		cursor = index;
		selected = [list[index]];
		loadWheelFrom(list[index]);
		flashTimer = 0.4;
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
		flashTimer = 0.4;
		refresh();
	}

	function selectAll():Void
	{
		selected = listParts().copy();
		flashTimer = 0.4;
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

	//El usuario movio la ruleta, el brillo o el tono: se aplica a todas las piezas seleccionadas
	function colorChanged():Void
	{
		var hex:String = AlertColorSubState.toHex(FlxColor.fromHSB(hue, sat, bri));
		for (id in selected) ClientPrefs.sawColors.set(PART_NAMES[id], hex);
		refresh();
	}

	function resetSelected():Void
	{
		for (id in selected) ClientPrefs.sawColors.remove(PART_NAMES[id]);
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

		//Lista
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
			rowInner[i].visible = !isSel; //Cuadro blanco relleno = seleccionada
			rowText[i].text = PART_NAMES[id];
			rowText[i].alpha = isSel ? 1 : 0.55;
			var rgb:Int = hexToRGB(partHex(id));
			rowSwatch[i].color = (rgb >= 0) ? (0xFF000000 | rgb) : 0xFF777777;
			rowSwatch[i].alpha = (rgb >= 0) ? 1 : 0.5;
		}
		cursorText.y = LIST_Y + cursor * ROW_H;

		//Ruleta y brillo
		var radius:Float = WHEEL_SIZE / 2;
		var ang:Float = hue * Math.PI / 180;
		wheelCursor.x = WHEEL_X + radius + Math.cos(ang) * sat * radius - wheelCursor.width / 2;
		wheelCursor.y = WHEEL_Y + radius + Math.sin(ang) * sat * radius - wheelCursor.height / 2;
		for (y in 0...SLIDER_H)
			sliderBmp.fillRect(new Rectangle(0, y, SLIDER_W, 1), FlxColor.fromHSB(hue, sat, 1 - (y / (SLIDER_H - 1))));
		sliderCursor.y = SLIDER_Y + (1 - bri) * SLIDER_H - sliderCursor.height / 2;

		//Hex de la seleccion
		var firstHex:String = partHex(selected[0]);
		var mixed:Bool = false;
		for (id in selected) if(partHex(id) != firstHex) mixed = true;
		if(mixed)
		{
			hexText.text = "VARIOS";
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
			swatch.color = 0xFF000000 | hexToRGB(firstHex);
		}

		var names:Array<String> = [];
		for (id in selected) names.push(PART_NAMES[id]);
		selectionText.text = "SELECCION: " + names.join(', ');

		renderPreview();
	}

	function renderPreview():Void
	{
		var src:BitmapData = previewSrc[mode];
		var dst:BitmapData = previewBmp[mode];
		if(src == null || dst == null) return;
		if(previewParts[mode] == null)
		{
			dst.copyPixels(src, src.rect, new Point(0, 0));
			return;
		}

		var dim:Array<Bool> = null;
		if(flashTimer > 0)
		{
			dim = [];
			for (i in 0...PART_NAMES.length) dim.push(i > 0 && selected.indexOf(i) < 0);
		}
		recolorArea(src, previewParts[mode], src.rect, dst, 0, 0, colorTable(), dim);
	}

	function inRect(spr:FlxSprite, mx:Float, my:Float):Bool
	{
		return mx >= spr.x && mx <= spr.x + spr.width && my >= spr.y && my <= spr.y + spr.height;
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);

		if(flashTimer > 0)
		{
			flashTimer -= elapsed;
			if(flashTimer <= 0)
			{
				flashTimer = 0;
				renderPreview();
			}
		}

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
			else if(mx >= LIST_X - 20 && mx <= LIST_X + 270 && my >= LIST_Y)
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

		//---- Teclado ----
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
		refresh();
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
				var hex:String = AlertColorSubState.toHex(c);
				for (id in selected) ClientPrefs.sawColors.set(PART_NAMES[id], hex);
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

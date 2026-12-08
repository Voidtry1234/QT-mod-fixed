package options;

import flixel.FlxG;
import flixel.FlxSprite;
import flixel.text.FlxText;
import flixel.util.FlxColor;
import flixel.graphics.FlxGraphic;
import flixel.graphics.frames.FlxFramesCollection;
import flixel.input.keyboard.FlxKey;
import openfl.display.BitmapData;
import openfl.geom.Point;
import openfl.geom.Rectangle;

using StringTools;

//One alert design: an atlas (png + xml) with one animation per alert type
typedef AlertStyle =
{
	var id:String;				//Unique inside its section ('default', 'c', 'hell'...)
	var label:String;			//Name shown in the menu
	var images:Array<String>;	//Atlas of each type (Paths.getSparrowAtlas path). Mania uses one atlas per type.
	var keyPrefix:String;		//Prefix of its keys in ClientPrefs.alertColors ('' = the original alert, so old saves keep working)
	var types:Array<String>;	//Color keys: single, double, ...
	var labels:Array<String>;	//Names shown in the menu
	var prefixes:Array<String>;	//Frame-name prefix of each type in the xml
}

//One tab of the menu with its list of alert designs
typedef AlertSection =
{
	var id:String;
	var label:String;
	var styles:Array<AlertStyle>;
}

//Options > Alerts Color
//Tabs: ALERTS (default alert + ALERT-C/H/I/IM/M), GODI ALERTS (HELL / YELLOW) and MANIA (TR / TSD / TST). Every alert design has its own colors.
//Color wheel + brightness + hex code for every alert type or all of them at once.
//Colors are saved in ClientPrefs.alertColors and PlayState / EditorPlayState apply them to the alert sprites with applyToSprite().
//Which design shows up in game is decided by the chart events (KB_Alert_Corrupt, KB_Alerts_Yellow, KB_Alert_Mania...), the menu only picks what to recolor.
class AlertColorSubState extends MusicBeatSubstate
{
	//---------------- Shared with PlayState ----------------

	//The original alert (6 types). Its color keys have no prefix: 'single', 'double'...
	public static var TYPES:Array<String> = ['single', 'double', 'triple', 'quad', 'quintuple', 'sextuple'];
	static var TYPE_LABELS:Array<String> = ['SINGLE', 'DOUBLE', 'TRIPLE', 'QUAD', 'QUINTUPLE', 'SEXTUPLE'];
	public static inline var ALERT_IMAGE:String = 'hazard/qt-port/attack_alert_NEW';

	//Where the images (png + xml) are inside images/ (same paths PlayState loads them from)
	public static inline var ALERTS_FOLDER:String = 'hazard/qt-port/Alerts/';	//ALERT-C, ALERT-H, ALERT-I, ALERT-IM, ALERT-M
	public static inline var MANIA_FOLDER:String = 'hazard/qt-port/Mania/';	//Attack_alert_TR, Attack_alert_TSD, Attack_alert_TST
	public static inline var GODI_FOLDER:String = '';							//attack_alert_HELL, attack_alert_YELLOW (searched in GODI_SEARCH if not here)
	static var GODI_SEARCH:Array<String> = ['hazard/qt-port/godination/', 'hazard/', 'hazard/godination/', 'hazard/qt-port/', 'hazard/inhuman-port/', 'godination/'];

	//Tabs. To add another one (Mania...) add a section here with its styles.
	public static var SECTIONS:Array<AlertSection> = buildSections();

	static function makeStyle(id:String, label:String, images:Array<String>, keyPrefix:String, types:Array<String>, labels:Array<String>, prefixes:Array<String>):AlertStyle
	{
		return {id: id, label: label, images: images, keyPrefix: keyPrefix, types: types, labels: labels, prefixes: prefixes};
	}

	static function repeatImage(image:String, count:Int):Array<String>
	{
		return [for (i in 0...count) image];
	}

	static function buildSections():Array<AlertSection>
	{
		//Original alert
		var defaultPrefixes:Array<String> = [];
		for (t in TYPES) defaultPrefixes.push('kb_attack_animation_alert-' + t);
		//attack_alert_NEW.xml names the quintuple and sextuple frames Attack_alert-QN / Attack_alert-DS (there is no ...alert-quintuple / ...alert-sextuple), same as the Godi atlases
		defaultPrefixes[4] = 'Attack_alert-QN';
		defaultPrefixes[5] = 'Attack_alert-DS';
		var original:AlertStyle = makeStyle('default', 'DEFAULT', repeatImage(ALERT_IMAGE, TYPES.length), '', TYPES.copy(), TYPE_LABELS.copy(), defaultPrefixes);

		//ALERT-C/H/I/IM/M: AL_Left = single, AL_Down = double, AL_Right = triple, AL_Up = quad (AL_Idle shares the last frame of AL_Up)
		var alerts:Array<AlertStyle> = [original];
		for (n in ['C', 'H', 'I', 'IM', 'M'])
		{
			alerts.push(makeStyle(n.toLowerCase(), n, repeatImage(ALERTS_FOLDER + 'ALERT-' + n, 4), n.toLowerCase() + ':',
				['single', 'double', 'triple', 'quad'], ['SINGLE', 'DOUBLE', 'TRIPLE', 'QUAD'],
				['AL_Left', 'AL_Down', 'AL_Right', 'AL_Up']));
		}

		//Hell_alerts.zip: attack_alert_HELL / attack_alert_YELLOW (quintuple = Attack_alert-QN, sextuple = Attack_alert-DS)
		var godiPrefixes:Array<String> = [
			'kb_attack_animation_alert-single', 'kb_attack_animation_alert-double', 'kb_attack_animation_alert-triple',
			'kb_attack_animation_alert-quad', 'Attack_alert-QN', 'Attack_alert-DS'
		];
		var godi:Array<AlertStyle> = [];
		godi.push(makeStyle('hell', 'HELL', repeatImage(GODI_FOLDER + 'attack_alert_HELL', 6), 'godi_hell:', TYPES.copy(), TYPE_LABELS.copy(), godiPrefixes));
		godi.push(makeStyle('yellow', 'YELLOW', repeatImage(GODI_FOLDER + 'attack_alert_YELLOW', 6), 'godi_yellow:', TYPES.copy(), TYPE_LABELS.copy(), godiPrefixes));

		//Mania: one atlas per type (TR = single, TSD = double, TST = quad). Chart events: KB_Alert_Mania with 1 / 2 / 4
		var mania:Array<AlertStyle> = [
			makeStyle('mania', 'MANIA', [MANIA_FOLDER + 'Attack_alert_TR', MANIA_FOLDER + 'Attack_alert_TSD', MANIA_FOLDER + 'Attack_alert_TST'], 'mania:',
				['single', 'double', 'quad'], ['SINGLE', 'DOUBLE', 'QUAD'],
				['Attack_AlertTR', 'mkb-attack-alert-tsd', 'mkb-attack-alert-tst'])
		];

		return [
			{id: 'alerts', label: 'ALERTS', styles: alerts},
			{id: 'godi', label: 'GODI ALERTS', styles: godi},
			{id: 'mania', label: 'MANIA', styles: mania}
		];
	}

	public static function sectionById(id:String):AlertSection
	{
		for (s in SECTIONS) if(s.id == id) return s;
		return null;
	}

	//Atlas path of an image. If it is not where it should be (Godi alerts), looks in the usual hazard folders.
	public static function findAtlas(path:String):String
	{
		try
		{
			if(Paths.image(path) != null) return path;
			var base:String = path.substr(path.lastIndexOf('/') + 1);
			for (f in GODI_SEARCH)
				if(Paths.image(f + base) != null) return f + base;
		}
		catch(e:Dynamic) {}
		return path;
	}

	//Untouched copy of every alert image, so it can be recolored again without losing the original
	static var originals:Map<String, BitmapData> = new Map<String, BitmapData>();
	//How much a design has to be brightened so dark designs (ALERT-C) reach the chosen brightness
	static var valueScales:Map<String, Float> = new Map<String, Float>();

	public static function parseHex(hex:String):Null<FlxColor>
	{
		var rgb:Int = hexToRGB(hex);
		if(rgb < 0) return null;
		return FlxColor.fromInt(0xFF000000 | rgb);
	}

	//'#RRGGBB' -> 0xRRGGBB  (-1 if invalid)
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

	//Saved hex of a type of a design ('' = original)
	public static function styleHex(style:AlertStyle, type:String):String
	{
		var key:String = style.keyPrefix + type;
		if(ClientPrefs.alertColors != null && ClientPrefs.alertColors.exists(key))
		{
			var hex:String = ClientPrefs.alertColors.get(key);
			if(hexToRGB(hex) >= 0) return hex;
			return '';
		}
		//Old setting (there used to be one color for every alert)
		if(style.keyPrefix == '' && hexToRGB(ClientPrefs.alertColorHex) >= 0) return ClientPrefs.alertColorHex;
		return '';
	}

	//Saved hex of an alert type of the original alert ('' = original)
	public static function typeHex(type:String):String
	{
		return styleHex(SECTIONS[0].styles[0], type);
	}

	//Index of the type a frame belongs to (-1 if none). 'kb_attack_animation_alert-quad0003' -> 3, 'AL_Up0002' -> 3
	static function frameTypeIndex(style:AlertStyle, name:String):Int
	{
		if(name == null) return -1;
		var n:String = name.toLowerCase();
		if(n.indexOf('al_idle') == 0) return style.types.length - 1; //Same pixels as the last frame of AL_Up
		for (i in 0...style.prefixes.length)
			if(n.indexOf(style.prefixes[i].toLowerCase()) >= 0) return i;
		return -1;
	}

	//'kb_attack_animation_alert-quintuple0003' -> 'quintuple' (original alert)
	public static function typeOfFrame(name:String):String
	{
		var style:AlertStyle = SECTIONS[0].styles[0];
		var i:Int = frameTypeIndex(style, name);
		return i < 0 ? null : style.types[i];
	}

	//Which design a sprite uses: by its image name, or by its frame names
	static function styleOfSprite(key:String, frames:FlxFramesCollection):AlertStyle
	{
		var k:String = key.replace('\\', '/');
		if(k.endsWith('.png')) k = k.substr(0, k.length - 4);
		for (sec in SECTIONS)
		{
			for (st in sec.styles)
			{
				for (img in st.images)
				{
					var base:String = img.substr(img.lastIndexOf('/') + 1);
					if(k == base || k.endsWith('/' + base)) return st;
				}
			}
		}
		if(frames != null)
		{
			for (sec in SECTIONS)
				for (st in sec.styles)
					for (frame in frames.frames)
						if(frame != null && frameTypeIndex(st, frame.name) >= 0) return st;
		}
		return null;
	}

	//Brightness of the colored pixels of an image. Dark designs get a boost so the chosen color looks like the chosen color.
	static function valueScale(key:String, bmp:BitmapData):Float
	{
		if(valueScales.exists(key)) return valueScales.get(key);

		var hist:Array<Int> = [for (i in 0...256) 0];
		var total:Int = 0;
		var y:Int = 0;
		while(y < bmp.height)
		{
			var x:Int = 0;
			while(x < bmp.width)
			{
				var p:Int = bmp.getPixel32(x, y);
				if(((p >> 24) & 0xFF) >= 200)
				{
					var r:Int = (p >> 16) & 0xFF;
					var g:Int = (p >> 8) & 0xFF;
					var b:Int = p & 0xFF;
					var max:Int = r > g ? r : g;
					if(b > max) max = b;
					var min:Int = r < g ? r : g;
					if(b < min) min = b;
					if(max > 0 && max - min >= 8) { hist[max]++; total++; }
				}
				x += 3;
			}
			y += 3;
		}

		var scale:Float = 1;
		if(total > 50)
		{
			var goal:Int = Std.int(total * 0.97);
			var acc:Int = 0;
			var peak:Int = 255;
			for (i in 0...256)
			{
				acc += hist[i];
				if(acc >= goal) { peak = i; break; }
			}
			if(peak > 24 && peak < 255) scale = Math.min(4, 255 / peak);
		}
		valueScales.set(key, scale);
		return scale;
	}

	//Changes the hue of the colored parts and keeps shading, highlights and black/gray/white outlines
	public static function recolorRect(bmp:BitmapData, rx:Int, ry:Int, rw:Int, rh:Int, target:FlxColor, vScale:Float = 1):Void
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
				if(max == 0 || max - min < 8) continue; //Black / gray / white (outlines, text): untouched

				var s:Float = (max - min) / max;
				var v:Float = Math.min(1, (max / 255) * vScale);
				bmp.setPixel32(x, y, hsvToARGB(th, s * ts, v * tv, a));
			}
		}
		bmp.unlock();
	}

	public static function recolorBitmap(bmp:BitmapData, target:FlxColor, vScale:Float = 1):Void
	{
		recolorRect(bmp, 0, 0, bmp.width, bmp.height, target, vScale);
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

	//PlayState: applies each type's color to an alert (from PlayState or Lua), or restores its original colors.
	//Works with any design (default, ALERT-C..., HELL, YELLOW): it is detected from the image name / frame names.
	public static function applyToSprite(spr:FlxSprite):Void
	{
		try
		{
			if(spr == null || spr.graphic == null) return;
			var graphic:FlxGraphic = spr.graphic;
			if(graphic.bitmap == null || graphic.key == null) return;

			var style:AlertStyle = styleOfSprite(graphic.key, spr.frames);
			if(style == null) return;

			var any:Bool = false;
			for (t in style.types) if(styleHex(style, t) != '') any = true;

			var original:BitmapData = originals.get(graphic.key);
			if(original == null)
			{
				if(!any) return; //Never recolored and no colors chosen: nothing to do
				original = graphic.bitmap.clone();
				originals.set(graphic.key, original);
			}
			graphic.bitmap.copyPixels(original, original.rect, new Point(0, 0));
			if(!any) return;

			var vScale:Float = valueScale(graphic.key, original);
			var matched:Int = 0;
			var done:Array<String> = [];
			if(spr.frames != null)
			{
				for (frame in spr.frames.frames)
				{
					if(frame == null || frame.frame == null) continue;
					var ti:Int = frameTypeIndex(style, frame.name);
					if(ti < 0) continue;
					matched++;
					var c:Null<FlxColor> = parseHex(styleHex(style, style.types[ti]));
					if(c == null) continue;

					var fx:Int = Std.int(frame.frame.x);
					var fy:Int = Std.int(frame.frame.y);
					var fw:Int = Std.int(frame.frame.width);
					var fh:Int = Std.int(frame.frame.height);
					var id:String = fx + ',' + fy + ',' + fw + ',' + fh;
					if(done.indexOf(id) >= 0) continue;
					done.push(id);
					recolorRect(graphic.bitmap, fx, fy, fw, fh, c, vScale);
				}
			}

			//No animation names: use the single color for the whole image
			if(matched == 0)
			{
				var single:Null<FlxColor> = parseHex(styleHex(style, style.types[0]));
				if(single != null) recolorBitmap(graphic.bitmap, single, vScale);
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
	static inline var MAX_FRAMES:Int = 12;
	static inline var FRAME_TIME:Float = 1 / 24;
	static inline var HOLD_TIME:Float = 0.35;

	static var lastSec:Int = 0;				//Remembered while the game is open
	static var lastStyles:Array<Int> = [];

	var secIdx:Int = 0;				//Tab
	var styleIdx:Array<Int> = [];	//Chosen design of every tab
	var sel:Int = 0; //0 = all, 1..N = types[sel - 1] of the chosen design
	var hue:Float = 0;
	var sat:Float = 0.8;
	var bri:Float = 1;

	var secTexts:Array<FlxText> = [];
	var secLine:FlxSprite;
	var styleLabel:FlxText;
	var styleTexts:Array<FlxText> = [];
	var styleLine:FlxSprite;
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

	//Animated preview
	var canvas:BitmapData;
	var canvasSpr:FlxSprite;
	var previews:Map<String, AlertPreviewData> = new Map<String, AlertPreviewData>(); //Frames of every design (loaded when it is first shown)
	var animType:Int = 0;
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

		//Move the old single color to every type
		if(ClientPrefs.alertColors == null) ClientPrefs.alertColors = new Map<String, String>();
		if(hexToRGB(ClientPrefs.alertColorHex) >= 0)
		{
			for (t in TYPES)
				if(!ClientPrefs.alertColors.exists(t)) ClientPrefs.alertColors.set(t, ClientPrefs.alertColorHex);
		}
		ClientPrefs.alertColorHex = '';

		//Tab and design of the last time
		for (i in 0...SECTIONS.length)
			styleIdx.push((i < lastStyles.length && lastStyles[i] < SECTIONS[i].styles.length) ? lastStyles[i] : 0);

		var bg:FlxSprite = new FlxSprite().loadGraphic(Paths.image('menuDesat'));
		bg.color = 0xFFea71fd;
		bg.screenCenter();
		bg.antialiasing = ClientPrefs.globalAntialiasing;
		addSpr(bg);
		addSpr(makeText(WHEEL_X, 12, "ALERTS COLOR", 34));

		//Tabs: ALERTS  GODI ALERTS
		var sx:Float = WHEEL_X + 320;
		for (sec in SECTIONS)
		{
			var stxt:FlxText = makeText(sx, 16, sec.label, 26);
			addSpr(stxt);
			secTexts.push(stxt);
			sx += stxt.width + 34;
		}
		secLine = new FlxSprite(WHEEL_X, 48).makeGraphic(10, 3, FlxColor.WHITE, true);
		addSpr(secLine);

		//Design selector (rebuilt for every tab) and type selector (rebuilt for every design)
		styleLabel = makeText(WHEEL_X, 60, "ALERT:", 20);
		styleLabel.alpha = 0.6;
		addSpr(styleLabel);
		styleLine = new FlxSprite(WHEEL_X, 86).makeGraphic(10, 3, FlxColor.WHITE, true);
		addSpr(styleLine);
		typeLine = new FlxSprite(WHEEL_X, 126).makeGraphic(10, 3, FlxColor.WHITE, true);
		addSpr(typeLine);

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

		//Animated preview
		addSpr(new FlxSprite(PREVIEW_X, PREVIEW_Y).makeGraphic(CANVAS_W, CANVAS_H, 0xFF161616, true));
		canvas = new BitmapData(CANVAS_W, CANVAS_H, true, 0);
		canvasSpr = new FlxSprite(PREVIEW_X, PREVIEW_Y).loadGraphic(FlxGraphic.fromBitmapData(canvas, false, null, false));
		canvasSpr.antialiasing = ClientPrefs.globalAntialiasing;
		addSpr(canvasSpr);
		playingText = makeText(PREVIEW_X + 10, PREVIEW_Y + 8, "", 18);
		playingText.alpha = 0.6;
		addSpr(playingText);

		//Current color + hex code
		addSpr(makeText(PREVIEW_X, 538, "HEX", 28));
		swatch = new FlxSprite(PREVIEW_X + 80, 532).makeGraphic(44, 44, FlxColor.WHITE, true);
		addSpr(swatch);
		hexBox = new FlxSprite(PREVIEW_X + 140, 530).makeGraphic(250, 48, 0xFF2A2A2A, true);
		addSpr(hexBox);
		hexText = makeText(PREVIEW_X + 152, 538, "", 32);
		addSpr(hexText);

		resetText = makeText(PREVIEW_X + 410, 538, "RESET (R)", 28);
		addSpr(resetText);

		var hint:FlxText = makeText(WHEEL_X, FlxG.height - 60, "Q / E: tab   Z / X or CLICK: alert design   TAB / SHIFT+TAB or CLICK: alert type   MOUSE: wheel and brightness\nLEFT/RIGHT: hue   UP/DOWN: brightness   ENTER or CLICK the box: type hex   R: reset   ESC: save and exit", 18);
		hint.alpha = 0.6;
		addSpr(hint);

		oldMouseVisible = FlxG.mouse.visible;
		FlxG.mouse.visible = true;

		setSection(lastSec < SECTIONS.length ? lastSec : 0);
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

	function clearTexts(list:Array<FlxText>):Void
	{
		for (t in list)
		{
			remove(t, true);
			t.destroy();
		}
		list.resize(0);
	}

	function curStyle():AlertStyle
	{
		return SECTIONS[secIdx].styles[styleIdx[secIdx]];
	}

	//Copies the frames of every alert type of a design (from the original image). Loaded the first time the design is shown.
	function previewOf(style:AlertStyle):AlertPreviewData
	{
		var d:AlertPreviewData = previews.get(style.id + style.keyPrefix);
		if(d != null) return d;
		d = new AlertPreviewData();
		previews.set(style.id + style.keyPrefix, d);

		var atlases:Map<String, flixel.graphics.frames.FlxAtlasFrames> = new Map<String, flixel.graphics.frames.FlxAtlasFrames>();

		for (t in 0...style.types.length)
		{
			var srcList:Array<BitmapData> = [];
			var bmpList:Array<BitmapData> = [];
			var offXList:Array<Int> = [];
			var offYList:Array<Int> = [];
			var w:Int = 0;
			var h:Int = 0;
			var vs:Float = 1;

			var path:String = style.images[t];
			var alertFrames:flixel.graphics.frames.FlxAtlasFrames = atlases.get(path);
			if(alertFrames == null && !atlases.exists(path))
			{
				try { alertFrames = Paths.getSparrowAtlas(findAtlas(path)); } catch(e:Dynamic) {}
				atlases.set(path, alertFrames);
			}

			if(alertFrames != null)
			{
				for (i in 0...MAX_FRAMES)
				{
					var frame = alertFrames.getByName(style.prefixes[t] + StringTools.lpad(Std.string(i), '0', 4));
					if(frame == null || frame.parent == null || frame.parent.bitmap == null) break;

					var src:BitmapData = frame.parent.bitmap;
					if(frame.parent.key != null)
					{
						if(originals.exists(frame.parent.key)) src = originals.get(frame.parent.key);
						vs = valueScale(frame.parent.key, src);
					}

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

			d.src.push(srcList);
			d.bmp.push(bmpList);
			d.offX.push(offXList);
			d.offY.push(offYList);
			d.w.push(w);
			d.h.push(h);
			d.vScale.push(vs);
			d.dirty.push(true);
		}
		return d;
	}

	//Recolors the frames of a type (only when they are about to be shown)
	function prepareType(d:AlertPreviewData, style:AlertStyle, t:Int):Void
	{
		if(!d.dirty[t]) return;
		d.dirty[t] = false;
		var c:Null<FlxColor> = parseHex(styleHex(style, style.types[t]));
		for (i in 0...d.src[t].length)
		{
			var src:BitmapData = d.src[t][i];
			var dst:BitmapData = d.bmp[t][i];
			dst.copyPixels(src, src.rect, new Point(0, 0));
			if(c != null) recolorBitmap(dst, c, d.vScale[t]);
		}
	}

	function drawCanvas():Void
	{
		canvas.fillRect(canvas.rect, 0);
		var style:AlertStyle = curStyle();
		if(animType < 0 || animType >= style.types.length) return;

		var d:AlertPreviewData = previewOf(style);
		var list:Array<BitmapData> = d.bmp[animType];
		if(list.length == 0)
		{
			playingText.text = "IMAGE NOT FOUND\n" + style.images[animType];
			return;
		}
		prepareType(d, style, animType);

		var i:Int = animFrame;
		if(i >= list.length) i = list.length - 1;
		var baseX:Int = Std.int((CANVAS_W - d.w[animType]) / 2);
		var baseY:Int = Std.int((CANVAS_H - d.h[animType]) / 2);
		canvas.copyPixels(list[i], list[i].rect, new Point(baseX + d.offX[animType][i], baseY + d.offY[animType][i]), null, null, true);
		playingText.text = SECTIONS[secIdx].label + " / " + style.label + " / " + style.labels[animType];
	}

	//Frames of the type that is playing
	function animFrameCount():Int
	{
		var style:AlertStyle = curStyle();
		if(animType < 0 || animType >= style.types.length) return 1;
		var n:Int = previewOf(style).bmp[animType].length;
		return n < 1 ? 1 : n;
	}

	//Looping animation: the chosen type, or every type of the design one after another on ALL
	function updateAnimation(elapsed:Float):Void
	{
		animTimer += elapsed;
		var changed:Bool = false;
		while(true)
		{
			var count:Int = animFrameCount();
			var wait:Float = (animFrame >= count - 1) ? HOLD_TIME : FRAME_TIME;
			if(animTimer < wait) break;
			animTimer -= wait;
			animFrame++;
			if(animFrame >= count)
			{
				animFrame = 0;
				if(sel == 0) animType = (animType + 1) % curStyle().types.length;
			}
			changed = true;
		}
		if(changed) drawCanvas();
	}

	function selectedTypes():Array<Int>
	{
		if(sel == 0) return [for (i in 0...curStyle().types.length) i];
		return [sel - 1];
	}

	//Tab: ALERTS / GODI ALERTS
	function setSection(newSec:Int):Void
	{
		secIdx = newSec;
		for (i in 0...secTexts.length) secTexts[i].alpha = (i == secIdx) ? 1 : 0.4;
		var active:FlxText = secTexts[secIdx];
		secLine.x = active.x;
		secLine.setGraphicSize(Std.int(active.width), 3);
		secLine.updateHitbox();

		clearTexts(styleTexts);
		var x:Float = styleLabel.x + styleLabel.width + 20;
		for (st in SECTIONS[secIdx].styles)
		{
			var txt:FlxText = makeText(x, 60, st.label, 22);
			addSpr(txt);
			styleTexts.push(txt);
			x += txt.width + 24;
		}
		setStyle(styleIdx[secIdx]);
	}

	//Alert design of the tab. It is also the one the game uses.
	function setStyle(newStyle:Int):Void
	{
		styleIdx[secIdx] = newStyle;
		lastSec = secIdx;
		lastStyles = styleIdx.copy();
		for (i in 0...styleTexts.length) styleTexts[i].alpha = (i == newStyle) ? 1 : 0.4;
		var active:FlxText = styleTexts[newStyle];
		styleLine.x = active.x;
		styleLine.setGraphicSize(Std.int(active.width), 3);
		styleLine.updateHitbox();

		//Type selector: ALL SINGLE DOUBLE ...
		clearTexts(typeTexts);
		var tx:Float = WHEEL_X;
		var names:Array<String> = ['ALL'].concat(curStyle().labels);
		for (i in 0...names.length)
		{
			var txt:FlxText = makeText(tx, 96, names[i], 24);
			addSpr(txt);
			typeTexts.push(txt);
			tx += txt.width + 26;
		}
		setSelection(0);
	}

	function setSelection(newSel:Int):Void
	{
		sel = newSel;
		var style:AlertStyle = curStyle();
		for (i in 0...typeTexts.length) typeTexts[i].alpha = (i == sel) ? 1 : 0.4;
		var active:FlxText = typeTexts[sel];
		typeLine.x = active.x;
		typeLine.setGraphicSize(Std.int(active.width), 3);
		typeLine.updateHitbox();

		//Move the wheel to the chosen alert's color (if it has one)
		var types:Array<Int> = selectedTypes();
		var c:Null<FlxColor> = null;
		for (t in types)
		{
			c = parseHex(styleHex(style, style.types[t]));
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
		var style:AlertStyle = curStyle();
		var d:AlertPreviewData = previewOf(style);
		for (t in selectedTypes())
		{
			var key:String = style.keyPrefix + style.types[t];
			if(hex == '') ClientPrefs.alertColors.remove(key);
			else ClientPrefs.alertColors.set(key, hex);
			d.dirty[t] = true;
		}
	}

	//Wheel, brightness or hue changed
	function colorChanged():Void
	{
		setSelectedColor(toHex(FlxColor.fromHSB(hue, sat, bri)));
		updateAll();
	}

	function updateAll():Void
	{
		//Wheel cursor
		var radius:Float = WHEEL_SIZE / 2;
		var ang:Float = hue * Math.PI / 180;
		wheelCursor.x = WHEEL_X + radius + Math.cos(ang) * sat * radius - wheelCursor.width / 2;
		wheelCursor.y = WHEEL_Y + radius + Math.sin(ang) * sat * radius - wheelCursor.height / 2;

		//Brightness bar gradient
		for (y in 0...SLIDER_H)
			sliderBmp.fillRect(new Rectangle(0, y, SLIDER_W, 1), FlxColor.fromHSB(hue, sat, 1 - (y / (SLIDER_H - 1))));
		sliderCursor.y = SLIDER_Y + (1 - bri) * SLIDER_H - sliderCursor.height / 2;

		//Hex text and swatch
		var style:AlertStyle = curStyle();
		var types:Array<Int> = selectedTypes();
		var firstHex:String = styleHex(style, style.types[types[0]]);
		var mixed:Bool = false;
		for (t in types) if(styleHex(style, style.types[t]) != firstHex) mixed = true;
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

	function cycle(value:Int, step:Int, count:Int):Int
	{
		var n:Int = value + step;
		if(n < 0) n = count - 1;
		if(n >= count) n = 0;
		return n;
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
			var clickedSec:Int = -1;
			var clickedStyle:Int = -1;
			var clickedType:Int = -1;
			for (i in 0...secTexts.length) if(inRect(secTexts[i], mx, my)) clickedSec = i;
			for (i in 0...styleTexts.length) if(inRect(styleTexts[i], mx, my)) clickedStyle = i;
			for (i in 0...typeTexts.length) if(inRect(typeTexts[i], mx, my)) clickedType = i;

			if(clickedSec >= 0) { FlxG.sound.play(Paths.sound('scrollMenu'), 0.4); setSection(clickedSec); }
			else if(clickedStyle >= 0) { FlxG.sound.play(Paths.sound('scrollMenu'), 0.4); setStyle(clickedStyle); }
			else if(clickedType >= 0) { FlxG.sound.play(Paths.sound('scrollMenu'), 0.4); setSelection(clickedType); }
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

		if(FlxG.keys.justPressed.Q || FlxG.keys.justPressed.E)
		{
			FlxG.sound.play(Paths.sound('scrollMenu'), 0.4);
			setSection(cycle(secIdx, FlxG.keys.justPressed.Q ? -1 : 1, SECTIONS.length));
		}
		else if(FlxG.keys.justPressed.Z || FlxG.keys.justPressed.X)
		{
			FlxG.sound.play(Paths.sound('scrollMenu'), 0.4);
			setStyle(cycle(styleIdx[secIdx], FlxG.keys.justPressed.Z ? -1 : 1, SECTIONS[secIdx].styles.length));
		}
		else if(FlxG.keys.justPressed.TAB)
		{
			FlxG.sound.play(Paths.sound('scrollMenu'), 0.4);
			setSelection(cycle(sel, FlxG.keys.pressed.SHIFT ? -1 : 1, typeTexts.length));
		}
		else if(FlxG.keys.justPressed.ENTER) startEditing();
		else if(FlxG.keys.justPressed.R) resetColor();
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

	override function destroy()
	{
		for (d in previews) d.dispose();
		previews = new Map<String, AlertPreviewData>();
		super.destroy();
	}
}

//Frames of one alert design for the preview
private class AlertPreviewData
{
	public var src:Array<Array<BitmapData>> = [];	//Original frames of every type
	public var bmp:Array<Array<BitmapData>> = [];	//Recolored frames
	public var offX:Array<Array<Int>> = [];
	public var offY:Array<Array<Int>> = [];
	public var w:Array<Int> = [];
	public var h:Array<Int> = [];
	public var dirty:Array<Bool> = [];
	public var vScale:Array<Float> = [];

	public function new() {}

	public function dispose():Void
	{
		for (l in src) for (b in l) b.dispose();
		for (l in bmp) for (b in l) b.dispose();
		src = [];
		bmp = [];
	}
}

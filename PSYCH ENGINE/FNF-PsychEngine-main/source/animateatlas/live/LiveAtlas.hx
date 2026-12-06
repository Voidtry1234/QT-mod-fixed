package animateatlas.live;

import flixel.graphics.FlxGraphic;
import flixel.graphics.frames.FlxFramesCollection;
import flixel.math.FlxMatrix;
import flixel.math.FlxPoint;
import flixel.math.FlxRect;
import haxe.Json;
import openfl.utils.AssetType;

using StringTools;

/**
 * Lightweight Adobe Animate texture atlas (the "optimized" JSON made by Animate 2019+: AN / SD / TL / L / FR / E / SI / ASI / M3D,
 * with spritemap1.json + spritemap1.png).
 *
 * Nothing is baked. The only big thing in memory is the spritemap texture, which goes through Paths.image() so Paths tracks, uploads
 * and frees it like any other image. The timeline is drawn live by LiveSprite, piece by piece, straight from that texture.
 *
 * Supported: graphic / movieclip symbol instances (loop, play once, single frame), nested symbols, rotated spritemap sprites,
 * animations by frame label. NOT supported (yet): masks/clipping layers, color effects, filters, several spritemaps (spritemap2...).
 */

/** One sprite of the spritemap. */
class LivePiece
{
	public var frame:flixel.graphics.frames.FlxFrame;
	/** upright size (already swapped when the sprite is stored rotated in the spritemap) */
	public var w:Float = 0;
	public var h:Float = 0;
	/** maps the packed rectangle of the spritemap to the upright sprite (identity, or a -90 degree turn for rotated ones) */
	public var base:FlxMatrix;

	public function new() {}
}

/** Something placed on a layer frame: either a spritemap sprite or an instance of another symbol. */
class LiveElement
{
	public var piece:LivePiece = null;
	public var symbol:LiveSymbol = null;
	public var matrix:FlxMatrix;
	/** 0 = loop, 1 = play once, 2 = single frame */
	public var loop:Int = 0;
	public var firstFrame:Int = 0;

	public function new() {}
}

class LiveLayerFrame
{
	public var start:Int = 0;
	public var duration:Int = 1;
	public var elements:Array<LiveElement> = [];

	public function new() {}
}

class LiveLayer
{
	/** indexed by timeline frame, so finding what is on screen is one array read */
	public var frames:Array<LiveLayerFrame> = [];

	public function new() {}
}

class LiveSymbol
{
	public var name:String;
	public var length:Int = 1;
	/** first layer = top layer (drawn last) */
	public var layers:Array<LiveLayer> = [];

	public function new(name:String)
	{
		this.name = name;
	}
}

class LiveLabel
{
	public var name:String;
	/** first frame in the root timeline */
	public var start:Int = 0;
	public var length:Int = 1;
	/** index of its first frame inside LiveAtlas.frames */
	public var base:Int = 0;

	public function new() {}
}

class LiveAtlas
{
	static var cache:Map<String, LiveAtlas> = new Map<String, LiveAtlas>();
	static var stack:Array<FlxMatrix> = [];

	public var key:String;
	public var graphic:FlxGraphic;
	/** one tiny frame per timeline frame of every label (no pixels); LiveSprite uses it so FlxAnimationController keeps working */
	public var frames:FlxFramesCollection;
	public var root:LiveSymbol;
	public var labels:Map<String, LiveLabel> = new Map<String, LiveLabel>();
	public var labelNames:Array<String> = [];
	/** index in `frames` -> frame of the root timeline to draw */
	public var rootFrames:Array<Int> = [];
	/** top-left corner and size of the area that contains every frame of every label (the sprite's frame size) */
	public var boundsX:Float = 0;
	public var boundsY:Float = 0;
	public var width:Int = 1;
	public var height:Int = 1;

	function new() {}

	// ------------------------------------------------------------------ public API

	public static function supports(key:String):Bool
	{
		return Paths.fileExists('images/$key/spritemap1.json', AssetType.TEXT) && Paths.fileExists('images/$key/Animation.json', AssetType.TEXT);
	}

	/** Shared by every character that uses the same atlas. Rebuilt on its own if Paths already freed the spritemap. */
	public static function get(key:String):LiveAtlas
	{
		var a:LiveAtlas = cache.get(key);
		if (a != null && a.isAlive())
			return a;
		cache.remove(key);
		a = null;
		try
		{
			a = load(key);
		}
		catch (e:Dynamic)
		{
			trace('[LiveAtlas] could not load "$key": $e');
		}
		if (a != null)
			cache.set(key, a);
		return a;
	}

	public static function clearCache():Void
	{
		cache = new Map<String, LiveAtlas>();
	}

	public function isAlive():Bool
	{
		return graphic != null && graphic.bitmap != null;
	}

	/**
	 * Walks one frame of a symbol, calling `cb` for every spritemap sprite in drawing order with its full transform (without the sprite's
	 * own `base`). The matrix passed to `cb` is reused: use it right away, do not keep it.
	 */
	public static function traverse(sym:LiveSymbol, frame:Int, parent:FlxMatrix, depth:Int, cb:LivePiece->FlxMatrix->Void):Void
	{
		if (depth > 32)
			return; // a symbol that contains itself would never end
		while (stack.length <= depth)
			stack.push(new FlxMatrix());
		var m:FlxMatrix = stack[depth];

		var li:Int = sym.layers.length;
		while (--li >= 0)
		{
			var layerFrames:Array<LiveLayerFrame> = sym.layers[li].frames;
			if (frame < 0 || frame >= layerFrames.length)
				continue;
			var lf:LiveLayerFrame = layerFrames[frame];
			if (lf == null)
				continue;

			for (el in lf.elements)
			{
				m.copyFrom(el.matrix);
				m.concat(parent);
				if (el.piece != null)
				{
					cb(el.piece, m);
				}
				else
				{
					var child:LiveSymbol = el.symbol;
					var n:Int = child.length;
					var off:Int = frame - lf.start;
					var cf:Int;
					if (el.loop == 2)
						cf = el.firstFrame;
					else if (el.loop == 1)
						cf = el.firstFrame + off;
					else
						cf = (el.firstFrame + off) % n;
					if (cf >= n)
						cf = n - 1;
					if (cf < 0)
						cf = 0;
					traverse(child, cf, m, depth + 1, cb);
				}
			}
		}
	}

	// ------------------------------------------------------------------ loading

	static function load(key:String):LiveAtlas
	{
		var graphic:FlxGraphic = Paths.image('$key/spritemap1');
		if (graphic == null)
		{
			trace('[LiveAtlas] spritemap1.png not found for "$key"');
			return null;
		}

		var animJson:Dynamic = Json.parse(clean(Paths.getTextFromFile('images/$key/Animation.json')));
		var mapJson:Dynamic = Json.parse(clean(Paths.getTextFromFile('images/$key/spritemap1.json')));
		if (animJson.AN == null || animJson.SD == null || mapJson.ATLAS == null)
		{
			trace('[LiveAtlas] "$key" is not an optimized Animate atlas (needs AN / SD in Animation.json)');
			return null;
		}

		var a:LiveAtlas = new LiveAtlas();
		a.key = key;
		a.graphic = graphic;

		// 1) spritemap sprites. Only FlxFrame objects (rectangles into the texture), no pixels are copied.
		var sheet:FlxFramesCollection = new FlxFramesCollection(graphic, FlxFrameCollectionType.IMAGE);
		var pieces:Map<String, LivePiece> = new Map<String, LivePiece>();
		var sprites:Array<Dynamic> = mapJson.ATLAS.SPRITES;
		for (s in sprites)
		{
			var sp:Dynamic = s.SPRITE;
			var name:String = Std.string(sp.name);
			var x:Float = num(sp.x);
			var y:Float = num(sp.y);
			var w:Float = num(sp.w);
			var h:Float = num(sp.h);
			var piece:LivePiece = new LivePiece();
			// x, y, w, h describe the rectangle exactly as it is packed in the spritemap
			piece.frame = sheet.addAtlasFrame(new FlxRect(x, y, w, h), new FlxPoint(w, h), new FlxPoint(0, 0), name);
			if (sp.rotated == true)
			{
				// stored turned 90 degrees clockwise: turn it back counter-clockwise (verified against the real atlas)
				piece.w = h;
				piece.h = w;
				piece.base = new FlxMatrix(0, -1, 1, 0, 0, w);
			}
			else
			{
				piece.w = w;
				piece.h = h;
				piece.base = new FlxMatrix();
			}
			pieces.set(name, piece);
		}

		// 2) symbols (created empty first so they can reference each other in any order)
		var symbols:Map<String, LiveSymbol> = new Map<String, LiveSymbol>();
		var defs:Array<Dynamic> = animJson.SD.S;
		for (d in defs)
		{
			var n:String = Std.string(d.SN);
			symbols.set(n, new LiveSymbol(n));
		}
		for (d in defs)
			parseTimeline(symbols.get(Std.string(d.SN)), d.TL, symbols, pieces, null);

		// 3) main timeline (+ frame labels)
		a.root = new LiveSymbol(Std.string(animJson.AN.SN));
		parseTimeline(a.root, animJson.AN.TL, symbols, pieces, a);
		if (a.labelNames.length == 0)
		{
			trace('[LiveAtlas] "$key" has no frame labels in its main timeline, nothing to play');
			return null;
		}

		// 4) area that contains every frame of every label
		var minX:Float = 1e9;
		var minY:Float = 1e9;
		var maxX:Float = -1e9;
		var maxY:Float = -1e9;
		var identity:FlxMatrix = new FlxMatrix();
		var grow = function(p:LivePiece, m:FlxMatrix):Void
		{
			for (i in 0...4)
			{
				var cx:Float = (i == 1 || i == 2) ? p.w : 0;
				var cy:Float = (i >= 2) ? p.h : 0;
				var tx:Float = m.a * cx + m.c * cy + m.tx;
				var ty:Float = m.b * cx + m.d * cy + m.ty;
				if (tx < minX) minX = tx;
				if (ty < minY) minY = ty;
				if (tx > maxX) maxX = tx;
				if (ty > maxY) maxY = ty;
			}
		};
		for (name in a.labelNames)
		{
			var l:LiveLabel = a.labels.get(name);
			for (i in 0...l.length)
				traverse(a.root, l.start + i, identity, 0, grow);
		}
		if (maxX < minX)
		{
			minX = 0;
			minY = 0;
			maxX = 1;
			maxY = 1;
		}
		a.boundsX = Math.floor(minX);
		a.boundsY = Math.floor(minY);
		a.width = Std.int(Math.max(1, Math.ceil(maxX) - a.boundsX));
		a.height = Std.int(Math.max(1, Math.ceil(maxY) - a.boundsY));

		// 5) one empty frame per timeline frame, so the normal flixel animation controller can play them
		var coll:FlxFramesCollection = new FlxFramesCollection(graphic, FlxFrameCollectionType.IMAGE);
		for (name in a.labelNames)
		{
			var l:LiveLabel = a.labels.get(name);
			l.base = a.rootFrames.length;
			for (i in 0...l.length)
			{
				coll.addAtlasFrame(new FlxRect(0, 0, 1, 1), new FlxPoint(a.width, a.height), new FlxPoint(0, 0), name + StringTools.lpad(Std.string(i), '0', 4));
				a.rootFrames.push(l.start + i);
			}
		}
		a.frames = coll;

		trace('[LiveAtlas] "$key": ${a.labelNames.length} labels, ${a.rootFrames.length} frames, ${a.width}x${a.height}, spritemap ${graphic.width}x${graphic.height}');
		return a;
	}

	static function parseTimeline(sym:LiveSymbol, tl:Dynamic, symbols:Map<String, LiveSymbol>, pieces:Map<String, LivePiece>, owner:LiveAtlas):Void
	{
		var length:Int = 1;
		var raw:Array<Array<LiveLayerFrame>> = [];
		var layersJson:Array<Dynamic> = tl.L;
		for (layerJson in layersJson)
		{
			var list:Array<LiveLayerFrame> = [];
			var frs:Array<Dynamic> = layerJson.FR;
			for (fr in frs)
			{
				var lf:LiveLayerFrame = new LiveLayerFrame();
				lf.start = Std.int(num(fr.I));
				lf.duration = Std.int(num(fr.DU));
				if (lf.duration < 1)
					lf.duration = 1;
				var els:Array<Dynamic> = fr.E;
				if (els != null)
				{
					for (e in els)
					{
						var el:LiveElement = parseElement(e, symbols, pieces);
						if (el != null)
							lf.elements.push(el);
					}
				}
				if (lf.start + lf.duration > length)
					length = lf.start + lf.duration;
				if (owner != null)
				{
					var label:Dynamic = Reflect.field(fr, 'N');
					if (label != null)
						owner.addLabel(Std.string(label), lf.start, lf.duration);
				}
				list.push(lf);
			}
			raw.push(list);
		}

		sym.length = length;
		for (list in raw)
		{
			var layer:LiveLayer = new LiveLayer();
			for (i in 0...length)
				layer.frames.push(null);
			for (lf in list)
				for (i in lf.start...(lf.start + lf.duration))
					if (i < length)
						layer.frames[i] = lf;
			sym.layers.push(layer);
		}
	}

	static function parseElement(e:Dynamic, symbols:Map<String, LiveSymbol>, pieces:Map<String, LivePiece>):LiveElement
	{
		var asi:Dynamic = e.ASI;
		if (asi != null)
		{
			var piece:LivePiece = pieces.get(Std.string(asi.N));
			if (piece == null)
				return null;
			var el:LiveElement = new LiveElement();
			el.piece = piece;
			el.matrix = toMatrix(asi.M3D);
			return el;
		}
		var si:Dynamic = e.SI;
		if (si != null)
		{
			var sym:LiveSymbol = symbols.get(Std.string(si.SN));
			if (sym == null)
				return null;
			var el:LiveElement = new LiveElement();
			el.symbol = sym;
			el.matrix = toMatrix(si.M3D);
			el.firstFrame = Std.int(num(si.FF));
			var lp:String = Std.string(si.LP);
			el.loop = (lp == 'PO') ? 1 : ((lp == 'SF') ? 2 : 0);
			return el;
		}
		return null;
	}

	/** Animate stores a 4x4 matrix as 16 numbers; for 2D only a, b, c, d, tx, ty matter. */
	static function toMatrix(m:Dynamic):FlxMatrix
	{
		var arr:Array<Dynamic> = m;
		if (arr == null || arr.length < 14)
			return new FlxMatrix();
		return new FlxMatrix(num(arr[0]), num(arr[1]), num(arr[4]), num(arr[5]), num(arr[12]), num(arr[13]));
	}

	function addLabel(name:String, start:Int, length:Int):Void
	{
		if (labels.exists(name))
			return;
		var l:LiveLabel = new LiveLabel();
		l.name = name;
		l.start = start;
		l.length = length;
		labels.set(name, l);
		labelNames.push(name);
	}

	static inline function num(d:Dynamic):Float
	{
		return (d == null) ? 0 : d;
	}

	static inline function clean(s:String):String
	{
		return s.replace('\uFEFF', '');
	}
}

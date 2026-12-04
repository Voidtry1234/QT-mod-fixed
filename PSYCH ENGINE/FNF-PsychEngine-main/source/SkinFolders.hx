package;

import flixel.FlxG;
import flixel.FlxSprite;
import flixel.FlxBasic;
import flixel.group.FlxGroup.FlxTypedGroup;
import flixel.graphics.FlxGraphic;
import flixel.graphics.frames.FlxAtlasFrames;
import openfl.display.BitmapData;
#if sys
import sys.FileSystem;
import sys.io.File;
#end

using StringTools;

/**
 * Skins sueltas: cualquier .png dentro de estas carpetas aparece con su nombre exacto.
 *   assets/shared/images/noteShit/          (flechas)
 *   assets/shared/images/noteSplashesShit/  (splashes)
 * Se leen directo del disco, así que no hace falta recompilar al agregar una.
 */
class SkinFolders
{
	public static inline var NOTES:String = 'noteShit';
	public static inline var SPLASHES:String = 'noteSplashesShit';
	static var cache:Map<String, FlxAtlasFrames> = new Map<String, FlxAtlasFrames>();

	static function roots():Array<String>
		return ['mods/images/', 'assets/shared/images/', 'assets/images/'];

	public static function list(folder:String):Array<String>
	{
		var names:Array<String> = [];
		#if sys
		for (root in roots())
		{
			var dir:String = root + folder;
			if (!FileSystem.exists(dir) || !FileSystem.isDirectory(dir)) continue;
			for (file in FileSystem.readDirectory(dir))
			{
				if (!file.toLowerCase().endsWith('.png')) continue;
				var name:String = file.substr(0, file.length - 4);
				if (!names.contains(name)) names.push(name);
			}
		}
		#end
		names.sort(function(a:String, b:String) return a < b ? -1 : (a > b ? 1 : 0));
		names.insert(0, 'Default');
		return names;
	}

	static function find(path:String):String
	{
		#if sys
		for (root in roots())
			if (FileSystem.exists(root + path)) return root + path;
		#end
		return null;
	}

	// 'Default' o un nombre dentro de la carpeta. Devuelve null si no se puede cargar.
	public static function load(folder:String, name:String):FlxAtlasFrames
	{
		#if sys
		var base:String = folder == NOTES ? 'NOTE_assets' : 'noteSplashes';
		var path:String = (name == 'Default') ? base : folder + '/' + name;
		var old:FlxAtlasFrames = cache.get(path);
		// el motor puede borrar gráficos al cambiar de estado: se revisa que siga vivo
		if (old != null && old.parent != null && old.parent.bitmap != null && FlxG.bitmap.get(old.parent.key) == old.parent)
			return old;

		var png:String = find(path + '.png');
		if (png == null) return null;
		try
		{
			var bmp:BitmapData = BitmapData.fromFile(png);
			var xml:String = null;
			var xmlPath:String = find(path + '.xml');
			if (xmlPath != null)
				xml = File.getContent(xmlPath);
			else
			{
				// PNG sin XML: flechas usan el XML original; splashes solo si miden igual que el original
				var basePng:String = find(base + '.png');
				var useBase:Bool = (folder == NOTES);
				if (!useBase && basePng != null)
				{
					var original:BitmapData = BitmapData.fromFile(basePng);
					useBase = (original.width == bmp.width && original.height == bmp.height);
				}
				if (useBase && find(base + '.xml') != null)
					xml = File.getContent(find(base + '.xml'));
				else // imagen suelta: un solo frame
					xml = '<TextureAtlas><SubTexture name="single0000" x="0" y="0" width="' + bmp.width + '" height="' + bmp.height + '"/></TextureAtlas>';
			}
			if (xml.charCodeAt(0) == 0xFEFF) xml = xml.substr(1);

			var graphic:FlxGraphic = FlxGraphic.fromBitmapData(bmp, false, 'skinfolder:' + path);
			graphic.persist = true;
			graphic.destroyOnNoUse = false;
			var atlas:FlxAtlasFrames = FlxAtlasFrames.fromSparrow(graphic, xml);
			cache.set(path, atlas);
			return atlas;
		}
		catch (e:Dynamic)
		{
			trace('No se pudo cargar la skin ' + path + ': ' + e);
		}
		#end
		return null;
	}

	public static function hasPrefix(atlas:FlxAtlasFrames, prefix:String):Bool
	{
		for (frame in atlas.frames)
			if (frame.name != null && frame.name.startsWith(prefix)) return true;
		return false;
	}

	static function noteAtlas():FlxAtlasFrames
	{
		if (ClientPrefs.noteSkinName == 'Default' || PlayState.isPixelStage) return null;
		var atlas:FlxAtlasFrames = load(NOTES, ClientPrefs.noteSkinName);
		if (atlas == null || !hasPrefix(atlas, 'arrowLEFT') || !hasPrefix(atlas, 'purple0')) return null;
		return atlas;
	}

	public static function applyStrum(strum:StrumNote):Void
	{
		var atlas:FlxAtlasFrames = noteAtlas();
		if (atlas == null) return;
		var lane:Int = Std.int(Math.abs(strum.ID)) % 4;
		var dir:String = ['left', 'down', 'up', 'right'][lane];
		var scaleX:Float = strum.scale.x;
		var scaleY:Float = strum.scale.y;
		strum.frames = atlas;
		strum.animation.addByPrefix('static', 'arrow' + dir.toUpperCase());
		strum.animation.addByPrefix('pressed', dir + ' press', 24, false);
		strum.animation.addByPrefix('confirm', dir + ' confirm', 24, false);
		strum.scale.set(scaleX, scaleY);
		strum.updateHitbox();
		strum.playAnim('static', true);
	}

	// Se llama cuando la nota aparece en pantalla. Las notas especiales (hurt, etc.) conservan su textura.
	public static function applyNote(note:Note):Void
	{
		if (note.texture != null && note.texture.length > 0) return;
		var atlas:FlxAtlasFrames = noteAtlas();
		if (atlas == null || note.animation.curAnim == null) return;
		var current:String = note.animation.curAnim.name;
		var scaleX:Float = note.scale.x;
		var scaleY:Float = note.scale.y;
		note.frames = atlas;
		for (color in ['purple', 'blue', 'green', 'red'])
		{
			note.animation.addByPrefix(color + 'Scroll', color + '0');
			if (note.isSustainNote)
			{
				note.animation.addByPrefix(color + 'hold', color + ' hold piece');
				note.animation.addByPrefix(color + 'holdend', color == 'purple' ? 'pruple end hold' : color + ' hold end');
			}
		}
		note.animation.play(current);
		note.scale.set(scaleX, scaleY);
		note.updateHitbox();
	}
}

// Splash de una skin de la carpeta: siempre centrado en su flecha, sin importar el tamaño de los frames.
class SkinSplash extends FlxSprite
{
	var target:FlxSprite;
	var still:Bool = false;
	var life:Float = 0;

	public function new()
	{
		super();
	}

	public function setup(strum:FlxSprite, lane:Int, atlas:FlxAtlasFrames):Void
	{
		target = strum;
		frames = atlas;
		antialiasing = ClientPrefs.globalAntialiasing;

		// usa los frames del color de la flecha; si no hay nombres de color, usa todos
		var color:String = ['purple', 'blue', 'green', 'red'][lane % 4];
		var groups:Map<String, Array<Int>> = new Map<String, Array<Int>>();
		var keys:Array<String> = [];
		var all:Array<Int> = [];
		var digits:EReg = ~/[0-9]{1,4}$/;
		for (i in 0...atlas.frames.length)
		{
			var name:String = atlas.frames[i].name;
			if (name == null) name = '';
			all.push(i);
			if (name.toLowerCase().indexOf(color) < 0) continue;
			var key:String = digits.replace(name, '');
			if (!groups.exists(key))
			{
				groups.set(key, []);
				keys.push(key);
			}
			groups.get(key).push(i);
		}
		var chosen:Array<Int> = keys.length > 0 ? groups.get(keys[FlxG.random.int(0, keys.length - 1)]) : all;
		animation.add('splash', chosen, 24, false);
		animation.play('splash', true);
		still = chosen.length < 2;
		life = 0.25;
		alpha = 0.6;
		follow();
	}

	public static function center(spr:FlxSprite, strum:FlxSprite):Void
	{
		spr.offset.set(0, 0);
		spr.origin.set(spr.frameWidth * 0.5, spr.frameHeight * 0.5);
		spr.setPosition(strum.x + strum.width * 0.5 - spr.frameWidth * 0.5, strum.y + strum.height * 0.5 - spr.frameHeight * 0.5);
	}

	function follow():Void
	{
		if (target != null) center(this, target);
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		follow();
		if (still)
		{
			life -= elapsed;
			if (life <= 0) kill();
		}
		else if (animation.curAnim == null || animation.curAnim.finished)
			kill();
	}
}

// Mantiene centrados los splashes normales del motor sobre su flecha (aunque la flecha se mueva).
class SplashFollower extends FlxBasic
{
	var targets:haxe.ds.ObjectMap<NoteSplash, FlxSprite> = new haxe.ds.ObjectMap<NoteSplash, FlxSprite>();
	var splashes:FlxTypedGroup<NoteSplash>;

	public function new(splashes:FlxTypedGroup<NoteSplash>)
	{
		super();
		this.splashes = splashes;
	}

	public function track(splash:NoteSplash, strum:FlxSprite):Void
	{
		targets.set(splash, strum);
		SkinSplash.center(splash, strum);
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		for (splash in splashes.members)
		{
			if (splash == null || !splash.exists) continue;
			var strum:FlxSprite = targets.get(splash);
			if (strum != null) SkinSplash.center(splash, strum);
		}
	}
}

package;

import animateatlas.AtlasFrameMaker;
import flixel.math.FlxPoint;
import flixel.graphics.frames.FlxFrame.FlxFrameAngle;
import openfl.geom.Rectangle;
import flixel.math.FlxRect;
import haxe.xml.Access;
import openfl.system.System;
import flixel.FlxG;
import flixel.graphics.frames.FlxAtlasFrames;
import openfl.utils.AssetType;
import openfl.utils.Assets as OpenFlAssets;
import lime.utils.Assets;
import flixel.FlxSprite;
#if MODS_ALLOWED
import sys.io.File;
import sys.FileSystem;
#end
import flixel.graphics.FlxGraphic;
import flixel.util.FlxDestroyUtil;
import openfl.display.BitmapData;

import flash.media.Sound;
#if (sys && MODS_ALLOWED && cpp)
import lime.media.AudioBuffer;
import lime.media.vorbis.VorbisFile;
#end

using StringTools;

class Paths
{
	inline public static var SOUND_EXT = #if web "mp3" #else "ogg" #end;
	inline public static var VIDEO_EXT = "mp4";

	#if MODS_ALLOWED
	public static var ignoreModFolders:Array<String> = [
		'characters',
		'custom_events',
		'custom_notetypes',
		'data',
		'songs',
		'music',
		'sounds',
		'videos',
		'images',
		'stages',
		'weeks',
		'fonts',
		'scripts',
		'achievements'
	];
	#end

	public static function excludeAsset(key:String) {
		if (!dumpExclusions.contains(key))
			dumpExclusions.push(key);
	}

	public static var dumpExclusions:Array<String> = [];
	/// haya I love you for the base cache dump I took to the max
	// PLUS-STYLE cleanup: fully frees a graphic (GPU texture, OpenFL cache, FlxG.bitmap cache, bitmap and graphic).
	static function disposeGraphicPlus(key:String, obj:FlxGraphic):Void
	{
		if (obj == null) return;
		@:privateAccess
		{
			obj.persist = false;
			obj.destroyOnNoUse = true;
			if (obj.bitmap != null && obj.bitmap.__texture != null)
			{
				obj.bitmap.__texture.dispose();
				obj.bitmap.__texture = null;
			}
			OpenFlAssets.cache.removeBitmapData(key);
			FlxG.bitmap._cache.remove(key);
			FlxG.bitmap.removeByKey(key);
			FlxG.bitmap.remove(obj);
			obj.dump();
			if (obj.bitmap != null)
			{
				obj.bitmap.disposeImage();
				FlxDestroyUtil.dispose(obj.bitmap);
			}
			obj.bitmap = null;
			obj.destroy();
		}
	}

	public static function clearUnusedMemory() {
		// clear non local assets in the tracked assets list
		var keys:Array<String> = [for (k in currentTrackedAssets.keys()) k];
		for (key in keys) {
			// if it is not currently contained within the used local assets
			if (!localTrackedAssets.contains(key) && !dumpExclusions.contains(key)) {
				var obj:FlxGraphic = currentTrackedAssets.get(key);
				if (obj != null) {
					disposeGraphicPlus(key, obj);
					currentTrackedAssets.remove(key);
				}
			}
		}
		// run the garbage collector for good measure lmfao
		System.gc();
	}

	// define the locally tracked assets
	public static var localTrackedAssets:Array<String> = [];
	public static function clearStoredMemory(?cleanUnused:Bool = false) {
		// clear anything not in the tracked assets list
		@:privateAccess
		var cachedKeys:Array<String> = [for (k in FlxG.bitmap._cache.keys()) k];
		for (key in cachedKeys)
		{
			@:privateAccess
			var obj:FlxGraphic = FlxG.bitmap._cache.get(key);
			if (obj != null && !currentTrackedAssets.exists(key)) {
				disposeGraphicPlus(key, obj);
			}
		}

		// clear all sounds that are cached
		for (key in currentTrackedSounds.keys()) {
			if (!localTrackedAssets.contains(key) 
			&& !dumpExclusions.contains(key) && key != null) {
				Assets.cache.clear(key);
				currentTrackedSounds.remove(key);
			}
		}	
		// flags everything to be cleared out next unused memory clear
		localTrackedAssets = [];
		seenInUse = new Map<String, Bool>();
		dropPendingBitmaps();
		openfl.Assets.cache.clear("songs");
		System.gc();
	}

	static public var currentModDirectory:String = '';
	static public var currentLevel:String;
	static public function setCurrentLevel(name:String)
	{
		currentLevel = name.toLowerCase();
	}

	public static function getPath(file:String, type:AssetType, ?library:Null<String> = null)
	{
		if (library != null)
			return getLibraryPath(file, library);

		if (currentLevel != null)
		{
			var levelPath:String = '';
			if(currentLevel != 'shared') {
				levelPath = getLibraryPathForce(file, currentLevel);
				if (OpenFlAssets.exists(levelPath, type))
					return levelPath;
			}

			levelPath = getLibraryPathForce(file, "shared");
			if (OpenFlAssets.exists(levelPath, type))
				return levelPath;
		}

		return getPreloadPath(file);
	}

	static public function getLibraryPath(file:String, library = "preload")
	{
		return if (library == "preload" || library == "default") getPreloadPath(file); else getLibraryPathForce(file, library);
	}

	inline static function getLibraryPathForce(file:String, library:String)
	{
		var returnPath = '$library:assets/$library/$file';
		return returnPath;
	}

	inline public static function getPreloadPath(file:String = '')
	{
		return 'assets/$file';
	}

	inline static public function file(file:String, type:AssetType = TEXT, ?library:String)
	{
		return getPath(file, type, library);
	}

	inline static public function txt(key:String, ?library:String)
	{
		return getPath('data/$key.txt', TEXT, library);
	}

	inline static public function xml(key:String, ?library:String)
	{
		return getPath('data/$key.xml', TEXT, library);
	}

	inline static public function json(key:String, ?library:String)
	{
		return getPath('data/$key.json', TEXT, library);
	}

	inline static public function lua(key:String, ?library:String)
	{
		return getPath('$key.lua', TEXT, library);
	}

	static public function video(key:String)
	{
		#if MODS_ALLOWED
		var file:String = modsVideo(key);
		if(FileSystem.exists(file)) {
			return file;
		}
		#end
		return 'assets/videos/$key.$VIDEO_EXT';
	}

	static public function sound(key:String, ?library:String):Dynamic
	{
		var sound:Sound = returnSound('sounds', key, library);
		return sound;
	}
	
	inline static public function soundRandom(key:String, min:Int, max:Int, ?library:String)
	{
		return sound(key + FlxG.random.int(min, max), library);
	}

	inline static public function music(key:String, ?library:String):Dynamic
	{
		var file:Sound = returnSound('music', key, library);
		return file;
	}

	inline static public function voices(song:String):Any
	{
		var songKey:String = '${song.toLowerCase().replace(' ', '-')}/Voices';
		var voices = returnSound('songs', songKey);
		return voices;
	}

	inline static public function voicesCLASSIC(song:String):Any
	{
		var songKey:String = '${song.toLowerCase().replace(' ', '-')}/Voices-classic';
		var voices = returnSound('songs', songKey);
		return voices;
	}

	inline static public function voicesOLD(song:String):Any
	{
		var songKey:String = '${song.toLowerCase().replace(' ', '-')}/Voices-old';
		var voices = returnSound('songs', songKey);
		return voices;
	}

	inline static public function inst(song:String):Any
	{
		var songKey:String = '${song.toLowerCase().replace(' ', '-')}/Inst';
		var inst = returnSound('songs', songKey);
		return inst;
	}

	inline static public function instOLD(song:String):Any
	{
		var songKey:String = '${song.toLowerCase().replace(' ', '-')}/Inst-old';
		var inst = returnSound('songs', songKey);
		return inst;
	}

	inline static public function image(key:String, ?library:String):FlxGraphic
	{
		// streamlined the assets process more
		var returnAsset:FlxGraphic = returnGraphic(key, library);
		return returnAsset;
	}
	
	static public function getTextFromFile(key:String, ?ignoreMods:Bool = false):String
	{
		#if sys
		#if MODS_ALLOWED
		if (!ignoreMods && FileSystem.exists(modFolders(key)))
			return File.getContent(modFolders(key));
		#end

		if (FileSystem.exists(getPreloadPath(key)))
			return File.getContent(getPreloadPath(key));

		if (currentLevel != null)
		{
			var levelPath:String = '';
			if(currentLevel != 'shared') {
				levelPath = getLibraryPathForce(key, currentLevel);
				if (FileSystem.exists(levelPath))
					return File.getContent(levelPath);
			}

			levelPath = getLibraryPathForce(key, 'shared');
			if (FileSystem.exists(levelPath))
				return File.getContent(levelPath);
		}
		#end
		return Assets.getText(getPath(key, TEXT));
	}

	inline static public function font(key:String)
	{
		#if MODS_ALLOWED
		var file:String = modsFont(key);
		if(FileSystem.exists(file)) {
			return file;
		}
		#end
		return 'assets/fonts/$key';
	}

	inline static public function fileExists(key:String, type:AssetType, ?ignoreMods:Bool = false, ?library:String)
	{
		#if MODS_ALLOWED
		if(FileSystem.exists(mods(currentModDirectory + '/' + key)) || FileSystem.exists(mods(key))) {
			return true;
		}
		#end
		
		if(OpenFlAssets.exists(Paths.getPath(key, type))) {
			return true;
		}
		return false;
	}

	// Skins dropped in assets/shared/images/noteShit (arrows) and assets/shared/images/noteSplashesShit (splashes) are read straight
	// from disk, so any png + xml put there works without rebuilding the game.
	// Finds assets/shared/images/<folder>: next to the working dir, next to the .exe, or up to 6 levels above them
	// (so it also works when the game runs from export/release/windows/bin and the folder is in the project).
	public static function skinDir(folder:String):String
	{
		#if sys
		var rel:String = 'assets/shared/images/' + folder;
		var roots:Array<String> = [''];
		var exeDir:String = haxe.io.Path.directory(Sys.programPath());
		if (exeDir != null && exeDir.length > 0) roots.push(exeDir + '/');
		for (root in roots)
		{
			var up:String = '';
			for (i in 0...7)
			{
				var dir:String = root + up + rel;
				if (FileSystem.exists(dir) && FileSystem.isDirectory(dir)) return dir;
				up += '../';
			}
		}
		#end
		return null;
	}

	public static function userSkinFile(key:String, ext:String):String
	{
		#if sys
		if (key != null)
		{
			var slash:Int = key.indexOf('/');
			var folder:String = slash > 0 ? key.substr(0, slash) : '';
			if (folder == 'noteShit' || folder == 'noteSplashesShit')
			{
				var dir:String = skinDir(folder);
				if (dir != null)
				{
					var path:String = dir + '/' + key.substr(slash + 1) + '.' + ext;
					if (FileSystem.exists(path)) return path;
				}
			}
		}
		#end
		return null;
	}

	inline static public function getSparrowAtlas(key:String, ?library:String):FlxAtlasFrames
	{
		#if MODS_ALLOWED
		var userXml:String = userSkinFile(key, 'xml');
		if (userXml != null && userSkinFile(key, 'png') != null)
			return FlxAtlasFrames.fromSparrow(returnGraphic(key), File.getContent(userXml));
		var imageLoaded:FlxGraphic = returnGraphic(key);
		var xmlExists:Bool = false;
		if(FileSystem.exists(modsXml(key))) {
			xmlExists = true;
		}

		return FlxAtlasFrames.fromSparrow((imageLoaded != null ? imageLoaded : image(key, library)), (xmlExists ? File.getContent(modsXml(key)) : file('images/$key.xml', library)));
		#else
		return FlxAtlasFrames.fromSparrow(image(key, library), file('images/$key.xml', library));
		#end
	}


	inline static public function getPackerAtlas(key:String, ?library:String)
	{
		#if MODS_ALLOWED
		var imageLoaded:FlxGraphic = returnGraphic(key);
		var txtExists:Bool = false;
		if(FileSystem.exists(modsTxt(key))) {
			txtExists = true;
		}

		return FlxAtlasFrames.fromSpriteSheetPacker((imageLoaded != null ? imageLoaded : image(key, library)), (txtExists ? File.getContent(modsTxt(key)) : file('images/$key.txt', library)));
		#else
		return FlxAtlasFrames.fromSpriteSheetPacker(image(key, library), file('images/$key.txt', library));
		#end
	}

	inline static public function formatToSongPath(path:String) {
		return path.toLowerCase().replace(' ', '-');
	}

	// completely rewritten asset loading? fuck!
	// Big PNGs (128-256 MB decoded) took ~1 s to decode ON the main thread (the freezes at "preloaded character ...").
	// prefetchImage() decodes the file in a background thread a few seconds before it is needed; returnGraphic() then only
	// has to upload it to the GPU. If the prefetch is not ready yet, returnGraphic() loads it normally (same as before).
	static var pendingBitmaps:Map<String, BitmapData> = new Map<String, BitmapData>();
	static var loadingBitmaps:Map<String, Bool> = new Map<String, Bool>();
	public static var PREFETCH_ENABLED:Bool = false; // TEST: false = no background decoding, everything loads the normal (stock) way
	public static function prefetchImage(key:String):Void
	{
		if (!PREFETCH_ENABLED) return;
		#if MODS_ALLOWED
		if (key == null || currentTrackedAssets.exists(key) || pendingBitmaps.exists(key) || loadingBitmaps.exists(key)) return;
		var path:String = modsImages(key);
		if (!FileSystem.exists(path)) return;
		loadingBitmaps.set(key, true);
		var future = BitmapData.loadFromFile(path);
		future.onComplete(function(bmd:BitmapData) {
			loadingBitmaps.remove(key);
			if (bmd == null) return;
			if (currentTrackedAssets.exists(key)) { bmd.dispose(); return; } // it was loaded normally in the meantime
			pendingBitmaps.set(key, bmd);
		});
		future.onError(function(e:Dynamic) {
			loadingBitmaps.remove(key);
		});
		#end
	}

	static function dropPendingBitmaps():Void
	{
		warmKeys = [];
		for (key in pendingBitmaps.keys())
		{
			var b:BitmapData = pendingBitmaps.get(key);
			if (b != null) b.dispose();
		}
		pendingBitmaps = new Map<String, BitmapData>();
	}

	// ---------------- GPU UPLOAD ----------------
	// ONE place that moves a decoded bitmap to the GPU and frees its RAM copy (returnGraphic, lite atlases and the fallback use it).
	// Same sequence as before (lock, getTexture, getSurface, disposeImage). getSurface() MUST stay: it creates __surface now, because
	// OpenFL calls it again later and would crash on the null image if __surface were null.
	// If something in your game needs to read pixels of a cached image, set CACHE_ON_GPU = false.
	public static function uploadToGPU(bmd:BitmapData):Void
	{
		if (!CACHE_ON_GPU || bmd == null) return;
		@:privateAccess {
			if (bmd.image == null) return; // already on the GPU
			bmd.lock();
			if (bmd.__texture == null) {
				bmd.image.premultiplied = true;
				bmd.getTexture(FlxG.stage.context3D);
			}
			bmd.getSurface();
			bmd.disposeImage();
			bmd.image.data = null;
			bmd.image = null;
			bmd.readable = true;
		}
	}

	// ---------------- WARM-UP (precache without freezing) ----------------
	// precacheImage() from Lua used to decode + upload a 128 MB png on the main thread (1-2.5 s freeze in the countdown).
	// warmImage(): the decode runs in a background thread; uploadWarmStep() (called from PlayState.update) then uploads at most
	// one finished image per WARM_SPACING seconds, so the work is spread over many frames instead of one long freeze.
	public static var WARM_SPACING:Float = 0.4;
	static var warmKeys:Array<String> = [];
	static var nextWarmAt:Float = 0;

	public static function warmImage(key:String):Void
	{
		if (!PREFETCH_ENABLED) { returnGraphic(key); return; }
		#if MODS_ALLOWED
		if (key == null || currentTrackedAssets.exists(key) || warmKeys.contains(key)) return;
		if (!FileSystem.exists(modsImages(key))) { returnGraphic(key); return; } // not a mod file: normal path
		warmKeys.push(key);
		prefetchImage(key);
		#else
		returnGraphic(key);
		#end
	}

	// Uploads ONE finished warm image. Returns true if it did (the caller can pause the audio around it).
	public static function uploadWarmStep():Bool
	{
		if (warmKeys.length == 0) return false;
		var now:Float = haxe.Timer.stamp();
		if (now < nextWarmAt) return false;
		for (key in warmKeys)
		{
			if (currentTrackedAssets.exists(key)) { warmKeys.remove(key); return false; } // a sprite loaded it first
			if (!pendingBitmaps.exists(key)) continue; // still decoding
			warmKeys.remove(key);
			returnGraphic(key); // takes the decoded bitmap from pendingBitmaps and uploads it
			nextWarmAt = haxe.Timer.stamp() + WARM_SPACING;
			return true;
		}
		return false;
	}

	public static function hasWarmPending():Bool
	{
		return warmKeys.length > 0;
	}

	// true only when uploadWarmStep() would really upload something now (so the caller pauses the audio only then)
	public static function warmUploadReady():Bool
	{
		if (warmKeys.length == 0 || haxe.Timer.stamp() < nextWarmAt) return false;
		for (key in warmKeys)
			if (currentTrackedAssets.exists(key) || pendingBitmaps.exists(key)) return true;
		return false;
	}

	public static var currentTrackedAssets:Map<String, FlxGraphic> = [];
	public static function returnGraphic(key:String, ?library:String) {
		#if MODS_ALLOWED
		var userPng:String = userSkinFile(key, 'png'); // arrow / splash skin dropped in noteShit / noteSplashesShit: load it from disk
		if(userPng != null) {
			if(!currentTrackedAssets.exists(key)) {
				var skinBitmap:BitmapData = BitmapData.fromFile(userPng);
				if(skinBitmap != null) currentTrackedAssets.set(key, FlxGraphic.fromBitmapData(skinBitmap, false, key));
			}
			localTrackedAssets.push(key);
			return currentTrackedAssets.get(key);
		}
		if(FileSystem.exists(modsImages(key))) {
			if(!currentTrackedAssets.exists(key)) {
				var newBitmap:BitmapData = pendingBitmaps.get(key); // already decoded by prefetchImage()
				if (newBitmap != null) pendingBitmaps.remove(key);
				else newBitmap = BitmapData.fromFile(modsImages(key));
				if (CACHE_ON_GPU && newBitmap != null) {
					uploadToGPU(newBitmap);
					#if cpp
					if (allowForcedGC && (newBitmap.width * newBitmap.height * 4) / 1048576 >= GC_AFTER_BIG_MB) cpp.vm.Gc.run(true);
					#end
				}
				var newGraphic:FlxGraphic = FlxGraphic.fromBitmapData(newBitmap, false, key);
				currentTrackedAssets.set(key, newGraphic);
				
			}
			localTrackedAssets.push(key);
			return currentTrackedAssets.get(key);
		}
		#end
		var path = getPath('images/$key.png', IMAGE, library);
		if (OpenFlAssets.exists(path, IMAGE)) {
			if(!currentTrackedAssets.exists(key)) {
				var newGraphic:FlxGraphic = FlxG.bitmap.add(path, false, key);
				// big images from assets/ (not mods/) kept their decoded RAM copy for the whole song: send them to the GPU like the mod ones.
				// Small ones (alerts, saws...) stay readable because the recolor code may need their pixels.
				if (CACHE_ON_GPU && newGraphic != null && newGraphic.bitmap != null && newGraphic.width * newGraphic.height * 4 / 1048576 >= ASSET_GPU_MIN_MB) uploadToGPU(newGraphic.bitmap);
				currentTrackedAssets.set(key, newGraphic);
			}
			localTrackedAssets.push(key);
			return currentTrackedAssets.get(key);
		}
		trace('oh no its returning null NOOOO');
		return null;
	}

	// Frees one image completely (RAM/VRAM, FlxG.bitmap cache, OpenFL cache and the tracked lists).
	// Used to unload big character atlases after the song stopped using them.
	// FlxText creates a new "textNNN" graphic every time its size changes. With FlxGraphic.defaultPersist = true
	// flixel never frees the old ones, so they pile up (thousands per song). This frees the ones no sprite uses.
	public static function purgeOrphanTextGraphics():Int
	{
		var dead:Array<String> = [];
		@:privateAccess
		for (key in FlxG.bitmap._cache.keys())
		{
			if (!isGeneratedTextKey(key)) continue;
			var g:FlxGraphic = FlxG.bitmap._cache.get(key);
			if (g != null && g.useCount <= 0 && !currentTrackedAssets.exists(key))
				dead.push(key);
		}
		for (key in dead)
		{
			var g:FlxGraphic = null;
			@:privateAccess
			{
				g = FlxG.bitmap._cache.get(key);
				FlxG.bitmap._cache.remove(key);
			}
			if (g != null)
			{
				g.persist = false;
				if (g.bitmap != null) g.destroy();
			}
		}
		return dead.length;
	}

	static function isGeneratedTextKey(key:String):Bool
	{
		if (key.length < 5 || key.indexOf('text') != 0) return false;
		for (i in 4...key.length)
		{
			var c:Int = key.charCodeAt(i);
			if (c < 48 || c > 57) return false;
		}
		return true;
	}

	// Graphics that were used by a sprite at some point and are not used by any sprite anymore (stage pieces, effects,
	// characters that were swapped away...). Graphics that were never used (Lua precache) are left alone.
	static var seenInUse:Map<String, Bool> = new Map<String, Bool>();
	public static function sweepUnusedGraphics(?minMB:Float = 2):Int
	{
		var dead:Array<String> = [];
		for (key in currentTrackedAssets.keys())
		{
			var g:FlxGraphic = currentTrackedAssets.get(key);
			if (g == null || g.bitmap == null) { dead.push(key); continue; } // already destroyed by flixel: never hand it out again
			if (g.useCount > 0) { seenInUse.set(key, true); continue; }
			if (!seenInUse.exists(key) || dumpExclusions.contains(key)) continue;
			if (g.width * g.height * 4 / 1048576 >= minMB) dead.push(key);
		}
		for (key in dead)
		{
			seenInUse.remove(key);
			removeGraphic(key);
		}
		return dead.length;
	}

	public static function removeGraphic(key:String):Void
	{
		if (key == null) return;
		var obj:FlxGraphic = currentTrackedAssets.get(key);
		@:privateAccess
		{
			openfl.Assets.cache.removeBitmapData(key);
			FlxG.bitmap._cache.remove(key);
		}
		// bitmap == null means flixel already destroyed it (a sprite releasing its last use does that), don't destroy twice
		if (obj != null && obj.bitmap != null)
		{
			obj.persist = false;
			obj.destroy();
		}
		currentTrackedAssets.remove(key);
		while (localTrackedAssets.remove(key)) {}
	}

	// ---------------- AUTOMATIC LITE ATLASES ----------------
	// Character atlases are often drawn much bigger than they are shown (json "scale" < 1). Memory is width * height * 4 no matter
	// how small the character looks, so the engine keeps a smaller copy of the atlas: just big enough for what is really on screen.
	//  - The smaller copy is made automatically, in a background thread, and saved in the "cache_lite" folder (nothing to do by hand).
	//  - The first time a character is used it still loads the normal atlas (same memory as before); from the next time on it loads the small one.
	//  - Character.hx compensates scale + offsets, so the character has the same size and the same position on screen.
	// Downscaling is an exact area average (alpha weighted), so it looks as sharp as the original shown at that size.
	public static var LITE_ENABLED:Bool = false;
	// Biggest "pixels on screen per atlas pixel" you want to stay sharp at: window scale (1.5 = 1080p fullscreen on a 720p game) * camera zoom.
	// 2.0 = safe even for 1080p fullscreen + zoom-ins. Lower it (1.2 for a 720p window) to save more memory at the cost of a little softness in close-ups.
	public static var LITE_VIEW:Float = 2.0;
	public static var LITE_MIN:Float = 0.25; // never go below this fraction of the original size
	// The small atlas is created ONLY while the song is loading (PlayState turns this off when the countdown starts).
	// Never during gameplay: a long decode/encode makes the whole game stall and the song desyncs/skips.
	public static var LITE_BAKE_ALLOWED:Bool = false;

	// Writes to memlog.txt (and the console), so you can see what lite did / why it did nothing
	public static function liteLog(line:String):Void
	{
		trace(line);
		#if sys
		try
		{
			var out = sys.io.File.append('memlog.txt', false);
			out.writeString(line + '\n');
			out.close();
		}
		catch (e:Dynamic) {}
		#end
	}

	// Called while loading for the characters a song will use: creates their small atlas now if it does not exist yet.
	public static function bakeCharacterLite(key:String, jsonScale:Float):Void
	{
		#if (sys && MODS_ALLOWED && cpp)
		if (key == null || !LITE_BAKE_ALLOWED) return;
		var f:Float = liteFactor(jsonScale);
		if (f >= 1 || !FileSystem.exists(modsXml(key)) || !FileSystem.exists(modsImages(key))) return;
		var cache:String = liteCachePath(key, f);
		if (cache != null && !FileSystem.exists(cache)) liteBake(key, f, cache);
		#end
	}

	// outputs of getSparrowAtlasLite() (read right after the call)
	public static var liteFx:Float = 1;
	public static var liteFy:Float = 1;
	public static var liteOrigW:Float = 0;
	public static var liteOrigH:Float = 0;

	static var liteInfo:Map<String, LiteInfo> = new Map<String, LiteInfo>();
	static var liteBaking:Map<String, Bool> = new Map<String, Bool>();

	// 1 = keep the original. Otherwise the fraction (1/8 steps, rounded UP so it never gets blurrier than needed) the atlas can be reduced to.
	public static function liteFactor(jsonScale:Float):Float
	{
		if (!LITE_ENABLED || jsonScale <= 0) return 1;
		var need:Float = jsonScale * LITE_VIEW;
		if (need > 0.85) return 1; // would save less than ~25%, not worth it
		var f:Float = Math.ceil(need * 8) / 8;
		if (f < LITE_MIN) f = LITE_MIN;
		return f;
	}

	public static function getSparrowAtlasLite(key:String, f:Float):FlxAtlasFrames
	{
		#if (sys && MODS_ALLOWED && cpp)
		if (!LITE_ENABLED || f >= 1 || key == null) return null;
		var imgPath:String = modsImages(key);
		var xmlPath:String = modsXml(key);
		if (!FileSystem.exists(imgPath) || !FileSystem.exists(xmlPath)) return null;
		var cache:String = liteCachePath(key, f);
		if (cache == null) return null;
		if (!FileSystem.exists(cache))
		{
			liteBake(key, f, cache); // only does something while loading; otherwise this time the normal atlas is used
			if (!FileSystem.exists(cache)) return null;
		}

		var liteKey:String = key + '#lite' + Std.int(f * 1000);
		var info:LiteInfo = liteInfo.get(liteKey);
		if (info == null)
		{
			var o:Array<Int> = pngSize(imgPath);
			var n:Array<Int> = pngSize(cache);
			if (o == null || n == null || o[0] <= 0 || o[1] <= 0 || n[0] <= 0 || n[1] <= 0) return null;
			try
			{
				info = liteRewriteXml(File.getContent(xmlPath), n[0] / o[0], n[1] / o[1]);
			}
			catch (e:Dynamic) { return null; }
			if (info.w0 <= 0 || info.h0 <= 0) return null;
			liteInfo.set(liteKey, info);
			liteLog('[LITE] using small atlas: ' + key + ' ' + o[0] + 'x' + o[1] + ' -> ' + n[0] + 'x' + n[1] + ' (saves ' + Math.round((o[0] * o[1] - n[0] * n[1]) * 4 / 1048576) + ' MB)');
		}

		var g:FlxGraphic = currentTrackedAssets.get(liteKey);
		if (g == null || g.bitmap == null)
		{
			var bmd:BitmapData = pendingBitmaps.get(liteKey); // already decoded by prefetchCharacterImage()
			if (bmd != null) pendingBitmaps.remove(liteKey);
			else bmd = BitmapData.fromFile(cache);
			if (bmd == null) return null;
			liteToGPU(bmd);
			g = FlxGraphic.fromBitmapData(bmd, false, liteKey);
			currentTrackedAssets.set(liteKey, g);
		}
		localTrackedAssets.push(liteKey);

		liteFx = info.fx;
		liteFy = info.fy;
		liteOrigW = info.w0;
		liteOrigH = info.h0;
		return FlxAtlasFrames.fromSparrow(g, info.xml);
		#else
		return null;
		#end
	}

	// Like prefetchImage(), but for characters: decodes the small cached atlas (or starts creating it) instead of the big one.
	public static function prefetchCharacterImage(key:String, jsonScale:Float):Void
	{
		#if (sys && MODS_ALLOWED && cpp)
		if (key == null) return;
		var f:Float = liteFactor(jsonScale);
		if (f < 1 && FileSystem.exists(modsXml(key)) && FileSystem.exists(modsImages(key)))
		{
			var cache:String = liteCachePath(key, f);
			if (cache != null)
			{
				if (FileSystem.exists(cache))
				{
					liteDecodeInBackground(key + '#lite' + Std.int(f * 1000), cache);
					return;
				}
				// no small atlas yet: it is never created mid-song, this run uses the normal atlas
			}
		}
		#end
		prefetchImage(key);
	}

	#if (sys && MODS_ALLOWED && cpp)
	static function liteDecodeInBackground(storeKey:String, path:String):Void
	{
		if (currentTrackedAssets.exists(storeKey) || pendingBitmaps.exists(storeKey) || loadingBitmaps.exists(storeKey)) return;
		loadingBitmaps.set(storeKey, true);
		var future = BitmapData.loadFromFile(path);
		future.onComplete(function(bmd:BitmapData) {
			loadingBitmaps.remove(storeKey);
			if (bmd == null) return;
			if (currentTrackedAssets.exists(storeKey)) { bmd.dispose(); return; }
			pendingBitmaps.set(storeKey, bmd);
		});
		future.onError(function(e:Dynamic) {
			loadingBitmaps.remove(storeKey);
		});
	}

	// The cache file name has the factor, the size and the date of the original, so changing the original image makes a new one automatically.
	static function liteCachePath(key:String, f:Float):String
	{
		try
		{
			var st = FileSystem.stat(modsImages(key));
			var safe:String = key.replace('/', '__').replace('\\', '__');
			return 'cache_lite/' + safe + '_' + Std.int(f * 1000) + '_' + st.size + '_' + Std.int(st.mtime.getTime() / 1000) + '.png';
		}
		catch (e:Dynamic) {}
		return null;
	}

	static function pngSize(path:String):Array<Int>
	{
		try
		{
			var fi = File.read(path, true);
			var h = fi.read(24);
			fi.close();
			return [(h.get(16) << 24) | (h.get(17) << 16) | (h.get(18) << 8) | h.get(19),
				(h.get(20) << 24) | (h.get(21) << 16) | (h.get(22) << 8) | h.get(23)];
		}
		catch (e:Dynamic) {}
		return null;
	}

	static inline function liteScaleAttr(n:Xml, att:String, k:Float):Void
	{
		if (n.exists(att)) n.set(att, Std.string(Math.round(Std.parseFloat(n.get(att)) * k * 1000) / 1000));
	}

	// Writes a copy of the Sparrow xml with every position/size multiplied by the reduction, so flixel builds the frames itself.
	static function liteRewriteXml(src:String, fx:Float, fy:Float):LiteInfo
	{
		var root:Xml = Xml.parse(src).firstElement();
		var w0:Float = 0;
		var h0:Float = 0;
		var first:Bool = true;
		for (sub in root.elementsNamed('SubTexture'))
		{
			var rot:Bool = sub.exists('rotated') && sub.get('rotated') == 'true';
			if (first)
			{
				first = false;
				w0 = Std.parseFloat(sub.exists('frameWidth') ? sub.get('frameWidth') : sub.get('width')); // original size of the first frame
				h0 = Std.parseFloat(sub.exists('frameHeight') ? sub.get('frameHeight') : sub.get('height'));
			}
			liteScaleAttr(sub, 'x', fx);
			liteScaleAttr(sub, 'y', fy);
			liteScaleAttr(sub, 'width', rot ? fy : fx);
			liteScaleAttr(sub, 'height', rot ? fx : fy);
			liteScaleAttr(sub, 'frameX', fx);
			liteScaleAttr(sub, 'frameY', fy);
			liteScaleAttr(sub, 'frameWidth', fx);
			liteScaleAttr(sub, 'frameHeight', fy);
		}
		return {fx: fx, fy: fy, w0: w0, h0: h0, xml: root.toString()};
	}

	// Same GPU upload as returnGraphic()
	static function liteToGPU(newBitmap:BitmapData):Void
	{
		uploadToGPU(newBitmap);
	}

	// Creates the small atlas (png in cache_lite). Runs on the main thread and ONLY while loading (LITE_BAKE_ALLOWED).
	// It can take a few seconds per big atlas the first time; afterwards it is just a file read.
	static function liteBake(key:String, f:Float, dst:String):Void
	{
		if (!LITE_BAKE_ALLOWED || liteBaking.exists(dst)) return;
		liteBaking.set(dst, true); // a failed bake is not retried until the next run
		try
		{
			var t0:Float = haxe.Timer.stamp();
			var bmd:BitmapData = BitmapData.fromFile(modsImages(key));
			if (bmd == null || bmd.image == null) return;
			var nw:Int = Std.int(Math.max(1, Math.round(bmd.width * f)));
			var nh:Int = Std.int(Math.max(1, Math.round(bmd.height * f)));
			var out:lime.graphics.Image = liteResize(bmd.image, nw, nh);
			bmd.dispose();
			if (!FileSystem.exists('cache_lite')) FileSystem.createDirectory('cache_lite');
			var bytes = out.encode(lime.graphics.ImageFileFormat.PNG);
			sys.io.File.saveBytes(dst + '.tmp', bytes);
			FileSystem.rename(dst + '.tmp', dst);
			System.gc();
			liteLog('[LITE] created small atlas for ' + key + ' (' + Math.round((haxe.Timer.stamp() - t0) * 10) / 10 + ' s, one time only)');
		}
		catch (e:Dynamic) { liteLog('[LITE] could not create small atlas for ' + key + ': ' + e); }
	}

	// Exact area-average downscale. Colors are weighted by alpha so transparent pixels never darken/lighten the edges.
	// Output is straight (non-premultiplied) RGBA, the same thing the png decoder gives for the original.
	static function liteResize(src:lime.graphics.Image, nw:Int, nh:Int):lime.graphics.Image
	{
		if (src.format != lime.graphics.PixelFormat.RGBA32) src.format = lime.graphics.PixelFormat.RGBA32;
		var sw:Int = src.width;
		var sh:Int = src.height;
		var pm:Bool = src.premultiplied;
		var sd = src.data;
		var buf = new lime.graphics.ImageBuffer(new lime.utils.UInt8Array(nw * nh * 4), nw, nh);
		buf.format = lime.graphics.PixelFormat.RGBA32;
		buf.premultiplied = false;
		var out = new lime.graphics.Image(buf);
		var od = buf.data;
		var sx:Float = sw / nw;
		var sy:Float = sh / nh;
		for (dy in 0...nh)
		{
			var y0:Float = dy * sy;
			var y1:Float = y0 + sy;
			var iy0:Int = Std.int(y0);
			var iy1:Int = Std.int(Math.ceil(y1));
			if (iy1 > sh) iy1 = sh;
			for (dx in 0...nw)
			{
				var x0:Float = dx * sx;
				var x1:Float = x0 + sx;
				var ix0:Int = Std.int(x0);
				var ix1:Int = Std.int(Math.ceil(x1));
				if (ix1 > sw) ix1 = sw;
				var sr:Float = 0;
				var sg:Float = 0;
				var sb:Float = 0;
				var sa:Float = 0;
				var tw:Float = 0;
				var yy:Int = iy0;
				while (yy < iy1)
				{
					var wy:Float = (y1 < yy + 1 ? y1 : yy + 1) - (y0 > yy ? y0 : yy);
					var xx:Int = ix0;
					while (xx < ix1)
					{
						var wx:Float = (x1 < xx + 1 ? x1 : xx + 1) - (x0 > xx ? x0 : xx);
						var w:Float = wx * wy;
						tw += w;
						var p:Int = (yy * sw + xx) * 4;
						var a:Int = sd[p + 3];
						if (a != 0)
						{
							sa += w * a;
							var k:Float = pm ? w : w * a / 255;
							sr += sd[p] * k;
							sg += sd[p + 1] * k;
							sb += sd[p + 2] * k;
						}
						xx++;
					}
					yy++;
				}
				var o:Int = (dy * nw + dx) * 4;
				if (sa > 0)
				{
					var inv:Float = 255 / sa;
					var r:Int = Std.int(sr * inv + 0.5);
					var g:Int = Std.int(sg * inv + 0.5);
					var b:Int = Std.int(sb * inv + 0.5);
					var al:Int = Std.int(sa / tw + 0.5);
					od[o] = r > 255 ? 255 : r;
					od[o + 1] = g > 255 ? 255 : g;
					od[o + 2] = b > 255 ? 255 : b;
					od[o + 3] = al > 255 ? 255 : al;
				}
			}
		}
		return out;
	}
	#end

	// Long songs: instead of decoding the whole ogg to PCM in RAM (~370 MB per track for 35 min),
	// open it as a streamed Vorbis file. If anything fails it falls back to the normal full decode.
	public static var GC_AFTER_BIG_MB:Float = 64;
	static var lastBigKeys:Map<String, Bool> = new Map<String, Bool>();
	public static var allowForcedGC:Bool = false;
	public static var lastMemEvent:String = '';
	public static var lastMemEventAt:Float = 0;
	static var lastAllKeys:Map<String, Bool> = new Map<String, Bool>();
	static var lastTexCountForSample:Int = 0;
	public static var ASSET_GPU_MIN_MB:Float = 100; // images loaded from assets/ (not mods/) go to the GPU only if they are at least this big (0 = all of them)
	public static var CACHE_ON_GPU:Bool = true; // images go to the GPU and the RAM copy is freed (set false if a script needs to read pixels)
	public static var songStreamed:Bool = false; // true when Inst/Voices are streamed: their playback clock (music.time) jumps ~0.8 s, so the sync guard is skipped
	public static var STREAM_LONG_SONGS:Bool = false; // streaming only for very long songs (see STREAM_MIN_BYTES); short songs keep the normal full decode
	public static var STREAM_MIN_BYTES:Int = 15 * 1024 * 1024; // a song streams only if its Inst/Voices is >= 15 MB (~18+ min at 112 kbps). Normal songs keep the full decode (exact timing). Raise it if a long song still has delay, lower it if RAM is too high.
	// Prints how much the Haxe heap uses (Gc.memInfo64, no 2 GB overflow). Compare with Task Manager:
	// if Task Manager is much higher, the rest is outside the Haxe heap (OpenAL, GPU textures/shaders).
	// Cheap version of memTrace for use WHILE a song is playing: only remembers the event name (the spike logger reads it)
	// Writes one line to spikes.txt every 5 s while the song plays (heap + total size of cached graphics),
	// so after a silent crash the last lines show whether memory was climbing. Does not change any behaviour.
	static var nextTickAt:Float = 0;
	// MEMORY GUARD: if the cached graphics (about what the GPU holds) or the Haxe heap go over these limits, memTick() first frees
	// every unused graphic; if it is still over, it returns true and PlayState sends the player to the main menu BEFORE the OS
	// kills the game (a real out-of-memory closes the game with no error and cannot be caught). 0 = that check is off.
	// These numbers are a starting point: look at the [TICK] lines in spikes.txt and set them a bit above what a normal song reaches.
	public static var MEM_GUARD_GFX_MB:Float = 0;
	public static var MEM_GUARD_HEAP_MB:Float = 0;

	// ON-DEMAND MEMORY RELIEF: frees memory only when it is needed (soft limits, below the hard MEMORY GUARD limits above),
	// and right after a character is swapped away. Does nothing while memory is under the soft limits.
	public static var SOFT_GFX_MB:Float = 0;
	public static var SOFT_HEAP_MB:Float = 0;
	static var lastRelieveAt:Float = 0;
	static var lastRelieveGcAt:Float = 0;

	public static function memoryPressure():Bool
	{
		#if cpp
		var heapMB:Float = cpp.vm.Gc.memInfo64(cpp.vm.Gc.MEM_INFO_USAGE) / 1048576;
		return (SOFT_HEAP_MB > 0 && heapMB > SOFT_HEAP_MB) || (SOFT_GFX_MB > 0 && graphicsMB() > SOFT_GFX_MB);
		#else
		return false;
		#end
	}

	// force = true: free now (used after unloading a character / before loading one). false: only if under pressure, at most every 3 s.
	// The Haxe GC (which can hitch ~100 ms) runs only if something was really freed, or the heap is over the soft limit (then at most every 15 s).
	public static function relieveMemory(?force:Bool = false):Bool
	{
		#if cpp
		var now:Float = haxe.Timer.stamp();
		if (!force && now - lastRelieveAt < 3) return false;
		if (!force && !memoryPressure()) { lastRelieveAt = now; return false; }
		lastRelieveAt = now;
		var freed:Int = sweepUnusedGraphics(0);
		var texts:Int = purgeOrphanTextGraphics();
		var heapMB:Float = cpp.vm.Gc.memInfo64(cpp.vm.Gc.MEM_INFO_USAGE) / 1048576;
		var heapHigh:Bool = SOFT_HEAP_MB > 0 && heapMB > SOFT_HEAP_MB && now - lastRelieveGcAt > 15;
		if (freed > 0 || heapHigh)
		{
			cpp.vm.Gc.run(true);
			lastRelieveGcAt = now;
		}
		markEvent('memory relief: freed ' + freed + ' graphics, ' + texts + ' text graphics');
		return freed > 0 || texts > 0;
		#else
		return false;
		#end
	}

	static function graphicsMB():Float
	{
		var mb:Float = 0;
		@:privateAccess
		for (key in FlxG.bitmap._cache.keys())
		{
			var g:FlxGraphic = FlxG.bitmap._cache.get(key);
			if (g == null || g.bitmap == null) continue;
			mb += g.width * g.height * 4 / 1048576;
		}
		return mb;
	}

	// Writes one line to spikes.txt every 5 s while the song plays. Returns true when the memory guard says the song must stop.
	public static function memTick(songPos:Float):Bool
	{
		#if (cpp && sys)
		var now:Float = haxe.Timer.stamp();
		if (now < nextTickAt) return false;
		nextTickAt = now + 5;
		var heapMB:Float = cpp.vm.Gc.memInfo64(cpp.vm.Gc.MEM_INFO_USAGE) / 1048576;
		var gMB:Float = graphicsMB();
		var over:Bool = (MEM_GUARD_GFX_MB > 0 && gMB > MEM_GUARD_GFX_MB) || (MEM_GUARD_HEAP_MB > 0 && heapMB > MEM_GUARD_HEAP_MB);
		if (over)
		{
			sweepUnusedGraphics(0);
			cpp.vm.Gc.run(true);
			heapMB = cpp.vm.Gc.memInfo64(cpp.vm.Gc.MEM_INFO_USAGE) / 1048576;
			gMB = graphicsMB();
			over = (MEM_GUARD_GFX_MB > 0 && gMB > MEM_GUARD_GFX_MB) || (MEM_GUARD_HEAP_MB > 0 && heapMB > MEM_GUARD_HEAP_MB);
		}
		try
		{
			var out = sys.io.File.append('spikes.txt', false);
			out.writeString('[TICK] song ' + Math.round(songPos) + ' | heap ' + Math.round(heapMB) + ' MB (reserved ' + Math.round(cpp.vm.Gc.memInfo64(cpp.vm.Gc.MEM_INFO_RESERVED) / 1048576) + ' MB) | graphics ' + Math.round(gMB) + ' MB | last event: ' + lastMemEvent + (over ? ' | MEMORY GUARD: leaving the song' : '') + '\n');
			out.close();
		}
		catch (e:Dynamic) {}
		return over;
		#else
		return false;
		#end
	}

	public static function markEvent(tag:String):Void
	{
		lastMemEvent = tag;
		lastMemEventAt = haxe.Timer.stamp();
	}

	public static function memTrace(tag:String):Void
	{
		lastMemEvent = tag;
		lastMemEventAt = haxe.Timer.stamp();
		#if cpp
		var heapMB:Float = cpp.vm.Gc.memInfo64(cpp.vm.Gc.MEM_INFO_USAGE) / 1048576;

		// every graphic still cached: width * height * 4 bytes is what it costs in RAM/GPU
		var texCount:Int = 0;
		var texMB:Float = 0;
		var biggestKey:String = '';
		var biggestMB:Float = 0;
		var curBig:Map<String, Bool> = new Map<String, Bool>();
		var newBig:Array<String> = [];
		var allKeys:Map<String, Bool> = new Map<String, Bool>();
		var newKeys:Array<String> = [];
		var ramCopies:Int = 0; // graphics whose pixels are STILL in RAM (should be 0 with CACHE_ON_GPU)
		var ramCopyMB:Float = 0;
		var ramBig:Array<String> = [];
		@:privateAccess
		for (key in FlxG.bitmap._cache.keys())
		{
			var g:FlxGraphic = FlxG.bitmap._cache.get(key);
			if (g == null || g.bitmap == null) continue;
			var mb:Float = g.width * g.height * 4 / 1048576;
			if (g.bitmap.image != null) { ramCopies++; ramCopyMB += mb; if (mb >= 8) ramBig.push(key + ' ' + Math.round(mb) + ' MB'); }
			texCount++;
			texMB += mb;
			allKeys.set(key, true);
			if (!lastAllKeys.exists(key)) newKeys.push(key);
			if (mb > biggestMB) { biggestMB = mb; biggestKey = key; }
			if (mb >= 8)
			{
				curBig.set(key, true);
				if (!lastBigKeys.exists(key)) newBig.push(key + ' ' + Math.round(mb) + ' MB');
			}
		}

		// every cached sound: decoded PCM (streamed sounds have no decoded data)
		var sndCount:Int = 0;
		var sndMB:Float = 0;
		for (key in currentTrackedSounds.keys())
		{
			var snd:Sound = currentTrackedSounds.get(key);
			sndCount++;
			@:privateAccess
			if (snd != null && snd.__buffer != null && snd.__buffer.data != null)
				sndMB += snd.__buffer.data.length / 1048576;
		}

		var line:String = '[MEM] ' + tag + ' | Haxe heap: ' + Math.round(heapMB) + ' MB | graphics: ' + texCount + ' (' + Math.round(texMB) + ' MB, biggest: ' + biggestKey + ' ' + Math.round(biggestMB) + ' MB) | sounds: ' + sndCount + ' (' + Math.round(sndMB) + ' MB decoded) | RAM copies still alive: ' + ramCopies + ' (' + Math.round(ramCopyMB) + ' MB)';
		if (newBig.length > 0) line += ' | new >=8MB: ' + newBig.join(', ');
		if (ramBig.length > 0) line += ' | RAM copies >=8MB: ' + ramBig.join(', ');
		if (newKeys.length >= 300)
		{
			var sample:Array<String> = [];
			var step:Int = Std.int(newKeys.length / 8);
			for (i in 0...8) sample.push(newKeys[i * step]);
			line += ' | +' + newKeys.length + ' gráficos nuevos, ejemplos: ' + sample.join(' ; ');
		}
		lastAllKeys = allKeys;
		lastBigKeys = curBig;
		trace(line);
		#if sys
		try
		{
			var out = sys.io.File.append('memlog.txt', false);
			out.writeString(line + '\n');
			out.close();
		}
		catch (e:Dynamic) {}
		#end
		#end
	}

	#if (sys && MODS_ALLOWED && cpp)
	// Inst and Voices of a song must use the SAME mode: if one streams and the other is fully decoded they start with
	// different latency and drift apart. So the decision is made per song folder, from its biggest main track.
	static function shouldStream(file:String):Bool
	{
		var dir:String = file.substr(0, file.lastIndexOf('/') + 1);
		var biggest:Int = FileSystem.stat(file).size;
		for (name in ['Inst.ogg', 'Voices.ogg'])
		{
			var sibling:String = dir + name;
			if (FileSystem.exists(sibling))
			{
				var size:Int = FileSystem.stat(sibling).size;
				if (size > biggest) biggest = size;
			}
		}
		return biggest >= STREAM_MIN_BYTES;
	}
	#end

	static function loadSoundFile(file:String, folder:String):Sound
	{
		#if (sys && MODS_ALLOWED && cpp)
		if (STREAM_LONG_SONGS && folder == 'songs')
		{
			try
			{
				if (FileSystem.exists(file) && shouldStream(file))
				{
					var buffer:AudioBuffer = AudioBuffer.fromVorbisFile(VorbisFile.fromFile(file));
					if (buffer != null)
					{
						var streamed:Sound = Sound.fromAudioBuffer(buffer);
						if (streamed != null && streamed.length > 0)
						{
							songStreamed = true;
							trace('streaming long song: ' + file);
							return streamed;
						}
					}
				}
			}
			catch (e:Dynamic)
			{
				trace('streaming failed, using full decode: ' + e);
			}
		}
		#end
		return Sound.fromFile(file);
	}

	public static var currentTrackedSounds:Map<String, Sound> = [];
	public static function returnSound(path:String, key:String, ?library:String) {
		#if MODS_ALLOWED
		var file:String = modsSounds(path, key);
		if(FileSystem.exists(file)) {
			if(!currentTrackedSounds.exists(file)) {
				currentTrackedSounds.set(file, loadSoundFile(file, path));
			}
			localTrackedAssets.push(key);
			return currentTrackedSounds.get(file);
		}
		#end
		// I hate this so god damn much
		var gottenPath:String = getPath('$path/$key.$SOUND_EXT', SOUND, library);	
		gottenPath = gottenPath.substring(gottenPath.indexOf(':') + 1, gottenPath.length);
		// trace(gottenPath);
		if(!currentTrackedSounds.exists(gottenPath)) 
		#if MODS_ALLOWED
			currentTrackedSounds.set(gottenPath, loadSoundFile('./' + gottenPath, path));
		#else
			currentTrackedSounds.set(gottenPath, OpenFlAssets.getSound(getPath('$path/$key.$SOUND_EXT', SOUND, library)));
		#end
		localTrackedAssets.push(key);
		return currentTrackedSounds.get(gottenPath);
	}
	
	#if MODS_ALLOWED
	inline static public function mods(key:String = '') {
		return 'mods/' + key;
	}
	
	inline static public function modsFont(key:String) {
		return modFolders('fonts/' + key);
	}

	inline static public function modsJson(key:String) {
		return modFolders('data/' + key + '.json');
	}

	inline static public function modsVideo(key:String) {
		return modFolders('videos/' + key + '.' + VIDEO_EXT);
	}

	inline static public function modsSounds(path:String, key:String) {
		return modFolders(path + '/' + key + '.' + SOUND_EXT);
	}

	inline static public function modsImages(key:String) {
		return modFolders('images/' + key + '.png');
	}

	inline static public function modsXml(key:String) {
		return modFolders('images/' + key + '.xml');
	}

	inline static public function modsTxt(key:String) {
		return modFolders('images/' + key + '.txt');
	}

	inline static public function modsAchievements(key:String) {
		return modFolders('achievements/' + key + '.json');
	}

	static public function modFolders(key:String) {
		if(currentModDirectory != null && currentModDirectory.length > 0) {
			var fileToCheck:String = mods(currentModDirectory + '/' + key);
			if(FileSystem.exists(fileToCheck)) {
				return fileToCheck;
			}
		}
		return 'mods/' + key;
	}

	static public function getModDirectories():Array<String> {
		var list:Array<String> = [];
		var modsFolder:String = Paths.mods();
		if(FileSystem.exists(modsFolder)) {
			for (folder in FileSystem.readDirectory(modsFolder)) {
				var path = haxe.io.Path.join([modsFolder, folder]);
				if (sys.FileSystem.isDirectory(path) && !Paths.ignoreModFolders.contains(folder) && !list.contains(folder)) {
					list.push(folder);
				}
			}
		}
		return list;
	}
	#end
}

typedef LiteInfo = {fx:Float, fy:Float, w0:Float, h0:Float, xml:String}

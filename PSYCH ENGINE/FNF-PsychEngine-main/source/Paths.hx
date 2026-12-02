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
	public static function clearUnusedMemory() {
		// clear non local assets in the tracked assets list
		for (key in currentTrackedAssets.keys()) {
			// if it is not currently contained within the used local assets
			if (!localTrackedAssets.contains(key) 
				&& !dumpExclusions.contains(key)) {
				// get rid of it
				var obj = currentTrackedAssets.get(key);
				@:privateAccess
				if (obj != null) {
					openfl.Assets.cache.removeBitmapData(key);
					FlxG.bitmap._cache.remove(key);
					obj.destroy();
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
		for (key in FlxG.bitmap._cache.keys())
		{
			var obj = FlxG.bitmap._cache.get(key);
			if (obj != null && !currentTrackedAssets.exists(key)) {
				openfl.Assets.cache.removeBitmapData(key);
				FlxG.bitmap._cache.remove(key);
				obj.destroy();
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
		openfl.Assets.cache.clear("songs");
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

	inline static public function getSparrowAtlas(key:String, ?library:String):FlxAtlasFrames
	{
		#if MODS_ALLOWED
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
	public static var currentTrackedAssets:Map<String, FlxGraphic> = [];
	public static function returnGraphic(key:String, ?library:String) {
		#if MODS_ALLOWED
		if(FileSystem.exists(modsImages(key))) {
			if(!currentTrackedAssets.exists(key)) {
				var newBitmap:BitmapData = BitmapData.fromFile(modsImages(key));
				if (CACHE_ON_GPU && newBitmap != null) {
					@:privateAccess {
						newBitmap.lock();
						if (newBitmap.__texture == null) {
							newBitmap.image.premultiplied = true;
							newBitmap.getTexture(FlxG.stage.context3D);
						}
						newBitmap.getSurface();
						newBitmap.disposeImage();
						newBitmap.image.data = null;
						newBitmap.image = null;
						newBitmap.readable = true;
					}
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

	// Long songs: instead of decoding the whole ogg to PCM in RAM (~370 MB per track for 35 min),
	// open it as a streamed Vorbis file. If anything fails it falls back to the normal full decode.
	public static var GC_AFTER_BIG_MB:Float = 64;
	static var lastBigKeys:Map<String, Bool> = new Map<String, Bool>();
	public static var allowForcedGC:Bool = true;
	public static var lastMemEvent:String = '';
	public static var lastMemEventAt:Float = 0;
	static var lastAllKeys:Map<String, Bool> = new Map<String, Bool>();
	static var lastTexCountForSample:Int = 0;
	public static var CACHE_ON_GPU:Bool = true; // images go to the GPU and the RAM copy is freed (set false if a script needs to read pixels)
	public static var STREAM_LONG_SONGS:Bool = true; // streaming only for very long songs (see STREAM_MIN_BYTES); short songs keep the normal full decode
	public static var STREAM_MIN_BYTES:Int = 15 * 1024 * 1024; // a song streams only if its Inst/Voices is >= 15 MB (~18+ min at 112 kbps). Normal songs keep the full decode (exact timing). Raise it if a long song still has delay, lower it if RAM is too high.
	// Prints how much the Haxe heap uses (Gc.memInfo64, no 2 GB overflow). Compare with Task Manager:
	// if Task Manager is much higher, the rest is outside the Haxe heap (OpenAL, GPU textures/shaders).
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
		@:privateAccess
		for (key in FlxG.bitmap._cache.keys())
		{
			var g:FlxGraphic = FlxG.bitmap._cache.get(key);
			if (g == null || g.bitmap == null) continue;
			var mb:Float = g.width * g.height * 4 / 1048576;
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

		var line:String = '[MEM] ' + tag + ' | Haxe heap: ' + Math.round(heapMB) + ' MB | graphics: ' + texCount + ' (' + Math.round(texMB) + ' MB, biggest: ' + biggestKey + ' ' + Math.round(biggestMB) + ' MB) | sounds: ' + sndCount + ' (' + Math.round(sndMB) + ' MB decoded)';
		if (newBig.length > 0) line += ' | new >=8MB: ' + newBig.join(', ');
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

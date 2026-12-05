package;

import flixel.FlxG;
import flixel.FlxSprite;
import flixel.graphics.frames.FlxAtlasFrames;
import flixel.math.FlxMath;
import flixel.util.FlxColor;
import flash.display.BitmapData;
import editors.ChartingState;
import sys.FileSystem;
import sys.io.File;

using StringTools;

class Note extends FlxSprite
{
	public var strumTime:Float = 0;

	public var mustPress:Bool = false;
	public var noteData:Int = 0;
	public var canBeHit:Bool = false;
	public var tooLate:Bool = false;
	public var wasGoodHit:Bool = false;
	public var ignoreNote:Bool = false;
	public var hitByOpponent:Bool = false;
	public var noteWasHit:Bool = false;
	public var prevNote:Note;

	public var sustainLength:Float = 0;
	public var isSustainNote:Bool = false;
	public var noteType(default, set):String = null;

	public var eventName:String = '';
	public var eventLength:Int = 0;
	public var eventVal1:String = '';
	public var eventVal2:String = '';

	public var colorSwap:ColorSwap;
	public var inEditor:Bool = false;
	public var gfNote:Bool = false;
	private var earlyHitMult:Float = 0.5;

	public static var swagWidth:Float = 160 * 0.7;
	public static var PURP_NOTE:Int = 0;
	public static var GREEN_NOTE:Int = 2;
	public static var BLUE_NOTE:Int = 1;
	public static var RED_NOTE:Int = 3;

	// Lua shit
	public var noteSplashDisabled:Bool = false;
	public var noteSplashTexture:String = null;
	public var noteSplashHue:Float = 0;
	public var noteSplashSat:Float = 0;
	public var noteSplashBrt:Float = 0;

	public var offsetX:Float = 0;
	public var offsetY:Float = 0;
	public var offsetAngle:Float = 0;
	public var multAlpha:Float = 1;

	public var copyX:Bool = true;
	public var copyY:Bool = true;
	public var copyAngle:Bool = true;
	public var copyAlpha:Bool = true;

	//public var hitHealth:Float = 0.023;
	//public var missHealth:Float = 0.0475;
	//Changing the values to make this mod more unforgiving (less health gain then usual and way more health loss on miss)
	public var hitHealth:Float = 0.02;
	public var missHealth:Float = 0.125;

	public var texture(default, set):String = null;

	//Atlas cache: Paths.getSparrowAtlas can read/parse the XML on every call, and it was called once PER NOTE.
	static var frameCache:Map<String, FlxAtlasFrames> = new Map<String, FlxAtlasFrames>();
	public static function clearFrameCache():Void
	{
		frameCache.clear();
	}
	static function getCachedFrames(key:String):FlxAtlasFrames
	{
		var cached:FlxAtlasFrames = frameCache.get(key);
		if(cached == null || cached.parent == null || cached.parent.bitmap == null)
		{
			cached = Paths.getSparrowAtlas(key);
			if(cached != null) frameCache.set(key, cached);
		}
		return cached;
	}


	// ---- skins elegidas en Visuals and UI ----
	// notas: assets/shared/images/noteShit/<nombre>.png + .xml | splashes: assets/shared/images/noteShitSplashes/<nombre>.png + .xml
	// Una skin solo se acepta si su .xml trae TODAS las animaciones que el juego va a pedir; si no, no aparece en el selector.
	public static inline var NOTE_FOLDER:String = 'noteShit';
	public static inline var SPLASH_FOLDER:String = 'noteShitSplashes';
	static inline var SKIN_ROOT:String = 'assets/shared/images/';

	// '|' = alternativas (basta con que exista una)
	static var SKIN_NOTE_FRAMES:Array<String> = [
		'arrowUP', 'arrowDOWN', 'arrowLEFT', 'arrowRIGHT',
		'left press', 'down press', 'up press', 'right press',
		'left confirm', 'down confirm', 'up confirm', 'right confirm',
		'green0', 'red0', 'blue0', 'purple0',
		'pruple end hold|purple end hold', 'green hold end', 'red hold end', 'blue hold end',
		'purple hold piece', 'green hold piece', 'red hold piece', 'blue hold piece'
	];

	static var SKIN_SPLASH_FRAMES:Array<String> = [
		'note splash blue 1', 'note splash blue 2',
		'note splash green 1', 'note splash green 2',
		'note splash purple 1', 'note splash purple 2',
		'note splash red 1', 'note splash red 2'
	];

	static var skinValidCache:Map<String, Bool> = new Map<String, Bool>();

	static function isSkinValid(folder:String, name:String, frames:Array<String>):Bool
	{
		if(name == null || name.length < 1 || name == 'Default') return false;
		if(name.indexOf('/') != -1 || name.indexOf('\\') != -1 || name.indexOf('..') != -1) return false;

		var key:String = folder + '/' + name;
		if(skinValidCache.exists(key)) return skinValidCache.get(key);

		var ok:Bool = false;
		try
		{
			var base:String = SKIN_ROOT + folder + '/' + name;
			if(FileSystem.exists(base + '.png') && FileSystem.exists(base + '.xml'))
			{
				var xml:String = File.getContent(base + '.xml');
				ok = true;
				for (entry in frames)
				{
					var found:Bool = false;
					for (alt in entry.split('|'))
					{
						// el nombre del frame tiene que EMPEZAR con el prefijo (igual que addByPrefix)
						if(new EReg('name=["\']' + alt, '').match(xml)) { found = true; break; }
					}
					if(!found)
					{
						trace('Skin "' + key + '" descartada: falta "' + entry + '" en el xml');
						ok = false;
						break;
					}
				}
			}
		}
		catch(e:Dynamic)
		{
			trace('No se pudo revisar la skin "' + key + '": ' + e);
			ok = false;
		}
		skinValidCache.set(key, ok);
		return ok;
	}

	// 'Default' + cada skin completa de la carpeta
	static function listSkinFolder(folder:String, frames:Array<String>):Array<String>
	{
		var names:Array<String> = [];
		var dir:String = SKIN_ROOT + folder;
		try
		{
			if(FileSystem.exists(dir) && FileSystem.isDirectory(dir))
			{
				for (file in FileSystem.readDirectory(dir))
				{
					if(!file.toLowerCase().endsWith('.png')) continue;
					var name:String = file.substr(0, file.length - 4);
					if(!names.contains(name) && isSkinValid(folder, name, frames)) names.push(name);
				}
			}
		}
		catch(e:Dynamic) { trace('No se pudo leer ' + dir + ': ' + e); }
		names.sort(function(a:String, b:String) return a < b ? -1 : (a > b ? 1 : 0));
		names.insert(0, 'Default');
		return names;
	}

	public static function listNoteSkins():Array<String> return listSkinFolder(NOTE_FOLDER, SKIN_NOTE_FRAMES);
	public static function listSplashSkins():Array<String> return listSkinFolder(SPLASH_FOLDER, SKIN_SPLASH_FRAMES);

	// textura de la skin elegida, o null si se usa la Default (o la skin no es valida / es stage pixel)
	public static function noteSkinTexture():String
	{
		if(PlayState.isPixelStage) return null;
		var name:String = ClientPrefs.noteSkinName;
		if(!isSkinValid(NOTE_FOLDER, name, SKIN_NOTE_FRAMES)) return null;
		return NOTE_FOLDER + '/' + name;
	}

	public static function splashSkinTexture():String
	{
		var name:String = ClientPrefs.splashSkinName;
		if(!isSkinValid(SPLASH_FOLDER, name, SKIN_SPLASH_FRAMES)) return null;
		return SPLASH_FOLDER + '/' + name;
	}

	public var noAnimation:Bool = false;
	var customSkinLoaded:Bool = false;
	public var hitCausesMiss:Bool = false;
	public var distance:Float = 2000;//plan on doing scroll directions soon -bb

	private function set_texture(value:String):String {
		if(texture != value) {
			reloadNote('', value);
		}
		texture = value;
		return value;
	}

	private function set_noteType(value:String):String {
		noteSplashTexture = PlayState.SONG.splashSkin;
		colorSwap.hue = ClientPrefs.arrowHSV[noteData % 4][0] / 360;
		colorSwap.saturation = ClientPrefs.arrowHSV[noteData % 4][1] / 100;
		colorSwap.brightness = ClientPrefs.arrowHSV[noteData % 4][2] / 100;

		if(noteData > -1 && noteType != value) {
			switch(value) {
				case 'Hurt Note':
					ignoreNote = mustPress;
					reloadNote('HURT');
					noteSplashTexture = 'HURTnoteSplashes';
					colorSwap.hue = 0;
					colorSwap.saturation = 0;
					colorSwap.brightness = 0;
					if(isSustainNote) {
						missHealth = 0.1;
					} else {
						missHealth = 0.3;
					}
					hitCausesMiss = true;
				case 'No Animation':
					noAnimation = true;
				case 'GF Sing':
					gfNote = true;
				case 'Dodge Notes':
					reloadNote('', 'DODGENOTE_assets');
					noteSplashTexture = 'dodgenoteSplashes';
					colorSwap.hue = 0;
					colorSwap.saturation = 0;
					colorSwap.brightness = 0;
					hitHealth = 0;
					missHealth = isSustainNote ? 0 : 0.6;
					if(mustPress) noAnimation = true;
				case 'Invisible Hurt Note':
					ignoreNote = mustPress;
					copyAlpha=false;
					alpha=0; //Makes them invisible.
					reloadNote('HURT');
					noteSplashTexture = 'HURTnoteSplashes';
					colorSwap.hue = 0;
					colorSwap.saturation = 0;
					colorSwap.brightness = 0;
					if(isSustainNote) {
						missHealth = 0.05;
					} else {
						missHealth = 0.15;
					}
					hitCausesMiss = true;
			}
			noteType = value;
		}
		noteSplashHue = colorSwap.hue;
		noteSplashSat = colorSwap.saturation;
		noteSplashBrt = colorSwap.brightness;
		return value;
	}

	public function new(strumTime:Float, noteData:Int, ?prevNote:Note, ?sustainNote:Bool = false, ?inEditor:Bool = false)
	{
		super();

		if (prevNote == null)
			prevNote = this;

		this.prevNote = prevNote;
		isSustainNote = sustainNote;
		this.inEditor = inEditor;

		x += (ClientPrefs.middleScroll ? PlayState.STRUM_X_MIDDLESCROLL : PlayState.STRUM_X) + 50;
		// MAKE SURE ITS DEFINITELY OFF SCREEN?
		y -= 2000;
		this.strumTime = strumTime;
		if(!inEditor) this.strumTime += ClientPrefs.noteOffset;

		this.noteData = noteData;

		if(noteData > -1) {
			texture = '';
			colorSwap = new ColorSwap();
			shader = colorSwap.shader;

			x += swagWidth * (noteData % 4);
			if(!isSustainNote) { //Doing this 'if' check to fix the warnings on Senpai songs
				var animToPlay:String = '';
				switch (noteData % 4)
				{
					case 0:
						animToPlay = 'purple';
					case 1:
						animToPlay = 'blue';
					case 2:
						animToPlay = 'green';
					case 3:
						animToPlay = 'red';
				}
				animation.play(animToPlay + 'Scroll');
			}
		}

		// trace(prevNote);

		if (isSustainNote && prevNote != null)
		{
			alpha = 0.6;
			multAlpha = 0.6;
			if(ClientPrefs.downScroll) flipY = true;

			offsetX += width / 2;
			copyAngle = false;

			switch (noteData)
			{
				case 0:
					animation.play('purpleholdend');
				case 1:
					animation.play('blueholdend');
				case 2:
					animation.play('greenholdend');
				case 3:
					animation.play('redholdend');
			}

			updateHitbox();

			offsetX -= width / 2;

			if (PlayState.isPixelStage)
				offsetX += 30;

			if (prevNote.isSustainNote)
			{
				switch (prevNote.noteData)
				{
					case 0:
						prevNote.animation.play('purplehold');
					case 1:
						prevNote.animation.play('bluehold');
					case 2:
						prevNote.animation.play('greenhold');
					case 3:
						prevNote.animation.play('redhold');
				}

				prevNote.scale.y *= Conductor.stepCrochet / 100 * 1.05;
				if(PlayState.instance != null)
				{
					prevNote.scale.y *= PlayState.instance.songSpeed;
				}

				if(PlayState.isPixelStage) {
					prevNote.scale.y *= 1.19;
				}
				prevNote.updateHitbox();
				// prevNote.setGraphicSize();
			}

			if(PlayState.isPixelStage) {
				scale.y *= PlayState.daPixelZoom;
				updateHitbox();
			}
		} else if(!isSustainNote) {
			earlyHitMult = 1;
		}
		x += offsetX;
	}

	function reloadNote(?prefix:String = '', ?texture:String = '', ?suffix:String = '') {
		if(prefix == null) prefix = '';
		if(texture == null) texture = '';
		if(suffix == null) suffix = '';
		
		var skin:String = texture;
		var useCustomSkin:Bool = false;
		if(texture.length < 1) {
			skin = PlayState.SONG.arrowSkin;
			if(skin == null || skin.length < 1) {
				skin = 'NOTE_assets';
				//skin elegida en Visuals and UI (ya validada). Solo notas normales: Hurt/Dodge usan prefijo o textura propia
				if(prefix.length < 1 && suffix.length < 1) {
					var userSkin:String = noteSkinTexture();
					if(userSkin != null) {
						skin = userSkin;
						useCustomSkin = true;
					}
				}
			}
		}

		var animName:String = null;
		if(animation.curAnim != null) {
			animName = animation.curAnim.name;
		}

		var arraySkin:Array<String> = skin.split('/');
		arraySkin[arraySkin.length-1] = prefix + arraySkin[arraySkin.length-1] + suffix;

		var lastScaleY:Float = scale.y;
		var blahblah:String = arraySkin.join('/');
		if(PlayState.isPixelStage) {
			if(isSustainNote) {
				loadGraphic(Paths.image('pixelUI/' + blahblah + 'ENDS'));
				width = width / 4;
				height = height / 2;
				loadGraphic(Paths.image('pixelUI/' + blahblah + 'ENDS'), true, Math.floor(width), Math.floor(height));
			} else {
				loadGraphic(Paths.image('pixelUI/' + blahblah));
				width = width / 4;
				height = height / 5;
				loadGraphic(Paths.image('pixelUI/' + blahblah), true, Math.floor(width), Math.floor(height));
			}
			setGraphicSize(Std.int(width * PlayState.daPixelZoom));
			loadPixelNoteAnims();
			antialiasing = false;
		} else {
			//si venia de una skin custom, se borran sus animaciones: con otro atlas sus indices de frame ya no sirven
			if(customSkinLoaded) animation.destroyAnimations();
			frames = getCachedFrames(blahblah);
			loadNoteAnims();
			antialiasing = ClientPrefs.globalAntialiasing;
		}
		customSkinLoaded = useCustomSkin;
		if(isSustainNote) {
			scale.y = lastScaleY;
		}
		updateHitbox();

		if(animName != null)
			animation.play(animName, true);

		if(inEditor) {
			setGraphicSize(ChartingState.GRID_SIZE, ChartingState.GRID_SIZE);
			updateHitbox();
		}
	}

	function loadNoteAnims() {
		animation.addByPrefix('greenScroll', 'green0');
		animation.addByPrefix('redScroll', 'red0');
		animation.addByPrefix('blueScroll', 'blue0');
		animation.addByPrefix('purpleScroll', 'purple0');

		if (isSustainNote)
		{
			animation.addByPrefix('purpleholdend', 'pruple end hold');
			if(!animation.exists('purpleholdend')) animation.addByPrefix('purpleholdend', 'purple end hold'); //skins sin el typo del atlas original
			animation.addByPrefix('greenholdend', 'green hold end');
			animation.addByPrefix('redholdend', 'red hold end');
			animation.addByPrefix('blueholdend', 'blue hold end');

			animation.addByPrefix('purplehold', 'purple hold piece');
			animation.addByPrefix('greenhold', 'green hold piece');
			animation.addByPrefix('redhold', 'red hold piece');
			animation.addByPrefix('bluehold', 'blue hold piece');
		}

		setGraphicSize(Std.int(width * 0.7));
		updateHitbox();
	}

	function loadPixelNoteAnims() {
		if(isSustainNote) {
			animation.add('purpleholdend', [PURP_NOTE + 4]);
			animation.add('greenholdend', [GREEN_NOTE + 4]);
			animation.add('redholdend', [RED_NOTE + 4]);
			animation.add('blueholdend', [BLUE_NOTE + 4]);

			animation.add('purplehold', [PURP_NOTE]);
			animation.add('greenhold', [GREEN_NOTE]);
			animation.add('redhold', [RED_NOTE]);
			animation.add('bluehold', [BLUE_NOTE]);
		} else {
			animation.add('greenScroll', [GREEN_NOTE + 4]);
			animation.add('redScroll', [RED_NOTE + 4]);
			animation.add('blueScroll', [BLUE_NOTE + 4]);
			animation.add('purpleScroll', [PURP_NOTE + 4]);
		}
	}

	override function destroy()
	{
		//Break the chain of notes: each note pointed to the previous one, so ALL the dead notes of the song stayed in memory
		prevNote = null;
		super.destroy();
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);

		if (mustPress)
		{
			// ok river
			if (strumTime > Conductor.songPosition - (hitCausesMiss ? Conductor.safeZoneOffsetHURTNOTE:Conductor.safeZoneOffset)
				&& strumTime < Conductor.songPosition + ((hitCausesMiss ? Conductor.safeZoneOffsetHURTNOTE:Conductor.safeZoneOffset) * earlyHitMult))
				canBeHit = true;
			else
				canBeHit = false;

			if (strumTime < Conductor.songPosition - (hitCausesMiss ? Conductor.safeZoneOffsetHURTNOTE:Conductor.safeZoneOffset) && !wasGoodHit)
				tooLate = true;
		}
		else
		{
			canBeHit = false;

			if (strumTime < Conductor.songPosition + ((hitCausesMiss ? Conductor.safeZoneOffsetHURTNOTE:Conductor.safeZoneOffset) * earlyHitMult))
			{
				if((isSustainNote && prevNote.wasGoodHit) || strumTime <= Conductor.songPosition)
					wasGoodHit = true;
			}
		}

		if (tooLate && !inEditor)
		{
			if (alpha > 0.3)
				alpha = 0.3;
		}
	}
}

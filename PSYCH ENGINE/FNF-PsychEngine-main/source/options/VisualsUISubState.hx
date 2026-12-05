package options;

#if desktop
import Discord.DiscordClient;
#end
import flash.text.TextField;
import flixel.FlxG;
import flixel.FlxSprite;
import flixel.addons.display.FlxGridOverlay;
import flixel.group.FlxGroup.FlxTypedGroup;
import flixel.math.FlxMath;
import flixel.text.FlxText;
import flixel.util.FlxColor;
import lime.utils.Assets;
import flixel.FlxSubState;
import flash.text.TextField;
import flixel.FlxG;
import flixel.FlxSprite;
import flixel.util.FlxSave;
import haxe.Json;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;
import flixel.util.FlxTimer;
import flixel.input.keyboard.FlxKey;
import flixel.graphics.FlxGraphic;
import Controls;
import Note;
import StrumNote;
import NoteSplash;
import sys.FileSystem;

using StringTools;

class VisualsUISubState extends BaseOptionsMenu
{
	var noteSkinOption:Option;
	var splashSkinOption:Option;

	// ---- vista previa: las flechas bajan desde arriba sujetas por las pincers ----
	public var notes:FlxTypedGroup<StrumNote>;
	public var splashes:FlxTypedGroup<NoteSplash>;
	var pincerGroup:FlxTypedGroup<FlxSprite>;
	var pincers:Array<FlxSprite> = [];
	static inline var NOTE_Y:Float = 90;      // y de las flechas cuando se ven
	static inline var HIDDEN_Y:Float = -200;  // y de las flechas escondidas
	static inline var GRIP_X:Float = 425;     // punto de agarre dentro de pincer-close.png (522x293)
	static inline var GRIP_Y:Float = 142;
	static inline var PARK:Float = 340;       // down/up esperan su pincer arriba, fuera de pantalla
	var slide:Float = HIDDEN_Y;
	var pulls:Array<Float> = [0, 0, 0, 0];
	var lifts:Array<Float> = [0, PARK, PARK, 0]; // desplazamiento extra solo de la pincer
	var tweens:Array<FlxTween> = [null, null, null, null];
	var slideTween:FlxTween;
	var notesShown:Bool = false;
	var previewOk:Bool = true;        // si algo falla al armar la vista previa, el menu abre igual sin ella
	var dummySong:Bool = false;

	static var ROOTS:Array<String> = ['mods/images/', 'assets/shared/images/', 'assets/images/'];

	// true si existen <nombre>.png y <nombre>.xml dentro de la carpeta de skins
	public static function skinFilesExist(folder:String, name:String):Bool
	{
		for (root in ROOTS)
			if (FileSystem.exists(root + folder + '/' + name + '.png') && FileSystem.exists(root + folder + '/' + name + '.xml')) return true;
		return false;
	}

	// 'Default' + cada skin que tenga .png y .xml
	public static function listSkins(folder:String):Array<String>
	{
		var names:Array<String> = [];
		for (root in ROOTS)
		{
			var dir:String = root + folder;
			if (!FileSystem.exists(dir) || !FileSystem.isDirectory(dir)) continue;
			for (file in FileSystem.readDirectory(dir))
			{
				if (!file.toLowerCase().endsWith('.png')) continue;
				var name:String = file.substr(0, file.length - 4);
				if (!names.contains(name) && skinFilesExist(folder, name)) names.push(name);
			}
		}
		names.sort(function(a:String, b:String) return a < b ? -1 : (a > b ? 1 : 0));
		names.insert(0, 'Default');
		return names;
	}

	public function new()
	{
		title = 'Visuals and UI';
		rpcTitle = 'Visuals & UI Settings Menu'; //for Discord Rich Presence
		Paths.setCurrentLevel('shared'); //para que el menu tambien encuentre assets/shared/images

		notes = new FlxTypedGroup<StrumNote>();
		splashes = new FlxTypedGroup<NoteSplash>();
		pincerGroup = new FlxTypedGroup<FlxSprite>();
		// StrumNote y NoteSplash leen PlayState.SONG en su constructor; en el menu puede ser null
		if (PlayState.SONG == null)
		{
			PlayState.SONG = cast {song: '', notes: [], events: [], bpm: 100.0, speed: 1.0, needsVoices: false, arrowSkin: null, splashSkin: null, player1: 'bf', player2: 'dad', gfVersion: 'gf', stage: 'stage'};
			dummySong = true;
		}
		try
		{
			for (i in 0...4)
			{
				var note:StrumNote = new StrumNote(370 + (560 / 4) * i, HIDDEN_Y, i, 0);
				changeNoteSkin(note);
				notes.add(note);

				var splash:NoteSplash = new NoteSplash(0, 0, 0);
				splash.ID = i;
				splash.kill();
				splashes.add(splash);
			}
			// pincer-close.png tiene el brazo a la izquierda: con 90 grados cuelga de arriba. Tamaño original.
			for (i in 0...4)
			{
				var pincer:FlxSprite = new FlxSprite().loadGraphic(Paths.image('hazard/qt-port/pincer-close'));
				pincer.antialiasing = ClientPrefs.globalAntialiasing;
				pincer.origin.set(GRIP_X, GRIP_Y);
				pincer.angle = 90;
				pincers.push(pincer);
				pincerGroup.add(pincer);
			}

		}
		catch (e:Dynamic)
		{
			previewOk = false;
			trace('No se pudo armar la vista previa de skins: ' + e);
			notes = new FlxTypedGroup<StrumNote>();
			splashes = new FlxTypedGroup<NoteSplash>();
			pincerGroup = new FlxTypedGroup<FlxSprite>();
			pincers = [];
		}

		var noteSkins:Array<String> = listSkins('noteShit');
		if(!noteSkins.contains(ClientPrefs.noteSkinName)) ClientPrefs.noteSkinName = 'Default';
		noteSkinOption = new Option('Note Skins:',
			"Select your prefered Note skin.",
			'noteSkinName',
			'string',
			'Default',
			noteSkins);
		addOption(noteSkinOption);
		noteSkinOption.onChange = onChangeNoteSkin;

		var splashSkins:Array<String> = listSkins('noteSplashesShit');
		if(!splashSkins.contains(ClientPrefs.splashSkinName)) ClientPrefs.splashSkinName = 'Default';
		splashSkinOption = new Option('Splash Skins:',
			"Select your prefered Note Splash skin.",
			'splashSkinName',
			'string',
			'Default',
			splashSkins);
		addOption(splashSkinOption);
		splashSkinOption.onChange = playNoteSplashes;

		var option:Option = new Option('Note Splashes',
			"If unchecked, hitting \"Sick!\" notes won't show particles.",
			'noteSplashes',
			'bool',
			true);
		addOption(option);

		var option:Option = new Option('Hold Covers',
			"If unchecked, hold notes won't show the cover effect while you hold them.",
			'holdCovers',
			'bool',
			true);
		addOption(option);

		var option:Option = new Option('Health Bar Lerp',
			"How fast the health bar slides to its new value. 0 = off (instant), higher = faster.",
			'healthBarLerp',
			'int',
			12);
		option.scrollSpeed = 8;
		option.minValue = 0;
		option.maxValue = 20;
		option.changeValue = 2;
		addOption(option);

		var option:Option = new Option('Hurt note transparency',
			"Allows you to customise how opaque the hurt notes are to allow you to read charts easier.",
			'hurtNoteAlpha',
			'percent',
			1);
		option.scrollSpeed = 1.6;
		option.minValue = 0.0;
		option.maxValue = 1;
		option.changeValue = 0.1;
		option.decimals = 1;
		addOption(option);

		var option:Option = new Option('Hide HUD',
			'If checked, hides most HUD elements.',
			'hideHud',
			'bool',
			false);
		addOption(option);
		
		var option:Option = new Option('Time Bar:',
			"What should the Time Bar display?",
			'timeBarType',
			'string',
			'Time Left',
			['Time Left', 'Time Elapsed', 'Song Name', 'Disabled']);
		addOption(option);

		var option:Option = new Option('Flashing Lights',
			"Uncheck this if you're sensitive to flashing lights!",
			'flashing',
			'bool',
			true);
		addOption(option);

		var option:Option = new Option('Camera Zooms',
			"If unchecked, the camera won't zoom in on a beat hit.",
			'camZooms',
			'bool',
			true);
		addOption(option);

		var option:Option = new Option('Score Text Zoom on Hit',
			"If unchecked, disables the Score text zooming\neverytime you hit a note.",
			'scoreZoom',
			'bool',
			true);
		addOption(option);

		var option:Option = new Option('Health Bar Transparency',
			'How much transparent should the health bar and icons be.',
			'healthBarAlpha',
			'percent',
			1);
		option.scrollSpeed = 1.6;
		option.minValue = 0.0;
		option.maxValue = 1;
		option.changeValue = 0.1;
		option.decimals = 1;
		addOption(option);
		
		#if !mobile
		var option:Option = new Option('FPS Counter',
			'If unchecked, hides FPS Counter.',
			'showFPS',
			'bool',
			true);
		addOption(option);
		option.onChange = onChangeFPSCounter;
		#end

		super();

		add(notes);
		add(pincerGroup);
		add(splashes);
		place();
	}

	override function destroy()
	{
		if (dummySong) PlayState.SONG = null;
		super.destroy();
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		showPreview(curOption == noteSkinOption || curOption == splashSkinOption);
		place();
	}

	// las flechas y sus pincers siguen a slide/pulls/lifts
	function place():Void
	{
		if (!previewOk) return;
		for (i in 0...4)
		{
			var note:StrumNote = notes.members[i];
			note.y = slide - pulls[i];
			pincers[i].setPosition(note.x + note.width * 0.5 - GRIP_X, note.y + note.height * 0.5 - lifts[i] - GRIP_Y);
		}
	}

	function showPreview(value:Bool):Void
	{
		if (!previewOk) return;
		if (notesShown == value) return;
		notesShown = value;
		if (slideTween != null) slideTween.cancel();
		if (!value) splashes.forEachAlive(function(s:NoteSplash) s.kill());
		slideTween = FlxTween.num(slide, value ? NOTE_Y : HIDDEN_Y, 0.3, {ease: FlxEase.quadInOut}, function(v:Float) slide = v);
	}

	function changeNoteSkin(note:StrumNote):Void
	{
		var skin:String = 'NOTE_assets';
		if (ClientPrefs.noteSkinName != 'Default' && skinFilesExist('noteShit', ClientPrefs.noteSkinName))
			skin = 'noteShit/' + ClientPrefs.noteSkinName;

		note.texture = skin; //Load texture and anims
		note.reloadNote();
		note.playAnim('static');
		note.centerOffsets();
		note.centerOrigin();
	}

	// Las pincers retiran las flechas y traen las de la skin nueva
	function onChangeNoteSkin():Void
	{
		if (!previewOk) return;
		splashes.forEachAlive(function(s:NoteSplash) s.kill());
		for (i in 0...4)
			swapLane(i);
	}

	// left/right siempre tienen su pincer. down/up la bajan, se llevan la flecha vieja,
	// traen la nueva y la vuelven a subir (quedan solo las flechas).
	function swapLane(lane:Int):Void
	{
		if (tweens[lane] != null) tweens[lane].cancel();
		var extra:Bool = (lane == 1 || lane == 2);
		var distance:Float = 320;

		var retract:Void->Void = function()
		{
			if (extra) tweens[lane] = FlxTween.num(lifts[lane], PARK, 0.25, {ease: FlxEase.quadIn}, function(v:Float) lifts[lane] = v);
		};
		var bringIn:Void->Void = function()
		{
			changeNoteSkin(notes.members[lane]);
			tweens[lane] = FlxTween.num(pulls[lane], 0, 0.40, {ease: FlxEase.backOut, onComplete: function(twn:FlxTween) retract()}, function(v:Float) pulls[lane] = v);
		};
		var pullOut:Void->Void = function()
		{
			tweens[lane] = FlxTween.num(pulls[lane], distance, 0.28, {ease: FlxEase.backIn, onComplete: function(twn:FlxTween) bringIn()}, function(v:Float) pulls[lane] = v);
		};

		if (extra)
			tweens[lane] = FlxTween.num(lifts[lane], 0, 0.15, {ease: FlxEase.quadOut, startDelay: 0.05 * (lane - 1), onComplete: function(twn:FlxTween) pullOut()}, function(v:Float) lifts[lane] = v);
		else
			pullOut();
	}

	function playNoteSplashes():Void
	{
		if (!previewOk) return;
		if (Math.abs(slide - NOTE_Y) > 25) return; // solo si las flechas ya estan abajo
		var skin:String = 'noteSplashes';
		if (ClientPrefs.splashSkinName != 'Default' && skinFilesExist('noteSplashesShit', ClientPrefs.splashSkinName))
			skin = 'noteSplashesShit/' + ClientPrefs.splashSkinName;
		splashes.forEach(function(splash:NoteSplash)
		{
			final hue:Float = ClientPrefs.arrowHSV[splash.ID][0] / 360;
			final sat:Float = ClientPrefs.arrowHSV[splash.ID][1] / 100;
			final brt:Float = ClientPrefs.arrowHSV[splash.ID][2] / 100;
			splash.revive();
			splash.setupNoteSplash(notes.members[splash.ID].x, notes.members[splash.ID].y, splash.ID, skin, hue, sat, brt);
		});
	}

	#if !mobile
	function onChangeFPSCounter()
	{
		if(Main.fpsVar != null)
			Main.fpsVar.visible = ClientPrefs.showFPS;
	}
	#end
}
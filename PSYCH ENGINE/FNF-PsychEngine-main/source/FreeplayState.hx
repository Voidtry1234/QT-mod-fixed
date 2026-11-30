package;

#if desktop
import Discord.DiscordClient;
#end
import editors.ChartingState;
import flash.text.TextField;
import flixel.FlxG;
import flixel.FlxSprite;
import flixel.addons.display.FlxGridOverlay;
import flixel.addons.transition.FlxTransitionableState;
import flixel.group.FlxGroup.FlxTypedGroup;
import flixel.math.FlxMath;
import flixel.text.FlxText;
import flixel.util.FlxColor;
import flixel.tweens.FlxTween;
import lime.utils.Assets;
import flixel.system.FlxSound;
import openfl.utils.Assets as OpenFlAssets;
import WeekData;
#if MODS_ALLOWED
import sys.FileSystem;
#end

using StringTools;

class FreeplayState extends MusicBeatState
{
	var songs:Array<SongMetadata> = [];

	var selector:FlxText;
	private static var curSelected:Int = 0;
	var curDifficulty:Int = -1;
	private static var lastDifficultyName:String = '';

	var scoreBG:FlxSprite;
	var scoreText:FlxText;
	var diffText:FlxText;
	var lerpScore:Int = 0;
	var lerpRating:Float = 0;
	var intendedScore:Int = 0;
	var intendedRating:Float = 0;

	private var grpSongs:FlxTypedGroup<Alphabet>;
	private var curPlaying:Bool = false;

	private var iconArray:Array<HealthIcon> = [];

	var bg:FlxSprite;
	var intendedColor:Int;
	var colorTween:FlxTween;

	var lastSongLocation:Int; //Where to loop to when looping up.
	var lastSongColor:Int; //Just set to Cessation's colour. Used for when the background darkens to black as you descend.
	var amountToTakeAway:Int = 0; //How deep you are in the depths.
	//---------- KB SONG MENU (shows up when you pick a song that has KB_AttackFire) ----------
	var kbMenuActive:Bool = false;
	var kbMenuSprites:Array<FlxSprite> = [];
	var kbPageSprites:Array<Array<FlxSprite>> = [[], [], [], []];	//0 = Saws, 1 = Alerts, 2 = Challenges, 3 = Misc
	var kbPage:Int = 0;
	var kbRow:Int = 0;
	var kbPageNames:Array<String> = ['SAWS', 'ALERTS', 'CHALLENGES', 'MISC'];
	var kbPageRows:Array<Array<String>> = [
		['tab', 'hit', 'sawvol', 'play'],
		['tab', 'invisible', 'alertvol', 'overhaul', 'play'],
		['tab', 'alertless', 'invsaws', 'play'],
		['tab', 'disablesaws', 'play']
	];
	var kbLabels:Map<String, FlxText>;
	var kbDescriptions:Map<String, String>;
	var kbChecks:Map<String, FlxSprite>;	//Fill of each checkbox (visible = checked)
	var kbOnOff:Map<String, FlxText>;
	var kbTabs:Array<FlxText> = [];
	var kbTabLine:FlxSprite;
	var kbTabTargetX:Float = 0;
	var kbTabTargetW:Float = 100;
	var kbBar:FlxSprite;			//Highlight of the selected row (slides smoothly)
	var kbBarAccent:FlxSprite;
	var kbBarTargetY:Float = 0;
	var kbPlayButton:FlxSprite;
	var kbDescText:FlxText;
	var kbHitOptions:Array<Int> = [0, 3, 4, 5, 8, 10];
	var kbHitSel:Int = 2;
	var kbSawVol:Int = 100;		//Percentage
	var kbAlertVol:Int = 100;
	var kbInvisible:Bool = false;
	var kbOverhaul:Bool = false;
	var kbInvisibleSaws:Bool = false;
	var kbDisableSaws:Bool = false;
	var kbPrevAlertVol:Int = 100;	//What Alertless restores when you turn it off
	var kbPrevInvisible:Bool = false;
	var kbHitValue:FlxText;
	var kbSawVolValue:FlxText;
	var kbAlertVolValue:FlxText;
	var kbSawVolFill:FlxSprite;
	var kbAlertVolFill:FlxSprite;
	var kbHitImage:FlxSprite;
	var kbHitImageLoaded:Bool = false;
	var kbShakeX:Float = 0;		//Current shake applied to the Saws section
	var kbShakeY:Float = 0;

	var downLoopCounter:Int; //Starts at 0, but each time you loop around, will increment by 1. Once it reaches 10 or above, it will allow you to go into the depths. Resets if you go up even once.

	override function create()
	{
		Paths.clearStoredMemory();
		Paths.clearUnusedMemory();
		
		persistentUpdate = true;
		PlayState.isStoryMode = false;
		WeekData.reloadWeekFiles(false);

		#if desktop
		// Updating Discord Rich Presence
		DiscordClient.changePresence("In the Menus", null);
		#end

		for (i in 0...WeekData.weeksList.length) {
			var leWeek:WeekData = WeekData.weeksLoaded.get(WeekData.weeksList[i]);
			var leSongs:Array<String> = [];
			var leChars:Array<String> = [];
			for (j in 0...leWeek.songs.length)
			{
				leSongs.push(leWeek.songs[j][0]);
				leChars.push(leWeek.songs[j][1]);
			}

			WeekData.setDirectoryFromWeek(leWeek);
			for (song in leWeek.songs)
			{
				var colors:Array<Int> = song[2];
				if(colors == null || colors.length < 3)
				{
					colors = [146, 113, 253];
				}
				addSong(song[0], i, song[1], FlxColor.fromRGB(colors[0], colors[1], colors[2]));
			}
		}
		WeekData.setDirectoryFromWeek();
		//addSong("Interlope", 0, 'invis', FlxColor.fromRGB(0, 0, 0));
		addSong("Carefree", 0, 'qt', FlxColor.fromRGB(249, 64, 148));
		addSong("Careless", 0, 'qt', FlxColor.fromRGB(100, 90, 90));
		addSong("Censory-Overload", 0, 'kb', FlxColor.fromRGB(69, 69, 69));
		//If beaten Story on Hard
		if(Achievements.achievementsMap.exists(Achievements.achievementsStuff[2][2]))
			addSong("Termination", 0, 'kb', FlxColor.fromRGB(255, 26, 26));
		//If beaten Termination or Termination-Classic
		if(Achievements.achievementsMap.exists(Achievements.achievementsStuff[3][2]) || Achievements.achievementsMap.exists(Achievements.achievementsStuff[4][2]))
			addSong("Cessation", 0, 'qtkb', FlxColor.fromRGB(130, 180, 255));

		lastSongLocation = songs.length-1;
		lastSongColor = songs[lastSongLocation].color; //Keep this the same colour as Cessation!
		//If beaten cessation:
		if(Achievements.achievementsMap.exists(Achievements.achievementsStuff[5][2])){
			for (i in 0...20){
				addSong("", 0, 'invis', FlxColor.fromRGB(0, 0, 0));
			}
			addSong("Interlope", 0, 'invis', FlxColor.fromRGB(0, 0, 0));
		}
		

		/*		//KIND OF BROKEN NOW AND ALSO PRETTY USELESS//

		var initSonglist = CoolUtil.coolTextFile(Paths.txt('freeplaySonglist'));
		for (i in 0...initSonglist.length)
		{
			if(initSonglist[i] != null && initSonglist[i].length > 0) {
				var songArray:Array<String> = initSonglist[i].split(":");
				addSong(songArray[0], 0, songArray[1], Std.parseInt(songArray[2]));
			}
		}*/

		bg = new FlxSprite().loadGraphic(Paths.image('menuDesat'));
		bg.antialiasing = ClientPrefs.globalAntialiasing;
		add(bg);
		bg.screenCenter();

		grpSongs = new FlxTypedGroup<Alphabet>();
		add(grpSongs);

		for (i in 0...songs.length)
		{
			var songText:Alphabet = new Alphabet(0, (70 * i) + 30, songs[i].songName, true, false);
			songText.isMenuItem = true;
			songText.targetY = i;
			grpSongs.add(songText);

			Paths.currentModDirectory = songs[i].folder;
			var icon:HealthIcon = new HealthIcon(songs[i].songCharacter);
			icon.sprTracker = songText;

			// using a FlxGroup is too much fuss!
			iconArray.push(icon);
			add(icon);

			// songText.x += 40;
			// DONT PUT X IN THE FIRST PARAMETER OF new ALPHABET() !!
			// songText.screenCenter(X);
		}
		WeekData.setDirectoryFromWeek();

		scoreText = new FlxText(FlxG.width * 0.7, 5, 0, "", 32);
		scoreText.setFormat(Paths.font("vcr.ttf"), 32, FlxColor.WHITE, RIGHT);

		scoreBG = new FlxSprite(scoreText.x - 6, 0).makeGraphic(1, 66, 0xFF000000);
		scoreBG.alpha = 0.6;
		add(scoreBG);

		diffText = new FlxText(scoreText.x, scoreText.y + 36, 0, "", 24);
		diffText.font = scoreText.font;
		add(diffText);

		add(scoreText);

		if(curSelected >= songs.length) curSelected = 0;
		bg.color = songs[curSelected].color;
		intendedColor = bg.color;

		if(lastDifficultyName == '')
		{
			lastDifficultyName = CoolUtil.defaultDifficulty;
		}
		curDifficulty = Math.round(Math.max(0, CoolUtil.defaultDifficulties.indexOf(lastDifficultyName)));
		
		changeSelection();
		changeDiff();

		var swag:Alphabet = new Alphabet(1, 0, "swag");

		// JUST DOIN THIS SHIT FOR TESTING!!!
		/* 
			var md:String = Markdown.markdownToHtml(Assets.getText('CHANGELOG.md'));

			var texFel:TextField = new TextField();
			texFel.width = FlxG.width;
			texFel.height = FlxG.height;
			// texFel.
			texFel.htmlText = md;

			FlxG.stage.addChild(texFel);

			// scoreText.textField.htmlText = md;

			trace(md);
		 */

		var textBG:FlxSprite = new FlxSprite(0, FlxG.height - 26).makeGraphic(FlxG.width, 26, 0xFF000000);
		textBG.alpha = 0.6;
		add(textBG);

		#if PRELOAD_ALL
		var leText:String = "Press SPACE to listen to the Song / Press CTRL to open the Gameplay Changers Menu / Press RESET to Reset your Score and Accuracy.";
		var size:Int = 16;
		#else
		var leText:String = "Press CTRL to open the Gameplay Changers Menu / Press RESET to Reset your Score and Accuracy.";
		var size:Int = 18;
		#end
		var text:FlxText = new FlxText(textBG.x, textBG.y + 4, FlxG.width, leText, size);
		text.setFormat(Paths.font("vcr.ttf"), size, FlxColor.WHITE, RIGHT);
		text.scrollFactor.set();
		add(text);
		super.create();
	}

	override function closeSubState() {
		changeSelection(0, false);
		persistentUpdate = true;
		super.closeSubState();
	}

	public function addSong(songName:String, weekNum:Int, songCharacter:String, color:Int)
	{
		songs.push(new SongMetadata(songName, weekNum, songCharacter, color));
	}

	/*public function addWeek(songs:Array<String>, weekNum:Int, weekColor:Int, ?songCharacters:Array<String>)
	{
		if (songCharacters == null)
			songCharacters = ['bf'];

		var num:Int = 0;
		for (song in songs)
		{
			addSong(song, weekNum, songCharacters[num]);
			this.songs[this.songs.length-1].color = weekColor;

			if (songCharacters.length != 1)
				num++;
		}
	}*/

	var instPlaying:Int = -1;
	private static var vocals:FlxSound = null;
	var holdTime:Float = 0;
	override function update(elapsed:Float)
	{
		//While the KB menu is open, only the menu is controlled
		if(kbMenuActive)
		{
			updateKBMenu(elapsed);
			super.update(elapsed);
			return;
		}

		if (FlxG.sound.music.volume < 0.7 && songs[curSelected].songName != "" && songs[curSelected].songName != "Interlope")
		{
			FlxG.sound.music.volume += 0.5 * FlxG.elapsed;
		}

		lerpScore = Math.floor(FlxMath.lerp(lerpScore, intendedScore, CoolUtil.boundTo(elapsed * 24, 0, 1)));
		lerpRating = FlxMath.lerp(lerpRating, intendedRating, CoolUtil.boundTo(elapsed * 12, 0, 1));

		if (Math.abs(lerpScore - intendedScore) <= 10)
			lerpScore = intendedScore;
		if (Math.abs(lerpRating - intendedRating) <= 0.01)
			lerpRating = intendedRating;

		var ratingSplit:Array<String> = Std.string(Highscore.floorDecimal(lerpRating * 100, 2)).split('.');
		if(ratingSplit.length < 2) { //No decimals, add an empty space
			ratingSplit.push('');
		}
		
		while(ratingSplit[1].length < 2) { //Less than 2 decimals in it, add decimals then
			ratingSplit[1] += '0';
		}

		scoreText.text = 'PERSONAL BEST: ' + lerpScore + ' (' + ratingSplit.join('.') + '%)';
		positionHighscore();

		var upP = controls.UI_UP_P;
		var downP = controls.UI_DOWN_P;
		var accepted = controls.ACCEPT;
		var space = FlxG.keys.justPressed.SPACE;
		var ctrl = FlxG.keys.justPressed.CONTROL;

		var shiftMult:Int = 1;
		//if(FlxG.keys.pressed.SHIFT) shiftMult = 3; //No shift multiplier because there isn't that many songs + paranoid about it breaking interlope secret pacing

		if(songs.length > 1)
		{
			if (upP)
			{
				changeSelection(-shiftMult);
				holdTime = 0;
			}
			if (downP)
			{
				changeSelection(shiftMult);
				holdTime = 0;
			}

			if(controls.UI_DOWN || controls.UI_UP)
			{
				var checkLastHold:Int = Math.floor((holdTime - 0.5) * 10);
				holdTime += elapsed;
				var checkNewHold:Int = Math.floor((holdTime - 0.5) * 10);

				if(holdTime > 0.5 && checkNewHold - checkLastHold > 0)
				{
					changeSelection((checkNewHold - checkLastHold) * (controls.UI_UP ? -shiftMult : shiftMult));
					//Makes sure the difficulty text is updated when holding down.
					//Forces Termination to start on 'Very-Hard'
					if(songs[curSelected].songName.toLowerCase()=="termination") {
						changeDiff(0, true);
					}else if(songs[curSelected].songName==""){
						//v2.2 update: Scrolling isn't forcefully stopped now when scrolling down if you've already beaten Interlope to make accessing it easier.
						if(!Achievements.achievementsMap.exists(Achievements.achievementsStuff[10][2]))
							holdTime = 0; //Forces scrolling to stop on secret shit.
						changeDiff();
					}
					else{
						changeDiff();
					}
				}
			}
		}

		if (controls.UI_LEFT_P)
			changeDiff(-1);
		else if (controls.UI_RIGHT_P)
			changeDiff(1);
		else if (upP || downP){ 
			//Forces Termination to start on 'Very-Hard'
			if(songs[curSelected].songName.toLowerCase()=="termination") {
				changeDiff(0, true);
			}
			else{
				changeDiff();
			}
		}

		if (controls.BACK)
		{
			persistentUpdate = false;
			if(colorTween != null) {
				colorTween.cancel();
			}
			FlxG.sound.play(Paths.sound('cancelMenu'));
			MusicBeatState.switchState(new MainMenuState());
		}

		if(ctrl)
		{
			persistentUpdate = false;
			openSubState(new GameplayChangersSubstate());
		}
		else if(space && songs[curSelected].songName != ""  && songs[curSelected].songName != "Interlope")
		{
			if(instPlaying != curSelected)
			{
				#if PRELOAD_ALL
				destroyFreeplayVocals();
				FlxG.sound.music.volume = 0;
				Paths.currentModDirectory = songs[curSelected].folder;
				var poop:String = Highscore.formatSong(songs[curSelected].songName.toLowerCase(), curDifficulty);
				PlayState.SONG = Song.loadFromJson(poop, songs[curSelected].songName.toLowerCase());
				if (PlayState.SONG.needsVoices){
					if(ClientPrefs.qtOldVocals){
						vocals = new FlxSound().loadEmbedded(Paths.voicesCLASSIC(PlayState.SONG.song));
					}else{
						vocals = new FlxSound().loadEmbedded(Paths.voices(PlayState.SONG.song));
					}
				}
				else
					vocals = new FlxSound();

				PlayState.THISISFUCKINGDISGUSTINGPLEASESAVEME=false; //Forces playstate to not have this to true so it stops CoolUtil from breaking difficulty selection (or something). IDFK IT JUST WORKS SHUT UP I DON'T WANT FUCKING TO TALK ABOUT THIS VARIABLE

				FlxG.sound.list.add(vocals);
				FlxG.sound.playMusic(Paths.inst(PlayState.SONG.song), 0.7);
				vocals.play();
				vocals.persist = true;
				vocals.looped = true;
				vocals.volume = 0.7;
				instPlaying = curSelected;
				#end
			}
		}

		else if (accepted && songs[curSelected].songName != "")
		{
			var goToChart:Bool = FlxG.keys.pressed.SHIFT;
			var songLowercase:String = Paths.formatToSongPath(songs[curSelected].songName);
			var poop:String = Highscore.formatSong(songLowercase, curDifficulty);
			/*#if MODS_ALLOWED
			if(!sys.FileSystem.exists(Paths.modsJson(songLowercase + '/' + poop)) && !sys.FileSystem.exists(Paths.json(songLowercase + '/' + poop))) {
			#else
			if(!OpenFlAssets.exists(Paths.json(songLowercase + '/' + poop))) {
			#end
				poop = songLowercase;
				curDifficulty = 1;
				trace('Couldnt find file');
			}*/
			trace(poop);

			PlayState.SONG = Song.loadFromJson(poop, songLowercase);
			PlayState.isStoryMode = false;
			PlayState.storyDifficulty = curDifficulty;

			//If the song has KB_AttackFire, the KB menu shows up first
			if(!goToChart && kbSongMenuEnabled() && songHasSaws(songLowercase))
				openKBMenu();
			else
				startSelectedSong(goToChart);
		}
		else if(controls.RESET)
		{
			openSubState(new ResetScoreSubState(songs[curSelected].songName, curDifficulty, songs[curSelected].songCharacter));
			FlxG.sound.play(Paths.sound('scrollMenu'));
		}
		super.update(elapsed);
	}

	function startSelectedSong(goToChart:Bool)
	{
		persistentUpdate = false;
		trace('CURRENT WEEK: ' + WeekData.getWeekFileName());
		if(colorTween != null) {
			colorTween.cancel();
		}

		if (goToChart){
			LoadingState.loadAndSwitchState(new ChartingState());
		}else{
			LoadingState.loadAndSwitchState(new PlayState());
		}

		FlxG.sound.music.volume = 0;
		destroyFreeplayVocals();
	}

	//Checks if the chart (or its events.json) has KB_AttackFire / KB_AttackFireDOUBLE
	function songHasSaws(songLowercase:String):Bool
	{
		try {
			var eventLists:Array<Array<Dynamic>> = [];
			if(PlayState.SONG != null && PlayState.SONG.events != null)
				eventLists.push(PlayState.SONG.events);

			var file:String = Paths.json(songLowercase + '/events');
			#if MODS_ALLOWED
			if (FileSystem.exists(Paths.modsJson(songLowercase + '/events')) || FileSystem.exists(file)) {
			#else
			if (OpenFlAssets.exists(file)) {
			#end
				var eventsSong = Song.loadFromJson('events', songLowercase);
				if(eventsSong != null && eventsSong.events != null) eventLists.push(eventsSong.events);
			}

			for (list in eventLists)
			{
				for (event in list)
				{
					if(event == null) continue;
					var subEvents:Array<Dynamic> = event[1];
					if(subEvents == null) continue;
					for (sub in subEvents)
					{
						if(sub == null) continue;
						var name:String = sub[0];
						if(name == 'KB_AttackFire' || name == 'KB_AttackFireDOUBLE') return true;
					}
				}
			}
		} catch(e:Dynamic) {
			trace('Error checking saw events: ' + e);
		}
		return false;
	}

	//---------- KB SONG MENU ----------
	//Option in Settings > Gameplay (ClientPrefs.kbSongMenu). If it doesn't exist in ClientPrefs, the menu stays enabled.
	function kbSongMenuEnabled():Bool
	{
		var value:Dynamic = Reflect.getProperty(ClientPrefs, 'kbSongMenu');
		return value != false;
	}

	//page: 0..3 = only on that section, -1 = always visible
	function kbAddToPage(spr:FlxSprite, page:Int):Void
	{
		kbMenuSprites.push(spr);
		if(page >= 0) kbPageSprites[page].push(spr);
	}

	function kbText(x:Float, y:Float, text:String, size:Int, page:Int, fieldWidth:Float = 0):FlxText
	{
		var txt:FlxText = new FlxText(x, y, fieldWidth, text, size);
		txt.setFormat(Paths.font("vcr.ttf"), size, FlxColor.WHITE, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		txt.borderSize = 2;
		kbAddToPage(txt, page);
		return txt;
	}

	function kbBox(x:Float, y:Float, w:Int, h:Int, boxColor:FlxColor, page:Int):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite(x, y).makeGraphic(w, h, boxColor, true);
		kbAddToPage(spr, page);
		return spr;
	}

	//Checkbox: returns the fill (visible = checked)
	function kbCheckbox(x:Float, y:Float, page:Int):FlxSprite
	{
		kbBox(x, y, 40, 40, 0xFFE8E8F0, page);
		kbBox(x + 3, y + 3, 34, 34, 0xFF0D0D16, page);
		return kbBox(x + 9, y + 9, 22, 22, 0xFFB44DFF, page);
	}

	//Volume bar: returns the fill (scaled from 0 to 1)
	function kbVolumeBar(x:Float, y:Float, page:Int):FlxSprite
	{
		kbBox(x, y, 244, 22, 0xFFE8E8F0, page);
		kbBox(x + 2, y + 2, 240, 18, 0xFF22222E, page);
		var fill:FlxSprite = kbBox(x + 2, y + 2, 240, 18, 0xFFB44DFF, page);
		fill.origin.set(0, 0);
		return fill;
	}

	//Y of a row inside its section (tab and play have fixed spots)
	function kbRowYFor(page:Int, rowId:String):Float
	{
		if(rowId == 'tab') return 156;
		if(rowId == 'play') return 540;
		return 232 + (kbPageRows[page].indexOf(rowId) - 1) * 70;
	}

	function kbAddCheckRow(id:String, label:String, page:Int):Void
	{
		var y:Float = kbRowYFor(page, id);
		kbLabels.set(id, kbText(200, y, label, 32, page));
		kbChecks.set(id, kbCheckbox(560, y - 4, page));
		kbOnOff.set(id, kbText(620, y + 2, "OFF", 28, page));
	}

	function kbAlertlessOn():Bool
	{
		return kbAlertVol == 0 && kbInvisible;
	}

	function kbCheckValue(id:String):Bool
	{
		switch(id)
		{
			case 'invisible': return kbInvisible;
			case 'overhaul': return kbOverhaul;
			case 'alertless': return kbAlertlessOn();
			case 'invsaws': return kbInvisibleSaws;
			case 'disablesaws': return kbDisableSaws;
		}
		return false;
	}

	//Alertless sets the real alert options (volume 0 + invisible) and restores what you had when turned off
	function kbToggleCheck(id:String):Void
	{
		switch(id)
		{
			case 'invisible':
				kbInvisible = !kbInvisible;
			case 'overhaul':
				kbOverhaul = !kbOverhaul;
			case 'invsaws':
				kbInvisibleSaws = !kbInvisibleSaws;
			case 'disablesaws':
				kbDisableSaws = !kbDisableSaws;
			case 'alertless':
				if(kbAlertlessOn())
				{
					kbAlertVol = kbPrevAlertVol;
					kbInvisible = kbPrevInvisible;
				}
				else
				{
					kbPrevAlertVol = kbAlertVol;
					kbPrevInvisible = kbInvisible;
					kbAlertVol = 0;
					kbInvisible = true;
				}
		}
	}

	function kbUpP():Bool return FlxG.keys.justPressed.UP || FlxG.keys.justPressed.W;
	function kbDownP():Bool return FlxG.keys.justPressed.DOWN || FlxG.keys.justPressed.S;
	function kbLeftP():Bool return FlxG.keys.justPressed.LEFT || FlxG.keys.justPressed.A;
	function kbRightP():Bool return FlxG.keys.justPressed.RIGHT || FlxG.keys.justPressed.D;

	function openKBMenu():Void
	{
		kbMenuActive = true;
		kbPage = 0;
		kbRow = 1;
		kbShakeX = 0;
		kbShakeY = 0;
		kbMenuSprites = [];
		kbPageSprites = [[], [], [], []];
		kbTabs = [];
		kbLabels = new Map<String, FlxText>();
		kbChecks = new Map<String, FlxSprite>();
		kbOnOff = new Map<String, FlxText>();

		kbDescriptions = new Map<String, String>();
		kbDescriptions.set('tab', "Switch section with A / D or LEFT / RIGHT (or Q / E from anywhere).");
		kbDescriptions.set('hit', "How many saw hits you can take. At 0, a single hit kills you.");
		kbDescriptions.set('sawvol', "Volume of the saw attack sound.");
		kbDescriptions.set('invisible', "Hides the alert sprite. The sound is kept.");
		kbDescriptions.set('alertvol', "Volume of the alert sounds.");
		kbDescriptions.set('overhaul', "Removes the red alert vignette that shows up with every alert.");
		kbDescriptions.set('alertless', "No alerts: sets Alert Volume to 0 and hides the alerts. Turn it off to get your old values back.");
		kbDescriptions.set('invsaws', "Hides the saw sprite. The saw still hits you, so listen and time your dodge!");
		kbDescriptions.set('disablesaws', "Removes the saws completely: no sprite, no sound and no damage. Alerts still play.");
		kbDescriptions.set('play', "Start the song with these options.");

		PlayState.loadKBSettings();
		kbHitSel = kbHitOptions.indexOf(PlayState.sawMaxHits);
		if(kbHitSel < 0) kbHitSel = 2;
		kbSawVol = Math.round(PlayState.sawVolume * 100);
		kbAlertVol = Math.round(PlayState.alertVolume * 100);
		kbInvisible = PlayState.invisibleAlerts;
		kbOverhaul = PlayState.alertOverhaul;
		kbInvisibleSaws = PlayState.invisibleSaws;
		kbDisableSaws = PlayState.disableSaws;
		kbPrevAlertVol = (kbAlertVol > 0) ? kbAlertVol : 100;
		kbPrevInvisible = false;

		//Semi-transparent black dim over the freeplay screen + a dark glass panel
		var kbDim:FlxSprite = kbBox(0, 0, FlxG.width, FlxG.height, 0xFF000000, -1);
		kbDim.alpha = 0;
		FlxTween.tween(kbDim, {alpha: 0.72}, 0.2);

		var panelFrame:FlxSprite = kbBox(137, 57, 1006, 606, 0xFFB44DFF, -1);
		panelFrame.alpha = 0;
		FlxTween.tween(panelFrame, {alpha: 0.5}, 0.2);
		var panel:FlxSprite = kbBox(140, 60, 1000, 600, 0xFF07070D, -1);
		panel.alpha = 0;
		FlxTween.tween(panel, {alpha: 0.88}, 0.2);

		//Header
		var header:FlxText = kbText(190, 78, "SONG OPTIONS", 16, -1);
		header.alpha = 0.5;
		kbText(190, 98, songs[curSelected].songName.toUpperCase(), 34, -1);

		//Tabs (SAWS / ALERTS / CHALLENGES / MISC)
		var tabX:Float = 190;
		for (i in 0...kbPageNames.length)
		{
			var tab:FlxText = kbText(tabX, kbRowYFor(0, 'tab'), kbPageNames[i], 30, -1);
			kbTabs.push(tab);
			tabX += tab.width + 44;
		}
		kbTabLine = kbBox(190, 156 + 38, 100, 4, 0xFFB44DFF, -1);
		kbTabLine.origin.set(0, 0);
		var separator:FlxSprite = kbBox(190, 202, 900, 2, 0xFFFFFFFF, -1);
		separator.alpha = 0.15;

		//Selected row highlight (slides to the chosen row)
		kbBar = kbBox(170, 222, 720, 56, 0xFFB44DFF, -1);
		kbBar.alpha = 0.2;
		kbBarAccent = kbBox(170, 222, 5, 56, 0xFFB44DFF, -1);

		//---- SAWS ----
		kbHitImage = new FlxSprite();
		kbHitImage.antialiasing = ClientPrefs.globalAntialiasing;
		kbAddToPage(kbHitImage, 0);

		kbLabels.set('hit', kbText(200, kbRowYFor(0, 'hit'), "Hit Limit", 32, 0));
		kbHitValue = kbText(560, kbRowYFor(0, 'hit'), "", 32, 0);
		kbLabels.set('sawvol', kbText(200, kbRowYFor(0, 'sawvol'), "Volume", 32, 0));
		kbSawVolFill = kbVolumeBar(560, kbRowYFor(0, 'sawvol') + 4, 0);
		kbSawVolValue = kbText(820, kbRowYFor(0, 'sawvol'), "", 32, 0);

		//---- ALERTS ----
		kbAddCheckRow('invisible', "Invisible Alerts", 1);
		kbLabels.set('alertvol', kbText(200, kbRowYFor(1, 'alertvol'), "Alert Volume", 32, 1));
		kbAlertVolFill = kbVolumeBar(560, kbRowYFor(1, 'alertvol') + 4, 1);
		kbAlertVolValue = kbText(820, kbRowYFor(1, 'alertvol'), "", 32, 1);
		kbAddCheckRow('overhaul', "Alert OverHaul", 1);

		//---- CHALLENGES ----
		kbAddCheckRow('alertless', "Alertless", 2);
		kbAddCheckRow('invsaws', "Invisible Saws", 2);

		//---- MISC ----
		kbAddCheckRow('disablesaws', "Disable Saws", 3);

		//Description of the selected option
		var descLine:FlxSprite = kbBox(190, 478, 900, 2, 0xFFFFFFFF, -1);
		descLine.alpha = 0.15;
		kbDescText = kbText(190, 490, "", 20, -1, 900);
		kbDescText.alpha = 0.85;

		//PLAY button
		kbPlayButton = kbBox(190, 540, 260, 48, 0xFFB44DFF, -1);
		var playTxt:FlxText = new FlxText(190, 546, 260, "PLAY", 32);
		playTxt.setFormat(Paths.font("vcr.ttf"), 32, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		playTxt.borderSize = 2;
		kbAddToPage(playTxt, -1);
		kbLabels.set('play', playTxt);

		var hint:FlxText = kbText(190, 616, "W/S: Move    A/D: Change    Q/E: Section    ENTER: Select / Play    ESC: Back", 16, -1);
		hint.alpha = 0.5;

		for (spr in kbMenuSprites)
		{
			spr.scrollFactor.set();
			add(spr);
		}
		updateKBHitImage();
		updateKBMenuVisuals();

		//Start the highlight and tab line right where they belong (no slide-in)
		kbBar.y = kbBarTargetY;
		kbBarAccent.y = kbBarTargetY;
		kbTabLine.x = kbTabTargetX;
		kbTabLine.scale.x = kbTabTargetW / 100;
	}

	function closeKBMenu():Void
	{
		kbMenuActive = false;
		for (spr in kbMenuSprites)
		{
			spr.visible = false;
			remove(spr, true);
		}
		kbMenuSprites = [];
		kbPageSprites = [[], [], [], []];
	}

	function updateKBHitImage():Void
	{
		var v:Int = kbHitOptions[kbHitSel];
		var imgName:String = 'death';
		if(v >= 8) imgName = 'easy';
		else if(v >= 3) imgName = 'normal';

		kbHitImageLoaded = false;
		var graphic = Paths.image(imgName);
		if(graphic == null) return;

		kbHitImage.loadGraphic(graphic);
		kbHitImage.setGraphicSize(0, 230);
		kbHitImage.updateHitbox();
		if(kbHitImage.width > 230)
		{
			kbHitImage.setGraphicSize(230);
			kbHitImage.updateHitbox();
		}
		kbHitImage.x = 1015 - (kbHitImage.width / 2) + kbShakeX;
		kbHitImage.y = 215 + kbShakeY;
		kbHitImageLoaded = true;
	}

	function updateKBMenuVisuals():Void
	{
		var rowId:String = kbPageRows[kbPage][kbRow];

		//Tabs: the active one in full color, the rest dimmed. The line slides under the active one
		for (i in 0...kbTabs.length)
		{
			kbTabs[i].alpha = (i == kbPage) ? 1 : 0.4;
			kbTabs[i].color = (i == kbPage && rowId == 'tab') ? 0xFFE3BFFF : FlxColor.WHITE;
		}
		kbTabTargetX = kbTabs[kbPage].x;
		kbTabTargetW = kbTabs[kbPage].width;
		kbTabLine.alpha = (rowId == 'tab') ? 1 : 0.6;

		//Show only the current section
		for (p in 0...kbPageSprites.length)
			for (spr in kbPageSprites[p])
				spr.visible = (p == kbPage);

		var hits:Int = kbHitOptions[kbHitSel];
		kbHitValue.text = "<  " + hits + "  >";
		kbHitValue.color = (hits == 0) ? FlxColor.RED : FlxColor.WHITE;\t//0 hits = red number
		kbSawVolValue.text = kbSawVol + "%";
		kbAlertVolValue.text = kbAlertVol + "%";
		kbSawVolFill.scale.x = kbSawVol / 100;
		kbAlertVolFill.scale.x = kbAlertVol / 100;
		kbHitImage.visible = (kbPage == 0 && kbHitImageLoaded);

		for (id in kbChecks.keys())
		{
			var on:Bool = kbCheckValue(id);
			var pageOfRow:Bool = (kbPageRows[kbPage].indexOf(id) >= 0);
			kbChecks.get(id).visible = (pageOfRow && on);
			kbOnOff.get(id).text = on ? "ON" : "OFF";
			kbOnOff.get(id).color = on ? 0xFF7DFF8A : 0xFF8A8A99;
		}

		for (key in kbLabels.keys())
			kbLabels.get(key).alpha = (key == rowId) ? 1 : 0.6;

		//Row highlight: only on option rows (tab and play have their own look)
		var isOptionRow:Bool = (rowId != 'tab' && rowId != 'play');
		kbBar.visible = isOptionRow;
		kbBarAccent.visible = isOptionRow;
		if(isOptionRow) kbBarTargetY = kbRowYFor(kbPage, rowId) - 10;
		kbPlayButton.alpha = (rowId == 'play') ? 1 : 0.35;

		kbDescText.text = kbDescriptions.get(rowId);
	}

	//Shake of the whole Saws section when Hit Limit = 0
	function updateKBShake():Void
	{
		var newX:Float = 0;
		var newY:Float = 0;
		if(kbPage == 0 && kbHitOptions[kbHitSel] == 0)
		{
			newX = FlxG.random.float(-4, 4);
			newY = FlxG.random.float(-3, 3);
		}
		for (spr in kbPageSprites[0])
		{
			spr.x += newX - kbShakeX;
			spr.y += newY - kbShakeY;
		}
		kbShakeX = newX;
		kbShakeY = newY;
	}

	function updateKBMenu(elapsed:Float):Void
	{
		var rows:Array<String> = kbPageRows[kbPage];
		var changed:Bool = false;

		//W/S or UP/DOWN: move between rows
		if(kbUpP() || kbDownP())
		{
			kbRow += kbUpP() ? -1 : 1;
			if(kbRow < 0) kbRow = rows.length - 1;
			if(kbRow >= rows.length) kbRow = 0;
			changed = true;
		}
		//Q / E: switch section from anywhere
		else if(FlxG.keys.justPressed.Q || FlxG.keys.justPressed.E)
		{
			var tabDir:Int = FlxG.keys.justPressed.Q ? -1 : 1;
			kbPage = (kbPage + tabDir + kbPageNames.length) % kbPageNames.length;
			kbRow = Std.int(Math.min(kbRow, kbPageRows[kbPage].length - 1));
			changed = true;
		}
		//A/D or LEFT/RIGHT: change the value of the selected row
		else if(kbLeftP() || kbRightP())
		{
			var dir:Int = kbLeftP() ? -1 : 1;
			switch(rows[kbRow])
			{
				case 'tab':
					kbPage = (kbPage + dir + kbPageNames.length) % kbPageNames.length;
					kbRow = 0;
					changed = true;
				case 'hit':
					kbHitSel += dir;
					if(kbHitSel < 0) kbHitSel = kbHitOptions.length - 1;
					if(kbHitSel >= kbHitOptions.length) kbHitSel = 0;
					updateKBHitImage();
					changed = true;
				case 'sawvol':
					kbSawVol = Std.int(Math.max(0, Math.min(100, kbSawVol + dir * 5)));
					changed = true;
				case 'alertvol':
					kbAlertVol = Std.int(Math.max(0, Math.min(100, kbAlertVol + dir * 5)));
					changed = true;
				case 'invisible' | 'overhaul' | 'alertless' | 'invsaws' | 'disablesaws':
					kbToggleCheck(rows[kbRow]);
					changed = true;
			}
		}

		if(controls.BACK)
		{
			FlxG.sound.play(Paths.sound('cancelMenu'), 0.4);
			closeKBMenu();
			return;
		}
		else if(controls.ACCEPT)
		{
			switch(rows[kbRow])
			{
				case 'invisible' | 'overhaul' | 'alertless' | 'invsaws' | 'disablesaws':
					kbToggleCheck(rows[kbRow]);
					changed = true;
				default:
					PlayState.sawMaxHits = kbHitOptions[kbHitSel];
					PlayState.sawVolume = kbSawVol / 100;
					PlayState.alertVolume = kbAlertVol / 100;
					PlayState.invisibleAlerts = kbInvisible;
					PlayState.alertOverhaul = kbOverhaul;
					PlayState.invisibleSaws = kbInvisibleSaws;
					PlayState.disableSaws = kbDisableSaws;
					PlayState.saveKBSettings();
					FlxG.sound.play(Paths.sound('confirmMenu'), 0.7);
					closeKBMenu();
					startSelectedSong(false);
					return;
			}
		}

		if(changed)
		{
			FlxG.sound.play(Paths.sound('scrollMenu'), 0.4);
			updateKBMenuVisuals();
		}

		//Smooth slide of the row highlight and the tab line
		var lerpT:Float = CoolUtil.boundTo(elapsed * 18, 0, 1);
		kbBar.y = FlxMath.lerp(kbBar.y, kbBarTargetY, lerpT);
		kbBarAccent.y = kbBar.y;
		kbTabLine.x = FlxMath.lerp(kbTabLine.x, kbTabTargetX, lerpT);
		kbTabLine.scale.x = FlxMath.lerp(kbTabLine.scale.x, kbTabTargetW / 100, lerpT);

		updateKBShake();
	}
	//---------- END OF KB SONG MENU ----------

	public static function destroyFreeplayVocals() {
		if(vocals != null) {
			vocals.stop();
			vocals.destroy();
		}
		vocals = null;
	}

	function changeDiff(change:Int = 0, ?jank:Bool=false)
	{
		if(jank)
			curDifficulty=1;
		else
			curDifficulty += change;

		if(songs[curSelected].songName.toLowerCase()=="termination"){
			//Termination only has 'normal' and 'hard'. hard is used for termination classic
			if (curDifficulty < 1)
				curDifficulty = 2;
			if (curDifficulty > 2)
				curDifficulty = 1;
		}else if(songs[curSelected].songName.toLowerCase()=="cessation" || songs[curSelected].songName.toLowerCase()=="interlope"){
			curDifficulty = 1; //Cessation only has normal difficulty!
		}else{
			if (curDifficulty < 0)
				curDifficulty = CoolUtil.difficulties.length-1;
			if (curDifficulty >= CoolUtil.difficulties.length)
				curDifficulty = 0;
		}

		lastDifficultyName = CoolUtil.difficulties[curDifficulty];

		#if !switch
		intendedScore = Highscore.getScore(songs[curSelected].songName, curDifficulty);
		intendedRating = Highscore.getRating(songs[curSelected].songName, curDifficulty);
		#end

		PlayState.storyDifficulty = curDifficulty;
		if(songs[curSelected].songName.toLowerCase()=="termination"){
			if(curDifficulty==2)
				diffText.text = '< Classic >';
			else
				diffText.text = '< Very Hard >';
		}else if(songs[curSelected].songName.toLowerCase()=="cessation"){
			diffText.text = '< Future >';
		}else if(songs[curSelected].songName==""){
			diffText.text = '';
		}else if(songs[curSelected].songName=="Interlope"){
			diffText.text = '< ??? >';
		}else{
			diffText.text = '< ' + CoolUtil.difficultyString() + ' >';
		}
		
		positionHighscore();
	}

	function changeSelection(change:Int = 0, playSound:Bool = true)
	{
		if(playSound) FlxG.sound.play(Paths.sound('scrollMenu'), 0.4);

		curSelected += change;

		if (curSelected < 0){
			downLoopCounter = 0; //Resets if you loop upwards instead.
			curSelected = lastSongLocation;
			amountToTakeAway = 0;
		}

		//v2.2 update, It's now much quicker to access Interlope if you've already beaten it (if beaten, targetCount is 5, otherwise it'll be 9.).
		var targetCount:Int = Achievements.achievementsMap.exists(Achievements.achievementsStuff[10][2]) ? 5 : 9;
		if(downLoopCounter >= targetCount){
			if (curSelected >= songs.length){
				downLoopCounter=11; //Won't go any higher to avoid some overflow bullshit if somebody tried hard enough.
				curSelected = 0;
				amountToTakeAway = 0;
			}
		}else{
			if (curSelected > lastSongLocation){
				if(Achievements.achievementsMap.exists(Achievements.achievementsStuff[5][2])) //Only adds to the downLoopCounter if you've beaten Cessation
					downLoopCounter++; //Add 1 to the downLoopCounter. 
				curSelected = 0;
				amountToTakeAway = 0;
			}
		}

		if(songs[curSelected].songName=="" || songs[curSelected].songName=="Interlope"){
			if(change>0)
				amountToTakeAway++;
			if(change<0)
				amountToTakeAway--;
		}else{
			amountToTakeAway=0;
		}
			
		//decreasing volume when going down down down
		if(songs[curSelected].songName==""){
			FlxG.sound.music.volume = 0.7 - amountToTakeAway*0.05;
			if(vocals != null) {
				vocals.volume = 0.7 - amountToTakeAway*0.05;
			}
		}else if(songs[curSelected].songName=="Interlope"){
			FlxG.sound.music.volume = 0;
			if(vocals != null) {
				vocals.volume = 0;
			}
		}

		if(songs[curSelected].songName!=""){
			var newColor:Int = songs[curSelected].color;
			if(newColor != intendedColor) {
				if(colorTween != null) {
					colorTween.cancel();
				}
				intendedColor = newColor;
				colorTween = FlxTween.color(bg, 1, bg.color, intendedColor, {
					onComplete: function(twn:FlxTween) {
						colorTween = null;
					}
				});
			}
		}else{
			//darken BG
			colorTween = FlxTween.color(bg, 0.5, bg.color, FlxColor.subtract(lastSongColor, FlxColor.fromRGB(amountToTakeAway*17,amountToTakeAway*17,amountToTakeAway*17,0)), {
				onComplete: function(twn:FlxTween) {
					colorTween = null;
				}
			});
		}

		trace("Shit to take away, ",amountToTakeAway);

		// selector.y = (70 * curSelected) + 30;

		#if !switch
		intendedScore = Highscore.getScore(songs[curSelected].songName, curDifficulty);
		intendedRating = Highscore.getRating(songs[curSelected].songName, curDifficulty);
		#end

		var bullShit:Int = 0;

		for (i in 0...iconArray.length)
		{
			iconArray[i].alpha = 0.6;
		}

		iconArray[curSelected].alpha = 1;

		for (item in grpSongs.members)
		{
			item.targetY = bullShit - curSelected;
			bullShit++;

			item.alpha = 0.6;
			// item.setGraphicSize(Std.int(item.width * 0.8));

			if (item.targetY == 0)
			{
				item.alpha = 1;
				// item.setGraphicSize(Std.int(item.width));
			}
		}
		
		Paths.currentModDirectory = songs[curSelected].folder;
		PlayState.storyWeek = songs[curSelected].week;

		CoolUtil.difficulties = CoolUtil.defaultDifficulties.copy();
		var diffStr:String = WeekData.getCurrentWeek().difficulties;
		if(diffStr != null) diffStr = diffStr.trim(); //Fuck you HTML5

		if(diffStr != null && diffStr.length > 0)
		{
			var diffs:Array<String> = diffStr.split(',');
			var i:Int = diffs.length - 1;
			while (i > 0)
			{
				if(diffs[i] != null)
				{
					diffs[i] = diffs[i].trim();
					if(diffs[i].length < 1) diffs.remove(diffs[i]);
				}
				--i;
			}

			if(diffs.length > 0 && diffs[0].length > 0)
			{
				CoolUtil.difficulties = diffs;
			}
		}
		
		curDifficulty = Math.round(Math.max(0, CoolUtil.defaultDifficulties.indexOf(CoolUtil.defaultDifficulty)));
		var newPos:Int = CoolUtil.difficulties.indexOf(lastDifficultyName);
		//trace('Pos of ' + lastDifficultyName + ' is ' + newPos);
		if(newPos > -1)
		{
			curDifficulty = newPos;
		}
	}

	private function positionHighscore() {
		scoreText.x = FlxG.width - scoreText.width - 6;

		scoreBG.scale.x = FlxG.width - scoreText.x + 6;
		scoreBG.x = FlxG.width - (scoreBG.scale.x / 2);
		diffText.x = Std.int(scoreBG.x + (scoreBG.width / 2));
		diffText.x -= diffText.width / 2;
	}
}

class SongMetadata
{
	public var songName:String = "";
	public var week:Int = 0;
	public var songCharacter:String = "";
	public var color:Int = -7179779;
	public var folder:String = "";

	public function new(song:String, week:Int, songCharacter:String, color:Int)
	{
		this.songName = song;
		this.week = week;
		this.songCharacter = songCharacter;
		this.color = color;
		this.folder = Paths.currentModDirectory;
		if(this.folder == null) this.folder = '';
	}
}
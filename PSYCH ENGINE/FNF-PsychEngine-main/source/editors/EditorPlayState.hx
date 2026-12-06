package editors;

import Section.SwagSection;
import Song.SwagSong;
import flixel.group.FlxGroup.FlxTypedGroup;
import flixel.addons.transition.FlxTransitionableState;
import flixel.util.FlxColor;
import flixel.FlxSprite;
import flixel.FlxG;
import flixel.text.FlxText;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;
import flixel.math.FlxMath;
import flixel.math.FlxPoint;
import flixel.math.FlxRect;
import flixel.system.FlxSound;
import flixel.util.FlxSort;
import flixel.util.FlxTimer;
import flixel.input.keyboard.FlxKey;
import openfl.events.KeyboardEvent;
import FunkinLua;

using StringTools;

class EditorPlayState extends MusicBeatState
{
	// Yes, this is mostly a copy of PlayState, it's kinda dumb to make a direct copy of it but... ehhh
	private var strumLine:FlxSprite;
	private var comboGroup:FlxTypedGroup<FlxSprite>;
	public var strumLineNotes:FlxTypedGroup<StrumNote>;
	public var opponentStrums:FlxTypedGroup<StrumNote>;
	public var playerStrums:FlxTypedGroup<StrumNote>;
	public var grpNoteSplashes:FlxTypedGroup<NoteSplash>;

	public var notes:FlxTypedGroup<Note>;
	public var unspawnNotes:Array<Note> = [];

	var generatedMusic:Bool = false;
	var vocals:FlxSound;

	var startOffset:Float = 0;
	var startPos:Float = 0;

	//Alertas (eventos KB_Alert / KB_AlertDouble / KB_AttackPrepare) tambien en el playtest
	var eventNotes:Array<Dynamic> = [];
	var kb_attack_alert:FlxSprite;
	var hazardOverlayShit:BGSprite;
	var qtAlertAdded:Bool = false;

	//Alertas de colores (KB_Alerts_Yellow a la izquierda / KB_Alerts_Red a la derecha) y KB_Alert al centro, todas a la misma altura
	var kbColorAlerts:Map<String, FlxSprite> = new Map();
	var kbAlertCenterX:Float = 640;	//KB_Alert: centro horizontal de la pantalla
	var kbAlertCenterY:Float = 360;	//altura de las 3 alertas (la que ya tenia KB_Alert)
	var kbYellowCenterX:Float = 280;	//amarilla: izquierda
	var kbRedCenterX:Float = 1000;	//roja: derecha
	var kbGodiPoss:Bool = false;	//Godination_Alert_Poss ya se llamo: KB_Alerts_Godi usa las posiciones de izquierda / derecha en vez del centro
	var kbAltAlerts:Map<String, FlxSprite> = new Map();	//Corrupt / Duo / Energized / Purple / Mania (siempre en el centro, donde va KB_Alert)
	var kbAtlasCache:Map<String, String> = new Map();	//atlas ya buscados ('' = no se encontro)
	var kbDebugText:FlxText;	//mensaje en pantalla cuando una alerta de color falla
	var kbAlertColorDone:Array<String> = [];	//imagenes de alerta ya coloreadas (Options > Alerts Color)

	public function new(startPos:Float) {
		this.startPos = startPos;
		Conductor.songPosition = startPos - startOffset;

		startOffset = Conductor.crochet;
		timerToStart = startOffset;
		super();
	}

	var scoreTxt:FlxText;
	var stepTxt:FlxText;
	var beatTxt:FlxText;
	
	var timerToStart:Float = 0;
	private var noteTypeMap:Map<String, Bool> = new Map<String, Bool>();
	
	// Less laggy controls
	private var keysArray:Array<Dynamic>;

	public static var instance:EditorPlayState;

	override function create()
	{
		instance = this;

		var bg:FlxSprite = new FlxSprite().loadGraphic(Paths.image('menuDesat'));
		bg.scrollFactor.set();
		bg.color = FlxColor.fromHSB(FlxG.random.int(0, 359), FlxG.random.float(0, 0.8), FlxG.random.float(0.3, 1));
		add(bg);

		keysArray = [
			ClientPrefs.copyKey(ClientPrefs.keyBinds.get('note_left')),
			ClientPrefs.copyKey(ClientPrefs.keyBinds.get('note_down')),
			ClientPrefs.copyKey(ClientPrefs.keyBinds.get('note_up')),
			ClientPrefs.copyKey(ClientPrefs.keyBinds.get('note_right'))
		];
		
		strumLine = new FlxSprite(ClientPrefs.middleScroll ? PlayState.STRUM_X_MIDDLESCROLL : PlayState.STRUM_X, 50).makeGraphic(FlxG.width, 10);
		if(ClientPrefs.downScroll) strumLine.y = FlxG.height - 150;
		strumLine.scrollFactor.set();
		
		comboGroup = new FlxTypedGroup<FlxSprite>();
		add(comboGroup);

		strumLineNotes = new FlxTypedGroup<StrumNote>();
		opponentStrums = new FlxTypedGroup<StrumNote>();
		playerStrums = new FlxTypedGroup<StrumNote>();
		add(strumLineNotes);

		generateStaticArrows(0);
		generateStaticArrows(1);
		/*if(ClientPrefs.middleScroll) {
			opponentStrums.forEachAlive(function (note:StrumNote) {
				note.visible = false;
			});
		}*/
		
		grpNoteSplashes = new FlxTypedGroup<NoteSplash>();
		add(grpNoteSplashes);

		var splash:NoteSplash = new NoteSplash(100, 100, 0);
		grpNoteSplashes.add(splash);
		splash.alpha = 0.0;

		createAlertSprites();
		
		if (PlayState.SONG.needsVoices)
			vocals = new FlxSound().loadEmbedded(Paths.voices(PlayState.SONG.song));
		else
			vocals = new FlxSound();

		generateSong(PlayState.SONG.song);
		#if LUA_ALLOWED
		for (notetype in noteTypeMap.keys()) {
			var luaToLoad:String = Paths.modFolders('custom_notetypes/' + notetype + '.lua');
			if(sys.FileSystem.exists(luaToLoad)) {
				var lua:editors.EditorLua = new editors.EditorLua(luaToLoad);
				new FlxTimer().start(0.1, function (tmr:FlxTimer) {
					lua.stop();
					lua = null;
				});
			}
		}
		#end
		noteTypeMap.clear();
		noteTypeMap = null;

		scoreTxt = new FlxText(0, FlxG.height - 50, FlxG.width, "Hits: 0 | Misses: 0", 20);
		scoreTxt.setFormat(Paths.font("vcr.ttf"), 20, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		scoreTxt.scrollFactor.set();
		scoreTxt.borderSize = 1.25;
		scoreTxt.visible = !ClientPrefs.hideHud;
		add(scoreTxt);
		
		beatTxt = new FlxText(10, 610, FlxG.width, "Beat: 0", 20);
		beatTxt.setFormat(Paths.font("vcr.ttf"), 20, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		beatTxt.scrollFactor.set();
		beatTxt.borderSize = 1.25;
		add(beatTxt);

		stepTxt = new FlxText(10, 640, FlxG.width, "Step: 0", 20);
		stepTxt.setFormat(Paths.font("vcr.ttf"), 20, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		stepTxt.scrollFactor.set();
		stepTxt.borderSize = 1.25;
		add(stepTxt);

		var tipText:FlxText = new FlxText(10, FlxG.height - 24, 0, 'Press ESC to Go Back to Chart Editor', 16);
		tipText.setFormat(Paths.font("vcr.ttf"), 16, FlxColor.WHITE, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		tipText.borderSize = 2;
		tipText.scrollFactor.set();
		add(tipText);
		FlxG.mouse.visible = false;

		//sayGo();
		if(!ClientPrefs.controllerMode)
		{
			FlxG.stage.addEventListener(KeyboardEvent.KEY_DOWN, onKeyPress);
			FlxG.stage.addEventListener(KeyboardEvent.KEY_UP, onKeyRelease);
		}
		super.create();
	}

	function sayGo() {
		var go:FlxSprite = new FlxSprite().loadGraphic(Paths.image('go'));
		go.scrollFactor.set();

		go.updateHitbox();

		go.screenCenter();
		go.antialiasing = ClientPrefs.globalAntialiasing;
		add(go);
		FlxTween.tween(go, {y: go.y += 100, alpha: 0}, Conductor.crochet / 1000, {
			ease: FlxEase.cubeInOut,
			onComplete: function(twn:FlxTween)
			{
				go.destroy();
			}
		});
		FlxG.sound.play(Paths.sound('introGo'), 0.6);
	}

	//var songScore:Int = 0;
	var songHits:Int = 0;
	var songMisses:Int = 0;
	var startingSong:Bool = true;
	private function generateSong(dataPath:String):Void
	{
		FlxG.sound.playMusic(Paths.inst(PlayState.SONG.song), 0, false);
		FlxG.sound.music.pause();
		FlxG.sound.music.onComplete = endSong;
		vocals.pause();
		vocals.volume = 0;

		var songData = PlayState.SONG;
		Conductor.changeBPM(songData.bpm);
		
		notes = new FlxTypedGroup<Note>();
		add(notes);
		
		var noteData:Array<SwagSection>;

		// NEW SHIT
		noteData = songData.notes;

		var playerCounter:Int = 0;

		var daBeats:Int = 0; // Not exactly representative of 'daBeats' lol, just how much it has looped

		for (section in noteData)
		{
			for (songNotes in section.sectionNotes)
			{
				if(songNotes[1] > -1) { //Real notes
					var daStrumTime:Float = songNotes[0];
					if(daStrumTime >= startPos) {
						var daNoteData:Int = Std.int(songNotes[1] % 4);

						var gottaHitNote:Bool = section.mustHitSection;

						if (songNotes[1] > 3)
						{
							gottaHitNote = !section.mustHitSection;
						}

						var oldNote:Note;
						if (unspawnNotes.length > 0)
							oldNote = unspawnNotes[Std.int(unspawnNotes.length - 1)];
						else
							oldNote = null;

						var swagNote:Note = new Note(daStrumTime, daNoteData, oldNote);
						swagNote.mustPress = gottaHitNote;
						swagNote.sustainLength = songNotes[2];
						swagNote.noteType = songNotes[3];
						if(!Std.isOfType(songNotes[3], String)) swagNote.noteType = editors.ChartingState.noteTypeList[songNotes[3]]; //Backward compatibility + compatibility with Week 7 charts
						swagNote.scrollFactor.set();

						var susLength:Float = swagNote.sustainLength;

						susLength = susLength / Conductor.stepCrochet;
						unspawnNotes.push(swagNote);

						var floorSus:Int = Math.floor(susLength);
						if(floorSus > 0) {
							for (susNote in 0...floorSus+1)
							{
								oldNote = unspawnNotes[Std.int(unspawnNotes.length - 1)];

								var sustainNote:Note = new Note(daStrumTime + (Conductor.stepCrochet * susNote) + (Conductor.stepCrochet / FlxMath.roundDecimal(PlayState.SONG.speed, 2)), daNoteData, oldNote, true);
								sustainNote.mustPress = gottaHitNote;
								sustainNote.noteType = swagNote.noteType;
								sustainNote.scrollFactor.set();
								unspawnNotes.push(sustainNote);

								if (sustainNote.mustPress)
								{
									sustainNote.x += FlxG.width / 2; // general offset
								}
								else if(ClientPrefs.middleScroll)
								{
									sustainNote.x += 310;
									if(daNoteData > 1)
									{ //Up and Right
										sustainNote.x += FlxG.width / 2 + 25;
									}
								}
							}
						}

						if (swagNote.mustPress)
						{
							swagNote.x += FlxG.width / 2; // general offset
						}
						else if(ClientPrefs.middleScroll)
						{
							swagNote.x += 310;
							if(daNoteData > 1) //Up and Right
							{
								swagNote.x += FlxG.width / 2 + 25;
							}
						}
						
						if(!noteTypeMap.exists(swagNote.noteType)) {
							noteTypeMap.set(swagNote.noteType, true);
						}
					}
				}
			}
			daBeats += 1;
		}

		loadAlertEvents(dataPath);

		unspawnNotes.sort(sortByShit);
		generatedMusic = true;
	}

	function startSong():Void
	{
		startingSong = false;
		FlxG.sound.music.time = startPos;
		FlxG.sound.music.play();
		FlxG.sound.music.volume = 1;
		vocals.volume = 1;
		vocals.time = startPos;
		vocals.play();
	}

	function sortByShit(Obj1:Note, Obj2:Note):Int
	{
		return FlxSort.byValues(FlxSort.ASCENDING, Obj1.strumTime, Obj2.strumTime);
	}

	private function endSong() {
		LoadingState.loadAndSwitchState(new editors.ChartingState());
	}

	override function update(elapsed:Float) {
		if (FlxG.keys.justPressed.ESCAPE)
		{
			FlxG.sound.music.pause();
			vocals.pause();
			LoadingState.loadAndSwitchState(new editors.ChartingState());
		}

		if (startingSong) {
			timerToStart -= elapsed * 1000;
			Conductor.songPosition = startPos - timerToStart;
			if(timerToStart < 0) {
				startSong();
			}
		} else {
			Conductor.songPosition += elapsed * 1000;
		}

		//Eventos de alerta
		while(eventNotes.length > 0 && Conductor.songPosition >= eventNotes[0][0])
		{
			var alertEvent:Array<Dynamic> = eventNotes.shift();
			triggerAlertEvent(alertEvent[1], alertEvent[2], alertEvent[3]);
		}

		if(hazardOverlayShit != null && hazardOverlayShit.alpha > 0)
			hazardOverlayShit.alpha -= 1.2 * elapsed;

		var roundedSpeed:Float = FlxMath.roundDecimal(PlayState.SONG.speed, 2);
		if (unspawnNotes[0] != null)
		{
			var time:Float = 1500;
			if(roundedSpeed < 1) time /= roundedSpeed;

			while (unspawnNotes.length > 0 && unspawnNotes[0].strumTime - Conductor.songPosition < time)
			{
				var dunceNote:Note = unspawnNotes[0];
				notes.insert(0, dunceNote);

				var index:Int = unspawnNotes.indexOf(dunceNote);
				unspawnNotes.splice(index, 1);
			}
		}
		
		if (generatedMusic)
		{
			var fakeCrochet:Float = (60 / PlayState.SONG.bpm) * 1000;
			notes.forEachAlive(function(daNote:Note)
			{
				/*if (daNote.y > FlxG.height)
				{
					daNote.active = false;
					daNote.visible = false;
				}
				else
				{
					daNote.visible = true;
					daNote.active = true;
				}*/

				// i am so fucking sorry for this if condition
				var strumX:Float = 0;
				var strumY:Float = 0;
				if(daNote.mustPress) {
					strumX = playerStrums.members[daNote.noteData].x;
					strumY = playerStrums.members[daNote.noteData].y;
				} else {
					strumX = opponentStrums.members[daNote.noteData].x;
					strumY = opponentStrums.members[daNote.noteData].y;
				}

				strumX += daNote.offsetX;
				strumY += daNote.offsetY;
				var center:Float = strumY + Note.swagWidth / 2;

				if(daNote.copyX) {
					daNote.x = strumX;
				}
				if(daNote.copyY) {
					if (ClientPrefs.downScroll) {
						daNote.y = (strumY + 0.45 * (Conductor.songPosition - daNote.strumTime) * roundedSpeed);
						if (daNote.isSustainNote) {
							//Jesus fuck this took me so much mother fucking time AAAAAAAAAA
							if (daNote.animation.curAnim.name.endsWith('end')) {
								daNote.y += 10.5 * (fakeCrochet / 400) * 1.5 * roundedSpeed + (46 * (roundedSpeed - 1));
								daNote.y -= 46 * (1 - (fakeCrochet / 600)) * roundedSpeed;
								if(PlayState.isPixelStage) {
									daNote.y += 8;
								} else {
									daNote.y -= 19;
								}
							} 
							daNote.y += (Note.swagWidth / 2) - (60.5 * (roundedSpeed - 1));
							daNote.y += 27.5 * ((PlayState.SONG.bpm / 100) - 1) * (roundedSpeed - 1);

							if(daNote.mustPress || !daNote.ignoreNote)
							{
								if(daNote.y - daNote.offset.y * daNote.scale.y + daNote.height >= center
									&& (!daNote.mustPress || (daNote.wasGoodHit || (daNote.prevNote.wasGoodHit && !daNote.canBeHit))))
								{
									var swagRect = new FlxRect(0, 0, daNote.frameWidth, daNote.frameHeight);
									swagRect.height = (center - daNote.y) / daNote.scale.y;
									swagRect.y = daNote.frameHeight - swagRect.height;

									daNote.clipRect = swagRect;
								}
							}
						}
					} else {
						daNote.y = (strumY - 0.45 * (Conductor.songPosition - daNote.strumTime) * roundedSpeed);

						if(daNote.mustPress || !daNote.ignoreNote)
						{
							if (daNote.isSustainNote
								&& daNote.y + daNote.offset.y * daNote.scale.y <= center
								&& (!daNote.mustPress || (daNote.wasGoodHit || (daNote.prevNote.wasGoodHit && !daNote.canBeHit))))
							{
								var swagRect = new FlxRect(0, 0, daNote.width / daNote.scale.x, daNote.height / daNote.scale.y);
								swagRect.y = (center - daNote.y) / daNote.scale.y;
								swagRect.height -= swagRect.y;

								daNote.clipRect = swagRect;
							}
						}
					}
				}

				if (!daNote.mustPress && daNote.wasGoodHit && !daNote.hitByOpponent && !daNote.ignoreNote)
				{
					if (PlayState.SONG.needsVoices)
						vocals.volume = 1;

					var time:Float = 0.15;
					if(daNote.isSustainNote && !daNote.animation.curAnim.name.endsWith('end')) {
						time += 0.15;
					}
					StrumPlayAnim(true, Std.int(Math.abs(daNote.noteData)) % 4, time);
					daNote.hitByOpponent = true;

					if (!daNote.isSustainNote)
					{
						daNote.kill();
						notes.remove(daNote, true);
						daNote.destroy();
					}
				}

				var doKill:Bool = daNote.y < -daNote.height;
				if(ClientPrefs.downScroll) doKill = daNote.y > FlxG.height;

				if (doKill)
				{
					if (daNote.mustPress)
					{
						if (daNote.tooLate || !daNote.wasGoodHit)
						{
							//Dupe note remove
							notes.forEachAlive(function(note:Note) {
								if (daNote != note && daNote.mustPress && daNote.noteData == note.noteData && daNote.isSustainNote == note.isSustainNote && Math.abs(daNote.strumTime - note.strumTime) < 10) {
									note.kill();
									notes.remove(note, true);
									note.destroy();
								}
							});

							if(!daNote.ignoreNote) {
								songMisses++;
								vocals.volume = 0;
							}
						}
					}

					daNote.active = false;
					daNote.visible = false;

					daNote.kill();
					notes.remove(daNote, true);
					daNote.destroy();
				}
			});
		}

		keyShit();
		scoreTxt.text = 'Hits: ' + songHits + ' | Misses: ' + songMisses;
		beatTxt.text = 'Beat: ' + curBeat;
		stepTxt.text = 'Step: ' + curStep;
		super.update(elapsed);
	}
	
	override public function onFocus():Void
	{
		vocals.play();

		super.onFocus();
	}
	
	override public function onFocusLost():Void
	{
		vocals.pause();

		super.onFocusLost();
	}

	override function beatHit()
	{
		super.beatHit();

		if (generatedMusic)
		{
			notes.sort(FlxSort.byY, ClientPrefs.downScroll ? FlxSort.ASCENDING : FlxSort.DESCENDING);
		}
	}

	override function stepHit()
	{
		super.stepHit();
		if (FlxG.sound.music.time > Conductor.songPosition + 20 || FlxG.sound.music.time < Conductor.songPosition - 20)
		{
			resyncVocals();
		}
	}

	function resyncVocals():Void
	{
		vocals.pause();

		FlxG.sound.music.play();
		Conductor.songPosition = FlxG.sound.music.time;
		vocals.time = Conductor.songPosition;
		vocals.play();
	}
	private function onKeyPress(event:KeyboardEvent):Void
	{
		var eventKey:FlxKey = event.keyCode;
		var key:Int = getKeyFromEvent(eventKey);
		//trace('Pressed: ' + eventKey);

		if (key > -1 && (FlxG.keys.checkStatus(eventKey, JUST_PRESSED) || ClientPrefs.controllerMode))
		{
			if(generatedMusic)
			{
				//more accurate hit time for the ratings?
				var lastTime:Float = Conductor.songPosition;
				Conductor.songPosition = FlxG.sound.music.time;

				var canMiss:Bool = !ClientPrefs.ghostTapping;

				// heavily based on my own code LOL if it aint broke dont fix it
				var pressNotes:Array<Note> = [];
				//var notesDatas:Array<Int> = [];
				var notesStopped:Bool = false;

				//trace('test!');
				var sortedNotesList:Array<Note> = [];
				notes.forEachAlive(function(daNote:Note)
				{
					if (daNote.canBeHit && daNote.mustPress && !daNote.tooLate && !daNote.wasGoodHit)
					{
						if(daNote.noteData == key && !daNote.isSustainNote)
						{
							//trace('pushed note!');
							sortedNotesList.push(daNote);
							//notesDatas.push(daNote.noteData);
						}
						canMiss = true;
					}
				});
				sortedNotesList.sort((a, b) -> Std.int(a.strumTime - b.strumTime));

				if (sortedNotesList.length > 0) {
					for (epicNote in sortedNotesList)
					{
						for (doubleNote in pressNotes) {
							if (Math.abs(doubleNote.strumTime - epicNote.strumTime) < 1) {
								doubleNote.kill();
								notes.remove(doubleNote, true);
								doubleNote.destroy();
							} else
								notesStopped = true;
						}
							
						// eee jack detection before was not super good
						if (!notesStopped) {
							goodNoteHit(epicNote);
							pressNotes.push(epicNote);
						}

					}
				}
				else if (canMiss && !ClientPrefs.ghostTapping) {
					noteMiss(key);
				}

				//more accurate hit time for the ratings? part 2 (Now that the calculations are done, go back to the time it was before for not causing a note stutter)
				Conductor.songPosition = lastTime;
			}

			var spr:StrumNote = playerStrums.members[key];
			if(spr != null && spr.animation.curAnim.name != 'confirm')
			{
				spr.playAnim('pressed');
				spr.resetAnim = 0;
			}
		}
	}
		
	private function onKeyRelease(event:KeyboardEvent):Void
	{
		var eventKey:FlxKey = event.keyCode;
		var key:Int = getKeyFromEvent(eventKey);
		if(key > -1)
		{
			var spr:StrumNote = playerStrums.members[key];
			if(spr != null)
			{
				spr.playAnim('static');
				spr.resetAnim = 0;
			}
		}
		//trace('released: ' + controlArray);
	}

	private function getKeyFromEvent(key:FlxKey):Int
	{
		if(key != NONE)
		{
			for (i in 0...keysArray.length)
			{
				for (j in 0...keysArray[i].length)
				{
					if(key == keysArray[i][j])
					{
						return i;
					}
				}
			}
		}
		return -1;
	}

	private function keyShit():Void
	{
		// HOLDING
		var up = controls.NOTE_UP;
		var right = controls.NOTE_RIGHT;
		var down = controls.NOTE_DOWN;
		var left = controls.NOTE_LEFT;
		var controlHoldArray:Array<Bool> = [left, down, up, right];
		
		// TO DO: Find a better way to handle controller inputs, this should work for now
		if(ClientPrefs.controllerMode)
		{
			var controlArray:Array<Bool> = [controls.NOTE_LEFT_P, controls.NOTE_DOWN_P, controls.NOTE_UP_P, controls.NOTE_RIGHT_P];
			if(controlArray.contains(true))
			{
				for (i in 0...controlArray.length)
				{
					if(controlArray[i])
						onKeyPress(new KeyboardEvent(KeyboardEvent.KEY_DOWN, true, true, -1, keysArray[i][0]));
				}
			}
		}

		// FlxG.watch.addQuick('asdfa', upP);
		if (generatedMusic)
		{
			// rewritten inputs???
			notes.forEachAlive(function(daNote:Note)
			{
				// hold note functions
				if (daNote.isSustainNote && controlHoldArray[daNote.noteData] && daNote.canBeHit 
				&& daNote.mustPress && !daNote.tooLate && !daNote.wasGoodHit) {
					goodNoteHit(daNote);
				}
			});
		}

		// TO DO: Find a better way to handle controller inputs, this should work for now
		if(ClientPrefs.controllerMode)
		{
			var controlArray:Array<Bool> = [controls.NOTE_LEFT_R, controls.NOTE_DOWN_R, controls.NOTE_UP_R, controls.NOTE_RIGHT_R];
			if(controlArray.contains(true))
			{
				for (i in 0...controlArray.length)
				{
					if(controlArray[i])
						onKeyRelease(new KeyboardEvent(KeyboardEvent.KEY_UP, true, true, -1, keysArray[i][0]));
				}
			}
		}
	}

	var combo:Int = 0;
	function goodNoteHit(note:Note):Void
	{
		if (!note.wasGoodHit)
		{
			switch(note.noteType) {
				case 'Hurt Note': //Hurt note
					noteMiss(note.noteData);
					--songMisses;
					if(!note.isSustainNote) {
						if(!note.noteSplashDisabled) {
							spawnNoteSplashOnNote(note);
						}
					}

					note.wasGoodHit = true;
					vocals.volume = 0;

					if (!note.isSustainNote)
					{
						note.kill();
						notes.remove(note, true);
						note.destroy();
					}
					return;
			}

			if (!note.isSustainNote)
			{
				popUpScore(note);
				combo += 1;
				songHits++;
				if(combo > 9999) combo = 9999;
			}

			playerStrums.forEach(function(spr:StrumNote)
			{
				if (Math.abs(note.noteData) == spr.ID)
				{
					spr.playAnim('confirm', true);
				}
			});

			note.wasGoodHit = true;
			vocals.volume = 1;

			if (!note.isSustainNote)
			{
				note.kill();
				notes.remove(note, true);
				note.destroy();
			}
		}
	}

	function noteMiss(direction:Int = 1):Void
	{
		combo = 0;

		//songScore -= 10;
		songMisses++;

		FlxG.sound.play(Paths.soundRandom('missnote', 1, 3), FlxG.random.float(0.1, 0.2));
		vocals.volume = 0;
	}

	var COMBO_X:Float = 400;
	var COMBO_Y:Float = 340;
	private function popUpScore(note:Note = null):Void
	{
		var noteDiff:Float = Math.abs(note.strumTime - Conductor.songPosition + ClientPrefs.ratingOffset);

		vocals.volume = 1;

		var placement:String = Std.string(combo);

		var coolText:FlxText = new FlxText(0, 0, 0, placement, 32);
		coolText.x = COMBO_X;
		coolText.y = COMBO_Y;
		//

		var rating:FlxSprite = new FlxSprite();
		//var score:Int = 350;

		var daRating:String = "sick";

		if (noteDiff > Conductor.safeZoneOffset * 0.75)
		{
			daRating = 'shit';
			//score = 50;
		}
		else if (noteDiff > Conductor.safeZoneOffset * 0.5)
		{
			daRating = 'bad';
			//score = 100;
		}
		else if (noteDiff > Conductor.safeZoneOffset * 0.25)
		{
			daRating = 'good';
			//score = 200;
		}

		if(daRating == 'sick' && !note.noteSplashDisabled)
		{
			spawnNoteSplashOnNote(note);
		}
		//songScore += score;

		/* if (combo > 60)
				daRating = 'sick';
			else if (combo > 12)
				daRating = 'good'
			else if (combo > 4)
				daRating = 'bad';
			*/

		var pixelShitPart1:String = "";
		var pixelShitPart2:String = '';

		if (PlayState.isPixelStage)
		{
			pixelShitPart1 = 'pixelUI/';
			pixelShitPart2 = '-pixel';
		}

		rating.loadGraphic(Paths.image(pixelShitPart1 + daRating + pixelShitPart2));
		rating.screenCenter();
		rating.x = coolText.x - 40;
		rating.y -= 60;
		rating.acceleration.y = 550;
		rating.velocity.y -= FlxG.random.int(140, 175);
		rating.velocity.x -= FlxG.random.int(0, 10);
		rating.visible = !ClientPrefs.hideHud;
		rating.x += ClientPrefs.comboOffset[0];
		rating.y -= ClientPrefs.comboOffset[1];

		var comboSpr:FlxSprite = new FlxSprite().loadGraphic(Paths.image(pixelShitPart1 + 'combo' + pixelShitPart2));
		comboSpr.screenCenter();
		comboSpr.x = coolText.x;
		comboSpr.acceleration.y = 600;
		comboSpr.velocity.y -= 150;
		comboSpr.visible = !ClientPrefs.hideHud;
		comboSpr.x += ClientPrefs.comboOffset[0];
		comboSpr.y -= ClientPrefs.comboOffset[1];

		comboSpr.velocity.x += FlxG.random.int(1, 10);
		comboGroup.add(rating);

		if (!PlayState.isPixelStage)
		{
			rating.setGraphicSize(Std.int(rating.width * 0.7));
			rating.antialiasing = ClientPrefs.globalAntialiasing;
			comboSpr.setGraphicSize(Std.int(comboSpr.width * 0.7));
			comboSpr.antialiasing = ClientPrefs.globalAntialiasing;
		}
		else
		{
			rating.setGraphicSize(Std.int(rating.width * PlayState.daPixelZoom * 0.85));
			comboSpr.setGraphicSize(Std.int(comboSpr.width * PlayState.daPixelZoom * 0.85));
		}

		comboSpr.updateHitbox();
		rating.updateHitbox();

		var seperatedScore:Array<Int> = [];

		if(combo >= 1000) {
			seperatedScore.push(Math.floor(combo / 1000) % 10);
		}
		seperatedScore.push(Math.floor(combo / 100) % 10);
		seperatedScore.push(Math.floor(combo / 10) % 10);
		seperatedScore.push(combo % 10);

		var daLoop:Int = 0;
		for (i in seperatedScore)
		{
			var numScore:FlxSprite = new FlxSprite().loadGraphic(Paths.image(pixelShitPart1 + 'num' + Std.int(i) + pixelShitPart2));
			numScore.screenCenter();
			numScore.x = coolText.x + (43 * daLoop) - 90;
			numScore.y += 80;

			numScore.x += ClientPrefs.comboOffset[2];
			numScore.y -= ClientPrefs.comboOffset[3];

			if (!PlayState.isPixelStage)
			{
				numScore.antialiasing = ClientPrefs.globalAntialiasing;
				numScore.setGraphicSize(Std.int(numScore.width * 0.5));
			}
			else
			{
				numScore.setGraphicSize(Std.int(numScore.width * PlayState.daPixelZoom));
			}
			numScore.updateHitbox();

			numScore.acceleration.y = FlxG.random.int(200, 300);
			numScore.velocity.y -= FlxG.random.int(140, 160);
			numScore.velocity.x = FlxG.random.float(-5, 5);
			numScore.visible = !ClientPrefs.hideHud;

			if (combo >= 10 || combo == 0)
				insert(members.indexOf(strumLineNotes), numScore);

			FlxTween.tween(numScore, {alpha: 0}, 0.2, {
				onComplete: function(tween:FlxTween)
				{
					numScore.destroy();
				},
				startDelay: Conductor.crochet * 0.002
			});

			daLoop++;
		}
		/* 
			trace(combo);
			trace(seperatedScore);
			*/

		coolText.text = Std.string(seperatedScore);
		// comboGroup.add(coolText);

		FlxTween.tween(rating, {alpha: 0}, 0.2, {
			startDelay: Conductor.crochet * 0.001
		});

		FlxTween.tween(comboSpr, {alpha: 0}, 0.2, {
			onComplete: function(tween:FlxTween)
			{
				coolText.destroy();
				comboSpr.destroy();

				rating.destroy();
			},
			startDelay: Conductor.crochet * 0.001
		});
	}

	private function generateStaticArrows(player:Int):Void
	{
		for (i in 0...4)
		{
			// FlxG.log.add(i);
			var targetAlpha:Float = 1;
			if (player < 1 && ClientPrefs.middleScroll) targetAlpha = 0.35;

			var babyArrow:StrumNote = new StrumNote(ClientPrefs.middleScroll ? PlayState.STRUM_X_MIDDLESCROLL : PlayState.STRUM_X, strumLine.y, i, player);
			babyArrow.alpha = targetAlpha;

			if (player == 1)
			{
				playerStrums.add(babyArrow);
			}
			else
			{
				if(ClientPrefs.middleScroll)
				{
					babyArrow.x += 310;
					if(i > 1) { //Up and Right
						babyArrow.x += FlxG.width / 2 + 25;
					}
				}
				opponentStrums.add(babyArrow);
			}

			strumLineNotes.add(babyArrow);
			babyArrow.postAddedToGroup();
		}
	}


	// For Opponent's notes glow
	function StrumPlayAnim(isDad:Bool, id:Int, time:Float) {
		var spr:StrumNote = null;
		if(isDad) {
			spr = strumLineNotes.members[id];
		} else {
			spr = playerStrums.members[id];
		}

		if(spr != null) {
			spr.playAnim('confirm', true);
			spr.resetAnim = time;
		}
	}


	// Note splash shit, duh
	function spawnNoteSplashOnNote(note:Note) {
		if(ClientPrefs.noteSplashes && note != null) {
			var strum:StrumNote = playerStrums.members[note.noteData];
			if(strum != null) {
				spawnNoteSplash(strum.x, strum.y, note.noteData, note);
			}
		}
	}

	function spawnNoteSplash(x:Float, y:Float, data:Int, ?note:Note = null) {
		var skin:String = 'noteSplashes';
		if(PlayState.SONG.splashSkin != null && PlayState.SONG.splashSkin.length > 0) skin = PlayState.SONG.splashSkin;
		
		var hue:Float = ClientPrefs.arrowHSV[data % 4][0] / 360;
		var sat:Float = ClientPrefs.arrowHSV[data % 4][1] / 100;
		var brt:Float = ClientPrefs.arrowHSV[data % 4][2] / 100;
		if(note != null) {
			skin = note.noteSplashTexture;
			hue = note.noteSplashHue;
			sat = note.noteSplashSat;
			brt = note.noteSplashBrt;
		}

		var splash:NoteSplash = grpNoteSplashes.recycle(NoteSplash);
		splash.setupNoteSplash(x, y, data, skin, hue, sat, brt);
		grpNoteSplashes.add(splash);
	}
	
	function createAlertSprites():Void
	{
		PlayState.loadKBSettings(); //volumen, alertas invisibles y alert overhaul guardados

		if(ClientPrefs.flashing)
		{
			hazardOverlayShit = new BGSprite('hazard/inhuman-port/alert-vignette');
			hazardOverlayShit.setGraphicSize(FlxG.width, FlxG.height);
			hazardOverlayShit.screenCenter();
			hazardOverlayShit.x += (FlxG.width/2) - 60;
			hazardOverlayShit.y += (FlxG.height/2) - 20;
			hazardOverlayShit.updateHitbox();
			hazardOverlayShit.alpha = 0;
			add(hazardOverlayShit);
		}

		kb_attack_alert = new FlxSprite();
		kb_attack_alert.frames = Paths.getSparrowAtlas('hazard/qt-port/attack_alert_NEW');
		kb_attack_alert.animation.addByPrefix('alert', 'kb_attack_animation_alert-single', 24, false);
		kb_attack_alert.animation.addByPrefix('alertDOUBLE', 'kb_attack_animation_alert-double', 24, false);
		kb_attack_alert.animation.addByPrefix('alertTRIPLE', 'kb_attack_animation_alert-triple', 24, false);
		kb_attack_alert.animation.addByPrefix('alertQUAD', 'kb_attack_animation_alert-quad', 24, false);
		kb_attack_alert.animation.addByPrefix('alertQUINT', 'kb_attack_animation_alert-quint', 24, false);
		kb_attack_alert.animation.addByPrefix('alertSEXT', 'kb_attack_animation_alert-sext', 24, false);
		kb_attack_alert.animation.addByPrefix('alertSEPT', 'kb_attack_animation_septuple', 24, false);
		kb_attack_alert.animation.addByPrefix('alertOCTA', 'kb_attack_animation_octavople', 24, false);
		kb_attack_alert.animation.addByPrefix('alertNOVE', 'kb_attack_animation_novetuple', 24, false);
		kb_attack_alert.animation.addByPrefix('alertDECE', 'kb_attack_animation_decetuple', 24, false);
		kb_attack_alert.animation.addByPrefix('alertUNDECE', 'kb_attack_animation_undecetuple', 24, false);
		kb_attack_alert.antialiasing = ClientPrefs.globalAntialiasing;
		kb_attack_alert.setGraphicSize(Std.int(kb_attack_alert.width * PlayState.kbAlertScale));
		kb_attack_alert.scrollFactor.set();
		kb_attack_alert.x = FlxG.width - 700;
		kb_attack_alert.y = 205;
		kb_attack_alert.visible = !PlayState.invisibleAlerts;
		kbApplyAlertColor(kb_attack_alert);
	}

	//Options > Alerts Color: colorea el sprite con los colores guardados (cada imagen se colorea una sola vez)
	function kbApplyAlertColor(spr:FlxSprite):Void
	{
		if(spr == null || spr.graphic == null || spr.graphic.key == null) return;
		if(kbAlertColorDone.indexOf(spr.graphic.key) >= 0) return;
		kbAlertColorDone.push(spr.graphic.key);
		options.AlertColorSubState.applyToSprite(spr);
	}

	//Eventos de alerta del chart (los del chart y los de events.json), solo desde donde empieza el playtest
	function loadAlertEvents(songName:String):Void
	{
		#if sys
		var songPath:String = Paths.formatToSongPath(songName);
		if(sys.FileSystem.exists(Paths.modsJson(songPath + '/events')) || sys.FileSystem.exists(Paths.json(songPath + '/events')))
		{
			var extraEvents:Array<Dynamic> = Song.loadFromJson('events', songPath).events;
			addAlertEvents(extraEvents);
		}
		#end
		addAlertEvents(PlayState.SONG.events);

		eventNotes.sort(function(a:Array<Dynamic>, b:Array<Dynamic>):Int {
			return FlxSort.byValues(FlxSort.ASCENDING, a[0], b[0]);
		});
	}

	function addAlertEvents(eventsData:Array<Dynamic>):Void
	{
		if(eventsData == null) return;
		for(event in eventsData)
		{
			var beforeStart:Bool = event[0] < startPos;
			for(i in 0...event[1].length)
			{
				var eventName:String = canonicalAlertEvent(Std.string(event[1][i][0]));
				if(eventName == null) continue;
				//Si Godination_Alert_Poss esta antes de donde empieza el playtest, igual cuenta (en el juego ya se habria llamado)
				if(eventName == 'Godination_Alert_Poss' && beforeStart) { kbGodiPoss = true; continue; }
				if(beforeStart) continue;
				var v1:String = event[1][i][1] == null ? '' : Std.string(event[1][i][1]);
				var v2:String = event[1][i][2] == null ? '' : Std.string(event[1][i][2]);
				eventNotes.push([event[0], eventName, v1, v2]);
			}
		}
	}

	//Acepta variantes del nombre (KB_AlertsRed, KB-Alerts-Red, kb alerts red...) y devuelve el nombre canonico, o null si no es una alerta
	function canonicalAlertEvent(name:String):Null<String>
	{
		if(name == null) return null;
		var n:String = name.toLowerCase();
		n = StringTools.replace(n, '_', '');
		n = StringTools.replace(n, '-', '');
		n = StringTools.replace(n, ' ', '');
		switch(n)
		{
			case 'kbalert': return 'KB_Alert';
			case 'kbalertdouble': return 'KB_AlertDouble';
			case 'kbattackprepare': return 'KB_AttackPrepare';
			case 'kbalertsyellow' | 'kbalertyellow': return 'KB_Alerts_Yellow';
			case 'kbalertsred' | 'kbalertred' | 'kbalertshell' | 'kbalerthell': return 'KB_Alerts_Red';
			case 'kbalertsgodi' | 'kbalertgodi': return 'KB_Alerts_Godi';
			case 'godinationalertposs': return 'Godination_Alert_Poss';
			case 'kbalertcorrupt': return 'KB_Alert_Corrupt';
			case 'kbalertduo': return 'KB_Alert_Duo';
			case 'kbalertenergized': return 'KB_Alert_Energized';
			case 'kbalertpurple': return 'KB_Alert_Purple';
			case 'kbalertmania': return 'KB_Alert_Mania';
		}
		return null;
	}

	function triggerAlertEvent(eventName:String, value1:String, value2:String):Void
	{
		if(value1 == null) value1 = '';

		switch(eventName)
		{
			case 'KB_Alert':
				var parsedAlert:Null<Int> = Std.parseInt(value1);
				var alertType:Int = 1;
				if(parsedAlert == null)
				{
					//Si value1 no es un numero, mira si lo escribieron con palabras
					switch(value1.toLowerCase())
					{
						case "double":
							alertType = 2;
						case "triple":
							alertType = 3;
						case "quadruple" | "quad":
							alertType = 4;
						case "quintuple" | "quint" | "pentagram" | "penta":
							alertType = 5;
						case "sextuple" | "sext":
							alertType = 6;
						case "septuple" | "sept":
							alertType = 7;
						case "octavuple" | "octuple" | "octavople" | "octa":
							alertType = 8;
						case "novetuple" | "novenuple" | "nonuple" | "nove":
							alertType = 9;
						case "decetuple" | "decuple" | "dece":
							alertType = 10;
						case "undecetuple" | "undecuple" | "undece":
							alertType = 11;
						default:
							alertType = 1;
					}
				}
				else alertType = parsedAlert;
				kbATTACK_ALERT(alertType);
			case 'KB_AlertDouble':
				kbATTACK_ALERT(2);
			case 'KB_AttackPrepare':
				//En PlayState tambien prepara la sierra; aqui solo se muestra la alerta
				if(value1 != '0') kbATTACK_ALERT(1);
			case 'KB_Alerts_Yellow':
				kbColorAlert(false, value1);
			case 'KB_Alerts_Red':
				kbColorAlert(true, value1);
			case 'Godination_Alert_Poss':
				kbGodiPoss = true;
			case 'KB_Alerts_Godi':
				//value1 = amarilla, value2 = hell (1 a 6). Suenan las dos. En el centro, o a los lados si ya se llamo Godination_Alert_Poss
				if(value2 == null) value2 = '';
				var godiYellowX:Float = kbGodiPoss ? kbYellowCenterX : kbAlertCenterX;
				var godiRedX:Float = kbGodiPoss ? kbRedCenterX : kbAlertCenterX;
				kbColorAlertAt(false, parseGodiAlertType(value1), godiYellowX);
				kbColorAlertAt(true, parseGodiAlertType(value2), godiRedX);
			case 'KB_Alert_Corrupt':
				kbAltAlert('corrupt', value1);
			case 'KB_Alert_Duo':
				kbAltAlert('duo', value1);
			case 'KB_Alert_Energized':
				kbAltAlert('energized', value1);
			case 'KB_Alert_Purple':
				kbAltAlert('purple', value1);
			case 'KB_Alert_Mania':
				kbAltAlert('mania', value1);
		}
	}

	//Tipo de alerta para KB_Alerts_Godi: 1 a 6 (o con palabras). Cualquier otra cosa = 0 (no sale esa alerta)
	function parseGodiAlertType(value:String):Int
	{
		if(value == null) return 0;
		var v:String = StringTools.trim(value).toLowerCase();
		if(v == '') return 0;
		var n:Null<Int> = Std.parseInt(v);
		if(n != null) return (n >= 1 && n <= 6) ? n : 0;
		switch(v)
		{
			case 'single': return 1;
			case 'double': return 2;
			case 'triple': return 3;
			case 'quadruple' | 'quad': return 4;
			case 'quintuple' | 'quint' | 'pentagram' | 'penta': return 5;
			case 'sextuple' | 'sext': return 6;
		}
		return 0;
	}

	//Alertas Corrupt / Duo / Energized / Purple (1 a 4) y Mania (1, 2 y 4): centradas donde va KB_Alert, sin viñeta, con su sonido
	function kbAltAlert(variant:String, value1:String):Void
	{
		var isMania:Bool = (variant == 'mania');
		var label:String = 'KB_Alert_' + variant;
		var t:Int = 1;
		var cleaned:String = StringTools.trim(value1 == null ? '' : value1).toLowerCase();
		var parsedType:Null<Int> = Std.parseInt(cleaned);
		if(parsedType != null) t = parsedType;
		else
		{
			switch(cleaned)
			{
				case 'double': t = 2;
				case 'triple': t = 3;
				case 'quadruple' | 'quad': t = 4;
			}
		}
		if(isMania) { if(t != 2 && t != 4) t = 1; }
		else if(t < 1 || t > 4) t = 1;

		var base:String = 'alert';
		switch(t)
		{
			case 2: base = 'alertDouble';
			case 3: base = 'alertTriple';
			case 4: base = 'alertQuadruple';
		}
		var suffix:String = 'Mania';
		switch(variant)
		{
			case 'corrupt': suffix = 'C';
			case 'duo': suffix = 'Duo';
			case 'energized': suffix = 'E';
			case 'purple': suffix = 'P';
		}
		var soundPath:String = (isMania ? 'hazard/Mania/' : 'hazard/Alerts/') + base + suffix;

		var key:String = isMania ? ('mania' + t) : variant;
		var spr:FlxSprite = kbAltAlerts.get(key);
		if(spr == null)
		{
			var atlasPath:String = '';
			if(isMania)
				atlasPath = 'hazard/qt-port/Mania/' + (t == 1 ? 'Attack_alert_TR' : (t == 2 ? 'Attack_alert_TSD' : 'Attack_alert_TST'));
			else
			{
				var fileName:String = 'ALERT-M';
				switch(variant)
				{
					case 'corrupt': fileName = 'ALERT-C';
					case 'duo': fileName = 'ALERT-H';
					case 'energized': fileName = 'ALERT-IM';
				}
				atlasPath = 'hazard/qt-port/Alerts/' + fileName;
			}

			var newSpr:FlxSprite = new FlxSprite();
			try
			{
				newSpr.frames = Paths.getSparrowAtlas(atlasPath);
			}
			catch(e:Dynamic)
			{
				kbAlertDebug(label + ': no se pudo cargar el atlas ' + atlasPath + ' (falta el png o el .xml?)');
				kbPlayAltAlertSound(soundPath);
				return;
			}
			if(newSpr.frames == null)
			{
				kbAlertDebug(label + ': el atlas ' + atlasPath + ' no tiene frames (revisa el .xml)');
				kbPlayAltAlertSound(soundPath);
				return;
			}

			if(isMania)
				newSpr.animation.addByPrefix('alert', (t == 1 ? 'Attack_AlertTR' : (t == 2 ? 'mkb-attack-alert-tsd' : 'mkb-attack-alert-tst')), 24, false);
			else
			{
				newSpr.animation.addByPrefix('alert1', 'AL_Left', 24, false);
				newSpr.animation.addByPrefix('alert2', 'AL_Down', 24, false);
				newSpr.animation.addByPrefix('alert3', 'AL_Right', 24, false);
				newSpr.animation.addByPrefix('alert4', 'AL_Up', 24, false);
			}
			newSpr.scale.set(1.5, 1.5);
			newSpr.antialiasing = ClientPrefs.globalAntialiasing;
			newSpr.scrollFactor.set();
			newSpr.visible = false;
			kbApplyAlertColor(newSpr);
			add(newSpr);
			kbAltAlerts.set(key, newSpr);
			spr = newSpr;
		}

		//Solo se ve una alerta a la vez en el centro
		for(otherKey in kbAltAlerts.keys())
		{
			var other:FlxSprite = kbAltAlerts.get(otherKey);
			if(other != spr) other.visible = false;
		}
		if(kb_attack_alert != null) kb_attack_alert.visible = false;

		spr.alpha = 1;
		spr.visible = !PlayState.invisibleAlerts;
		spr.animation.play(isMania ? 'alert' : ('alert' + t), true);
		centerAlertIcon(spr, kbAlertCenterX, kbAlertCenterY);
		kbPlayAltAlertSound(soundPath);
	}

	function kbPlayAltAlertSound(path:String):Void
	{
		var snd = Paths.sound(path);
		if(snd != null) FlxG.sound.play(snd, PlayState.alertVolume);
		else trace('[KB Alerts] no se encontro el sonido ' + path);
	}

	//Tipo de alerta segun value1: vacio = 1 (igual que KB_Alert), 1-6 = tipo, 0 = sin alerta. Devuelve 0 si no hay que mostrar nada
	function parseColorAlertType(value1:String):Int
	{
		if(value1 == null) return 1;
		var v:String = StringTools.trim(value1).toLowerCase();
		if(v == '') return 1;
		var n:Null<Int> = Std.parseInt(v);
		if(n != null)
		{
			if(n <= 0) return 0;
			return n > 6 ? 6 : n;
		}
		switch(v)
		{
			case 'double': return 2;
			case 'triple': return 3;
			case 'quadruple' | 'quad': return 4;
			case 'quintuple' | 'quint' | 'pentagram' | 'penta': return 5;
			case 'sextuple' | 'sext': return 6;
		}
		return 1;
	}

	//Alertas de SawbladeMechanicHell.lua (solo las alertas, las sierras no se muestran). Mismos atlas, animaciones y sonidos que el lua
	function kbColorAlert(red:Bool, value1:String):Void
	{
		kbColorAlertAt(red, parseColorAlertType(value1), red ? kbRedCenterX : kbYellowCenterX);
	}

	//Igual que kbColorAlert pero con el tipo ya calculado (1 a 6) y el centro horizontal donde se coloca
	function kbColorAlertAt(red:Bool, t:Int, centerX:Float):Void
	{
		var label:String = red ? 'KB_Alerts_Red' : 'KB_Alerts_Yellow';
		if(t <= 0) return;

		var prefixes:Array<String> = ['kb_attack_animation_alert-single', 'kb_attack_animation_alert-double', 'kb_attack_animation_alert-triple', 'kb_attack_animation_alert-quad', 'Attack_alert-QN', 'Attack_alert-DS'];
		var keywords:Array<Array<String>> = [['single'], ['double'], ['triple'], ['quad'], ['quint', 'penta', 'qn'], ['sext', 'ds']];
		var sounds:Array<String> = ['hazard/godination/alert', 'hazard/godination/alertDouble', 'hazard/godination/alertTriple', 'hazard/godination/alertQuadruple', 'hazard/godination/alertQuintuple', 'hazard/godination/alertSextuple'];
		var key:String = (red ? 'red' : 'yellow') + t;

		var spr:FlxSprite = kbColorAlerts.get(key);
		if(spr == null)
		{
			var names:Array<String> = red ? ['attack_alert_HELL', 'attack_alert_RED'] : ['attack_alert_YELLOW'];
			var atlasPath:Null<String> = findAlertAtlas(names);
			if(atlasPath == null)
			{
				kbAlertDebug(label + ': no se encontro ' + names[0] + ' (png + xml) en images/ ni en ninguna subcarpeta');
				kbPlayAlertSound(sounds[t - 1]);
				return;
			}

			var newSpr:FlxSprite = new FlxSprite();
			try
			{
				newSpr.frames = Paths.getSparrowAtlas(atlasPath);
			}
			catch(e:Dynamic)
			{
				kbAlertDebug(label + ': no se pudo cargar el atlas ' + atlasPath + ' (falta el .xml?)');
				kbPlayAlertSound(sounds[t - 1]);
				return;
			}
			if(newSpr.frames == null)
			{
				kbAlertDebug(label + ': el atlas ' + atlasPath + ' no tiene frames (revisa el .xml)');
				kbPlayAlertSound(sounds[t - 1]);
				return;
			}

			newSpr.animation.addByPrefix('alert', prefixes[t - 1], 24, false);

			//Si el prefijo exacto no existe en este atlas, busca uno parecido entre los nombres reales de los frames
			var available:Array<String> = [];
			if(newSpr.animation.getByName('alert') == null)
			{
				for(fr in newSpr.frames.frames)
				{
					var p:String = fr.name;
					if(p == null) continue;
					while(p.length > 0 && p.charCodeAt(p.length - 1) >= 48 && p.charCodeAt(p.length - 1) <= 57) p = p.substr(0, p.length - 1);
					if(available.indexOf(p) == -1) available.push(p);
				}
				for(p in available)
				{
					var lower:String = p.toLowerCase();
					var match:Bool = false;
					for(k in keywords[t - 1]) if(lower.indexOf(k) != -1) match = true;
					if(match)
					{
						newSpr.animation.addByPrefix('alert', p, 24, false);
						break;
					}
				}
			}
			if(newSpr.animation.getByName('alert') == null)
			{
				kbAlertDebug(label + ': ' + atlasPath + ' no tiene la animacion ' + prefixes[t - 1] + '. Prefijos que tiene: ' + available.slice(0, 6).join(', '));
				kbPlayAlertSound(sounds[t - 1]);
				return;
			}

			newSpr.scale.set(1.4, 1.4);
			newSpr.antialiasing = ClientPrefs.globalAntialiasing;
			newSpr.scrollFactor.set();
			kbApplyAlertColor(newSpr);
			add(newSpr);
			kbColorAlerts.set(key, newSpr);
			spr = newSpr;
		}

		spr.alpha = 1;
		spr.visible = !PlayState.invisibleAlerts;
		spr.animation.play('alert', true);
		centerAlertIcon(spr, centerX, kbAlertCenterY);
		kbPlayAlertSound(sounds[t - 1]);
	}

	function kbPlayAlertSound(path:String):Void
	{
		var snd = Paths.sound(path);
		if(snd != null) FlxG.sound.play(snd, 1);
		else trace('[KB Alerts] no se encontro el sonido ' + path);
	}

	//Muestra un aviso en pantalla (y en consola) cuando una alerta de color no se puede mostrar
	function kbAlertDebug(msg:String):Void
	{
		trace('[KB Alerts] ' + msg);
		if(kbDebugText == null)
		{
			kbDebugText = new FlxText(10, 10, FlxG.width - 20, '', 16);
			kbDebugText.color = FlxColor.YELLOW;
			kbDebugText.scrollFactor.set();
			add(kbDebugText);
		}
		kbDebugText.text = msg;
		kbDebugText.visible = true;
		new FlxTimer().start(6, function(tmr:FlxTimer) {
			if(kbDebugText != null) kbDebugText.visible = false;
		});
	}

	//Busca el atlas en images/, en las subcarpetas donde suelen estar las imagenes de hazard y, si no esta ahi, en cualquier subcarpeta de images
	function findAlertAtlas(names:Array<String>):Null<String>
	{
		var cacheKey:String = names.join('|');
		if(kbAtlasCache.exists(cacheKey))
		{
			var cached:String = kbAtlasCache.get(cacheKey);
			return cached == '' ? null : cached;
		}

		var folders:Array<String> = ['hazard/qt-port/godination/', '', 'hazard/', 'hazard/godination/', 'hazard/qt-port/', 'hazard/inhuman-port/', 'godination/'];
		for(name in names)
		{
			for(f in folders)
			{
				if(Paths.image(f + name) != null)
				{
					kbAtlasCache.set(cacheKey, f + name);
					return f + name;
				}
			}
		}

		#if sys
		var roots:Array<String> = [];
		if(Paths.currentModDirectory != null && Paths.currentModDirectory != '') roots.push('mods/' + Paths.currentModDirectory + '/images');
		roots.push('mods/images');
		roots.push('assets/images');
		roots.push('assets/shared/images');
		for(name in names)
		{
			for(root in roots)
			{
				var found:Null<String> = scanForAtlas(root, '', name.toLowerCase(), 0);
				if(found != null)
				{
					kbAtlasCache.set(cacheKey, found);
					return found;
				}
			}
		}
		#end

		kbAtlasCache.set(cacheKey, '');
		return null;
	}

	#if sys
	function scanForAtlas(root:String, sub:String, lowerName:String, depth:Int):Null<String>
	{
		if(depth > 6) return null;
		var dir:String = sub == '' ? root : root + '/' + sub;
		if(!sys.FileSystem.exists(dir) || !sys.FileSystem.isDirectory(dir)) return null;
		var entries:Array<String> = [];
		try { entries = sys.FileSystem.readDirectory(dir); } catch(e:Dynamic) { return null; }

		for(entry in entries)
		{
			var path:String = dir + '/' + entry;
			if(sys.FileSystem.isDirectory(path))
			{
				var r:Null<String> = scanForAtlas(root, sub == '' ? entry : sub + '/' + entry, lowerName, depth + 1);
				if(r != null) return r;
			}
			else if(entry.toLowerCase() == lowerName + '.png')
			{
				var baseName:String = entry.substr(0, entry.length - 4);
				if(sys.FileSystem.exists(dir + '/' + baseName + '.xml'))
					return (sub == '' ? '' : sub + '/') + baseName;
			}
		}
		return null;
	}
	#end

	//Coloca el sprite para que el dibujo de la alerta (no el cuadro vacio de alrededor) quede centrado en (centerX, centerY)
	function centerAlertIcon(spr:FlxSprite, centerX:Float, centerY:Float):Void
	{
		if(spr == null || spr.frame == null) return;
		var fr = spr.frame;
		spr.origin.set(fr.sourceSize.x / 2, fr.sourceSize.y / 2);
		spr.offset.set(0, 0);
		var iconCX:Float = fr.offset.x + fr.frame.width / 2;
		var iconCY:Float = fr.offset.y + fr.frame.height / 2;
		spr.x = centerX - spr.origin.x - (iconCX - spr.origin.x) * spr.scale.x;
		spr.y = centerY - spr.origin.y - (iconCY - spr.origin.y) * spr.scale.y;
	}

	function kbATTACK_ALERT(alertType:Int = 1):Void
	{
		var soundName:String = 'hazard/alert';
		var vignetteAlpha:Float = 0.49;
		var animName:String = 'alert';

		switch(alertType)
		{
			case 2:
				soundName = 'hazard/alertDouble';
				vignetteAlpha = 0.55;
				animName = 'alertDOUBLE';
			case 3:
				soundName = 'hazard/alertTriple';
				vignetteAlpha = 0.5875;
				animName = 'alertTRIPLE';
			case 4:
				soundName = 'hazard/alertQuadruple';
				vignetteAlpha = 0.6;
				animName = 'alertQUAD';
			case 5:
				soundName = 'hazard/alertQuintuple';
				vignetteAlpha = 0.6;
				animName = 'alertQUINT';
			case 6:
				soundName = 'hazard/alertSextuple';
				vignetteAlpha = 0.6;
				animName = 'alertSEXT';
			case 7:
				soundName = 'hazard/alertSeptuple';
				vignetteAlpha = 0.6;
				animName = 'alertSEPT';
			case 8:
				soundName = 'hazard/alertOctavuple';
				vignetteAlpha = 0.6;
				animName = 'alertOCTA';
			case 9:
				soundName = 'hazard/alertNovetuple';
				vignetteAlpha = 0.6;
				animName = 'alertNOVE';
			case 10:
				soundName = 'hazard/alertDecetuple';
				vignetteAlpha = 0.6;
				animName = 'alertDECE';
			case 11:
				soundName = 'hazard/alertUndecetuple';
				vignetteAlpha = 0.6;
				animName = 'alertUNDECE';
		}

		FlxG.sound.play(Paths.sound(soundName), PlayState.alertVolume);

		if(ClientPrefs.noteOffset <= 0) {
			showAlert(vignetteAlpha, animName);
		} else {
			new FlxTimer().start(ClientPrefs.noteOffset / 1000, function(tmr:FlxTimer) {
				showAlert(vignetteAlpha, animName);
			});
		}
	}

	function showAlert(newAlpha:Float, animationToPlay:String):Void
	{
		if(!qtAlertAdded)
		{
			add(kb_attack_alert);
			qtAlertAdded = true;
		}

		if(ClientPrefs.flashing && hazardOverlayShit != null && !PlayState.alertOverhaul)
			hazardOverlayShit.alpha = newAlpha;

		kb_attack_alert.animation.play(animationToPlay);
		kb_attack_alert.visible = !PlayState.invisibleAlerts;
		//KB_Alert siempre centrada en la pantalla (en vez de los offsets a mano por cada alerta)
		centerAlertIcon(kb_attack_alert, kbAlertCenterX, kbAlertCenterY);
	}

	override function destroy() {
		FlxG.sound.music.stop();
		vocals.stop();
		vocals.destroy();

		if(!ClientPrefs.controllerMode)
		{
			FlxG.stage.removeEventListener(KeyboardEvent.KEY_DOWN, onKeyPress);
			FlxG.stage.removeEventListener(KeyboardEvent.KEY_UP, onKeyRelease);
		}
		super.destroy();
	}
}

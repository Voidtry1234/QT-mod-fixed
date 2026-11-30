package;

import Controls.Control;
import flixel.FlxG;
import flixel.FlxSprite;
import flixel.FlxSubState;
import flixel.addons.transition.FlxTransitionableState;
import flixel.group.FlxGroup.FlxTypedGroup;
import flixel.input.keyboard.FlxKey;
import flixel.system.FlxSound;
import flixel.text.FlxText;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;
import flixel.util.FlxColor;
import flixel.util.FlxStringUtil;
import flixel.FlxCamera;
import Song.SwagSong;

class PauseSubState extends MusicBeatSubstate
{
	var grpMenuShit:FlxTypedGroup<Alphabet>;

	var menuItems:Array<String> = [];
	var menuItemsOG:Array<String> = ['Resume', 'Restart Song', 'Change Difficulty', 'Options', 'KB Song Menu', 'Exit to menu'];
	var difficultyChoices = [];
	var curSelected:Int = 0;

	var pauseMusic:FlxSound;
	var practiceText:FlxText;

	//Skip Time (charting mode), like Psych Engine 0.7.3 / 1.0.4
	var skipTimeText:FlxText;
	var skipTimeTracker:Alphabet;
	var curTime:Float = Math.max(0, Conductor.songPosition);
	var holdTime:Float = 0;

	//KB Song Menu (same options as the one in freeplay, but they apply right away)
	var kbMenuOpen:Bool = false;
	var kbHitOptions:Array<Int> = [0, 3, 4, 5, 8, 10];
	var kbHoldTime:Float = 0;
	var kbRepeatTimer:Float = 0;
	//var botplayText:FlxText;

	public function new(x:Float, y:Float)
	{
		super();
		//HOLY FUCKING SHIT IM SO LAZY THIS IS FUCKED UP JESUS CHRIST WHAT THE ACTUAL FUCK IS WRONG WITH ME
		if(CoolUtil.difficulties.length < 2 || PlayState.SONG.song.toLowerCase() == 'termination' || PlayState.SONG.song.toLowerCase() == 'cessation' || PlayState.SONG.song.toLowerCase() == 'interlope') menuItemsOG.remove('Change Difficulty'); //No need to change difficulty if there is only one!

		if(PlayState.chartingMode)
		{
			var num:Int = 0;
			if(!PlayState.instance.startingSong)
			{
				num = 1;
				menuItemsOG.insert(2, 'Skip Time');
			}
			menuItemsOG.insert(2 + num, 'Toggle Practice Mode');
			menuItemsOG.insert(3 + num, 'Toggle Botplay');
		}
		menuItems = menuItemsOG;

		for (i in 0...CoolUtil.difficulties.length) {
			var diff:String = '' + CoolUtil.difficulties[i];
			difficultyChoices.push(diff);
		}
		difficultyChoices.push('BACK');

		pauseMusic = new FlxSound().loadEmbedded(Paths.music('breakfast'), true, true);
		pauseMusic.volume = 0;
		pauseMusic.play(false, FlxG.random.int(0, Std.int(pauseMusic.length / 2)));

		FlxG.sound.list.add(pauseMusic);

		var bg:FlxSprite = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, FlxColor.BLACK);
		bg.alpha = 0;
		bg.scrollFactor.set();
		add(bg);

		var levelInfo:FlxText = new FlxText(20, 15, 0, "", 32);
		levelInfo.text += PlayState.SONG.song;
		levelInfo.scrollFactor.set();
		levelInfo.setFormat(Paths.font("vcr.ttf"), 32);
		levelInfo.updateHitbox();
		add(levelInfo);

		var levelDifficulty:FlxText = new FlxText(20, 15 + 32, 0, "", 32);
		levelDifficulty.text += CoolUtil.difficultyString();
		levelDifficulty.scrollFactor.set();
		levelDifficulty.setFormat(Paths.font('vcr.ttf'), 32);
		levelDifficulty.updateHitbox();
		add(levelDifficulty);

		var blueballedTxt:FlxText = new FlxText(20, 15 + 64, 0, "", 32);
		blueballedTxt.text = "Blueballed: " + PlayState.deathCounter;
		blueballedTxt.scrollFactor.set();
		blueballedTxt.setFormat(Paths.font('vcr.ttf'), 32);
		blueballedTxt.updateHitbox();
		add(blueballedTxt);

		practiceText = new FlxText(20, 15 + 101, 0, "PRACTICE MODE", 32);
		practiceText.scrollFactor.set();
		practiceText.setFormat(Paths.font('vcr.ttf'), 32);
		practiceText.x = FlxG.width - (practiceText.width + 20);
		practiceText.updateHitbox();
		practiceText.visible = PlayState.instance.practiceMode;
		add(practiceText);

		var chartingText:FlxText = new FlxText(20, 15 + 101, 0, "CHARTING MODE", 32);
		chartingText.scrollFactor.set();
		chartingText.setFormat(Paths.font('vcr.ttf'), 32);
		chartingText.x = FlxG.width - (chartingText.width + 20);
		chartingText.y = FlxG.height - (chartingText.height + 20);
		chartingText.updateHitbox();
		chartingText.visible = PlayState.chartingMode;
		add(chartingText);

		blueballedTxt.alpha = 0;
		levelDifficulty.alpha = 0;
		levelInfo.alpha = 0;

		levelInfo.x = FlxG.width - (levelInfo.width + 20);
		levelDifficulty.x = FlxG.width - (levelDifficulty.width + 20);
		blueballedTxt.x = FlxG.width - (blueballedTxt.width + 20);

		FlxTween.tween(bg, {alpha: 0.6}, 0.4, {ease: FlxEase.quartInOut});
		FlxTween.tween(levelInfo, {alpha: 1, y: 20}, 0.4, {ease: FlxEase.quartInOut, startDelay: 0.3});
		FlxTween.tween(levelDifficulty, {alpha: 1, y: levelDifficulty.y + 5}, 0.4, {ease: FlxEase.quartInOut, startDelay: 0.5});
		FlxTween.tween(blueballedTxt, {alpha: 1, y: blueballedTxt.y + 5}, 0.4, {ease: FlxEase.quartInOut, startDelay: 0.7});

		grpMenuShit = new FlxTypedGroup<Alphabet>();
		add(grpMenuShit);

		for (i in 0...menuItems.length)
		{
			var songText:Alphabet = new Alphabet(0, (70 * i) + 30, menuItems[i], true, false);
			songText.isMenuItem = true;
			songText.targetY = i;
			grpMenuShit.add(songText);

			if(menuItems[i] == 'Skip Time')
			{
				skipTimeText = new FlxText(0, 0, 0, '', 64);
				skipTimeText.setFormat(Paths.font("vcr.ttf"), 64, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
				skipTimeText.scrollFactor.set();
				skipTimeText.borderSize = 2;
				skipTimeTracker = songText;
				add(skipTimeText);

				updateSkipTextStuff();
				updateSkipTimeText();
			}
		}

		changeSelection();

		cameras = [FlxG.cameras.list[FlxG.cameras.list.length - 1]];
	}

	override function update(elapsed:Float)
	{
		if (pauseMusic.volume < 0.5)
			pauseMusic.volume += 0.01 * elapsed;

		super.update(elapsed);
		updateSkipTextStuff();

		var upP = controls.UI_UP_P;
		var downP = controls.UI_DOWN_P;
		var accepted = controls.ACCEPT;

		if (upP)
		{
			changeSelection(-1);
		}
		if (downP)
		{
			changeSelection(1);
		}

		if(kbMenuOpen && menuItems[curSelected] != 'BACK')
		{
			if (controls.UI_LEFT_P) { kbChange(-1); kbHoldTime = 0; kbRepeatTimer = 0; }
			else if (controls.UI_RIGHT_P) { kbChange(1); kbHoldTime = 0; kbRepeatTimer = 0; }
			else if (controls.UI_LEFT || controls.UI_RIGHT)
			{
				//Holding only repeats the volumes (index 1 and 2)
				kbHoldTime += elapsed;
				if(kbHoldTime > 0.5 && (curSelected == 1 || curSelected == 2))
				{
					kbRepeatTimer += elapsed;
					if(kbRepeatTimer >= 0.06)
					{
						kbRepeatTimer = 0;
						kbChange(controls.UI_LEFT ? -1 : 1);
					}
				}
			}
		}

		if(menuItems[curSelected] == 'Skip Time')
		{
			if (controls.UI_LEFT_P)
			{
				FlxG.sound.play(Paths.sound('scrollMenu'), 0.4);
				curTime -= 1000;
				holdTime = 0;
			}
			if (controls.UI_RIGHT_P)
			{
				FlxG.sound.play(Paths.sound('scrollMenu'), 0.4);
				curTime += 1000;
				holdTime = 0;
			}

			if(controls.UI_LEFT || controls.UI_RIGHT)
			{
				holdTime += elapsed;
				if(holdTime > 0.5)
				{
					curTime += 45000 * elapsed * (controls.UI_LEFT ? -1 : 1);
				}

				if(curTime >= FlxG.sound.music.length) curTime -= FlxG.sound.music.length;
				else if(curTime < 0) curTime += FlxG.sound.music.length;
				updateSkipTimeText();
			}
		}

		if (accepted)
		{
			var daSelected:String = menuItems[curSelected];
			if(kbMenuOpen && daSelected != 'BACK')
			{
				//Accept toggles the checkboxes and cycles the Hit Limit. Volumes use left / right
				if(curSelected != 1 && curSelected != 2) kbChange(1);
				return;
			}
			if(daSelected != 'BACK' && difficultyChoices.contains(daSelected)) {
				var name:String = PlayState.SONG.song.toLowerCase();
				var poop = Highscore.formatSong(name, curSelected);
				PlayState.SONG = Song.loadFromJson(poop, name);
				PlayState.storyDifficulty = curSelected;
				MusicBeatState.resetState();
				FlxG.sound.music.volume = 0;
				PlayState.changedDifficulty = true;
				PlayState.chartingMode = false;
				return;
			}

			switch (daSelected)
			{
				case "Resume":
					close();
				case 'Change Difficulty':
					menuItems = difficultyChoices;
					regenMenu();
				case 'Skip Time':
					if(curTime < Conductor.songPosition)
					{
						PlayState.startOnTime = curTime;
						restartSong(true);
					}
					else
					{
						if (curTime != Conductor.songPosition)
						{
							PlayState.instance.clearNotesBefore(curTime);
							PlayState.instance.setSongTime(curTime);
						}
						close();
					}
				case 'KB Song Menu':
					kbMenuOpen = true;
					menuItems = kbItemsList();
					regenMenu();
				case 'Options':
					PlayState.instance.paused = true; // For lua
					FlxG.sound.music.volume = 0;
					PlayState.instance.vocals.volume = 0;
					options.OptionsState.onPlayState = true;
					MusicBeatState.switchState(new options.OptionsState());
				case 'Toggle Practice Mode':
					PlayState.instance.practiceMode = !PlayState.instance.practiceMode;
					PlayState.changedDifficulty = true;
					practiceText.visible = PlayState.instance.practiceMode;
				case "Restart Song":
					restartSong();
				case 'Toggle Botplay':
					PlayState.instance.cpuControlled = !PlayState.instance.cpuControlled;
					PlayState.changedDifficulty = true;
					PlayState.instance.botplayTxt.visible = PlayState.instance.cpuControlled;
					PlayState.instance.botplayTxt.alpha = 1;
					PlayState.instance.botplaySine = 0;
				case "Exit to menu":
					PlayState.startOnTime = 0;
					PlayState.deathCounter = 0;
					PlayState.seenCutscene = false;
					PlayState.THISISFUCKINGDISGUSTINGPLEASESAVEME = false;
					if(PlayState.isStoryMode) {
						MusicBeatState.switchState(new StoryMenuState());
					} else {
						MusicBeatState.switchState(new FreeplayState());
					}
					FlxG.sound.playMusic(Paths.music('freakyMenu'));
					PlayState.changedDifficulty = false;
					PlayState.chartingMode = false;

				case 'BACK':
					kbMenuOpen = false;
					menuItems = menuItemsOG;
					regenMenu();
			}
		}
	}

	public static function restartSong(noTrans:Bool = false)
	{
		PlayState.instance.paused = true; // For lua
		FlxG.sound.music.volume = 0;
		PlayState.instance.vocals.volume = 0;

		if(noTrans)
		{
			FlxTransitionableState.skipNextTransOut = true;
			FlxG.resetState();
		}
		else
		{
			MusicBeatState.resetState();
		}
	}

	override function destroy()
	{
		pauseMusic.destroy();

		super.destroy();
	}

	function changeSelection(change:Int = 0, playSound:Bool = true):Void
	{
		curSelected += change;

		if(playSound) FlxG.sound.play(Paths.sound('scrollMenu'), 0.4);

		if (curSelected < 0)
			curSelected = menuItems.length - 1;
		if (curSelected >= menuItems.length)
			curSelected = 0;

		var bullShit:Int = 0;

		for (item in grpMenuShit.members)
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
	}

	function regenMenu(keepSelection:Bool = false):Void {
		skipTimeTracker = null;
		for (i in 0...grpMenuShit.members.length) {
			this.grpMenuShit.remove(this.grpMenuShit.members[0], true);
		}
		for (i in 0...menuItems.length) {
			var item = new Alphabet(0, 70 * i + 30, menuItems[i], true, false);
			item.isMenuItem = true;
			item.targetY = i;
			grpMenuShit.add(item);

			if(menuItems[i] == 'Skip Time')
				skipTimeTracker = item;
		}
		if(!keepSelection) curSelected = 0;
		changeSelection(0, !keepSelection);
		updateSkipTextStuff();
	}

	//---------- KB Song Menu ----------
	function kbOnOff(value:Bool):String return value ? 'ON' : 'OFF';

	function kbItemsList():Array<String>
	{
		return [
			'Hit Limit: ' + PlayState.sawMaxHits,
			'Saw Volume: ' + Math.round(PlayState.sawVolume * 100) + '%',
			'Alert Volume: ' + Math.round(PlayState.alertVolume * 100) + '%',
			'Invisible Alerts: ' + kbOnOff(PlayState.invisibleAlerts),
			'Alert Overhaul: ' + kbOnOff(PlayState.alertOverhaul),
			'Invisible Saws: ' + kbOnOff(PlayState.invisibleSaws),
			'Disable Saws: ' + kbOnOff(PlayState.disableSaws),
			'BACK'
		];
	}

	function kbChange(dir:Int):Void
	{
		switch(curSelected)
		{
			case 0:
				var idx:Int = kbHitOptions.indexOf(PlayState.sawMaxHits);
				if(idx < 0) idx = 2;
				idx += dir;
				if(idx < 0) idx = kbHitOptions.length - 1;
				if(idx >= kbHitOptions.length) idx = 0;
				PlayState.sawMaxHits = kbHitOptions[idx];
			case 1:
				PlayState.sawVolume = Math.max(0, Math.min(100, Math.round(PlayState.sawVolume * 100) + dir * 5)) / 100;
			case 2:
				PlayState.alertVolume = Math.max(0, Math.min(100, Math.round(PlayState.alertVolume * 100) + dir * 5)) / 100;
			case 3:
				PlayState.invisibleAlerts = !PlayState.invisibleAlerts;
			case 4:
				PlayState.alertOverhaul = !PlayState.alertOverhaul;
			case 5:
				PlayState.invisibleSaws = !PlayState.invisibleSaws;
			case 6:
				PlayState.disableSaws = !PlayState.disableSaws;
		}

		PlayState.saveKBSettings();
		PlayState.instance.refreshKBVisibility();

		FlxG.sound.play(Paths.sound('scrollMenu'), 0.4);
		menuItems = kbItemsList();
		regenMenu(true);
	}

	function updateSkipTextStuff():Void
	{
		if(skipTimeText == null) return;
		if(skipTimeTracker == null)
		{
			skipTimeText.visible = false;
			return;
		}

		skipTimeText.x = skipTimeTracker.x + skipTimeTracker.width + 60;
		skipTimeText.y = skipTimeTracker.y;
		skipTimeText.visible = (skipTimeTracker.alpha >= 1);
	}

	function updateSkipTimeText():Void
	{
		skipTimeText.text = FlxStringUtil.formatTime(Math.max(0, Math.floor(curTime / 1000)), false) + ' / ' + FlxStringUtil.formatTime(Math.max(0, Math.floor(FlxG.sound.music.length / 1000)), false);
	}
}

package;

import flixel.FlxG;
import flixel.FlxGame;
import flixel.FlxState;
import flixel.tweens.FlxTween;
import flixel.util.FlxTimer;
import haxe.CallStack;
import lime.app.Application;
import openfl.Lib;
import openfl.events.Event;
import openfl.events.UncaughtErrorEvent;
import openfl.text.TextField;
import openfl.text.TextFieldAutoSize;
import openfl.text.TextFormat;
#if sys
import sys.FileSystem;
import sys.io.File;
#end

/**
 * Catches exceptions thrown while the game is running, writes a log, throws away the state that failed
 * and puts the player back on the main menu instead of closing the game.
 *
 * Escalation if crashes keep happening within WINDOW_SECONDS:
 *   1st crash  -> clean up + go to the menu
 *   2nd crash  -> abandon the broken state (its destroy() probably throws too) + go to the menu
 *   3rd crash  -> FlxG.resetGame()
 *   4th crash  -> give up: show the error and close like a normal crash
 *
 * Limits: only Haxe exceptions on the main thread are caught. Native crashes (access violations,
 * GPU driver errors, real out-of-memory, stack overflow) and exceptions in other threads still close the game.
 */
class CrashRecovery
{
	public static var enabled:Bool = true;

	static inline var WINDOW_SECONDS:Float = 10;
	static var recent:Array<Float> = [];

	// Optional: also catch exceptions that happen outside update/draw (input events, timers, etc.).
	// Needs the haxedef "openfl-enable-handle-error". If your Main.hx already registers an UNCAUGHT_ERROR
	// listener (Psych's onCrash), remove it, otherwise both will run.
	public static function install():Void
	{
		Lib.current.loaderInfo.uncaughtErrorEvents.addEventListener(UncaughtErrorEvent.UNCAUGHT_ERROR, onUncaught);
	}

	static function onUncaught(ev:UncaughtErrorEvent):Void
	{
		ev.preventDefault();
		ev.stopImmediatePropagation();
		handle(ev.error, 'event');
	}

	// Leave the song for the main menu on purpose (used by the memory guard, there is no exception to catch).
	public static function bail(reason:String):Void
	{
		handle(reason, 'memory guard');
	}

	// Call this from inside a catch block, before anything else, so the exception stack is still available.
	public static function handle(e:Dynamic, where:String):Void
	{
		var stack:String = CallStack.toString(CallStack.exceptionStack());
		var errorText:String = Std.string(e);

		writeLog(errorText, where, stack);

		var now:Float = haxe.Timer.stamp();
		recent.push(now);
		while (recent.length > 0 && now - recent[0] > WINDOW_SECONDS)
			recent.shift();

		var count:Int = recent.length;
		if (!enabled || count > 3)
		{
			fatal(errorText, stack);
			return;
		}

		try
		{
			if (count == 3)
			{
				FlxG.resetGame();
			}
			else
			{
				if (count == 2)
					abandonCurrentState();
				leaveBrokenState();
			}
		}
		catch (err:Dynamic)
		{
			fatal(errorText + '\n(recovery failed: ' + Std.string(err) + ')', stack);
			return;
		}

		showNotice('El juego se recuperó de un error (' + where + '):\n' + errorText + '\nLog guardado en la carpeta crash/');
	}

	// Phase 1: everything that is safe to do right now, while the broken state is still the active one.
	// Graphics and the PlayState reference are cleaned in phase 2, once the menu exists, because the old state
	// can still be drawn once more before the switch happens.
	static function leaveBrokenState():Void
	{
		safe(function() if (FlxG.sound.music != null) FlxG.sound.music.stop());
		safe(function() for (s in FlxG.sound.list.members) if (s != null) s.stop()); // vocals and sfx of the song
		safe(function() FlxTween.globalManager.clear());
		safe(function() FlxTimer.globalManager.clear());
		safe(function() FlxG.timeScale = 1);
		safe(function() FlxG.game.setFilters([]));

		FlxG.signals.postStateSwitch.addOnce(afterSwitch);
		FlxG.switchState(new MainMenuState());
	}

	// Phase 2: the menu is up, now throw away what belonged to the state that crashed.
	static function afterSwitch():Void
	{
		safe(function() PlayState.instance = null);
		safe(function() Paths.allowForcedGC = true);
		safe(function() Paths.clearStoredMemory());
		safe(function() Paths.clearUnusedMemory());
		#if cpp
		safe(function() cpp.vm.Gc.run(true));
		#end
		safe(function()
		{
			if (FlxG.sound.music == null || !FlxG.sound.music.playing)
				FlxG.sound.playMusic(Paths.music('freakyMenu'));
		});
	}

	// If the broken state cannot even be destroyed, replace it with an empty one so the switch can go through.
	static function abandonCurrentState():Void
	{
		@:privateAccess
		FlxG.game._state = new FlxState();
	}

	static function safe(f:Void->Void):Void
	{
		try
		{
			f();
		}
		catch (err:Dynamic)
		{
			trace('crash cleanup step failed: ' + Std.string(err));
		}
	}

	static function writeLog(errorText:String, where:String, stack:String):Void
	{
		#if sys
		try
		{
			if (!FileSystem.exists('crash'))
				FileSystem.createDirectory('crash');

			var stateName:String = 'unknown';
			try
			{
				stateName = Type.getClassName(Type.getClass(FlxG.state));
			}
			catch (_:Dynamic) {}

			var songName:String = 'none';
			try
			{
				if (PlayState.SONG != null)
					songName = PlayState.SONG.song;
			}
			catch (_:Dynamic) {}

			var heap:String = '?';
			#if cpp
			heap = Std.string(Math.round(cpp.vm.Gc.memInfo64(cpp.vm.Gc.MEM_INFO_USAGE) / 1048576)) + ' MB';
			#end

			var stamp:String = DateTools.format(Date.now(), '%Y-%m-%d_%H-%M-%S');
			var text:String = 'Time: ' + stamp + '\n'
				+ 'Where: ' + where + '\n'
				+ 'State: ' + stateName + '\n'
				+ 'Song: ' + songName + '\n'
				+ 'Haxe heap: ' + heap + '\n'
				+ 'Error: ' + errorText + '\n\n'
				+ stack + '\n';

			File.saveContent('crash/crash_' + stamp + '.txt', text);
		}
		catch (_:Dynamic) {}
		#end
	}

	static function fatal(errorText:String, stack:String):Void
	{
		try
		{
			Application.current.window.alert(errorText + '\n\n' + stack, 'Uncaught Error');
		}
		catch (_:Dynamic) {}
		#if sys
		Sys.exit(1);
		#end
	}

	static function showNotice(text:String):Void
	{
		var stage = Lib.current.stage;
		if (stage == null)
			return;

		var tf:TextField = new TextField();
		tf.defaultTextFormat = new TextFormat('_sans', 14, 0xFFFFFF);
		tf.background = true;
		tf.backgroundColor = 0x000000;
		tf.selectable = false;
		tf.mouseEnabled = false;
		tf.multiline = true;
		tf.wordWrap = true;
		tf.autoSize = TextFieldAutoSize.LEFT;
		tf.width = stage.stageWidth;
		tf.text = text;
		stage.addChild(tf);

		var born:Int = Lib.getTimer();
		var onFrame:Event->Void = null;
		onFrame = function(_:Event)
		{
			if (Lib.getTimer() - born > 8000)
			{
				stage.removeEventListener(Event.ENTER_FRAME, onFrame);
				if (tf.parent != null)
					tf.parent.removeChild(tf);
			}
		};
		stage.addEventListener(Event.ENTER_FRAME, onFrame);
	}
}

// Drop-in replacement for FlxGame. It inherits the parent constructor, so the arguments in Main.hx stay the same.
class SafeGame extends FlxGame
{
	override function update():Void
	{
		try
		{
			super.update();
		}
		catch (e:Dynamic)
		{
			CrashRecovery.handle(e, 'update');
		}
	}

	override function draw():Void
	{
		try
		{
			super.draw();
		}
		catch (e:Dynamic)
		{
			CrashRecovery.handle(e, 'draw');
		}
	}
}

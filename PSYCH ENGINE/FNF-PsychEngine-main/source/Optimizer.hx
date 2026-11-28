package;

import openfl.system.System;

/**
 * Smart memory optimizer for long songs.
 *
 * - Watches how much memory has grown since the last cleanup.
 * - Runs the garbage collector at a "quiet moment" (no notes on screen), so the
 *   small pause is not felt in the middle of a busy section.
 * - Forces it only if memory grows a lot and no quiet moment shows up.
 * - Prints a warning to the log if memory keeps rising after each cleanup (leak).
 *
 * It never touches visuals, assets or gameplay. Call Optimizer.update(elapsed)
 * once per frame from PlayState.update.
 */
class Optimizer
{
	public static var enabled:Bool = true;

	static inline var CHECK_INTERVAL:Float = 5;    // seconds between memory checks
	static inline var SOFT_GROWTH_MB:Float = 150;  // growth that asks for a cleanup at a quiet moment
	static inline var HARD_GROWTH_MB:Float = 450;  // growth that forces a cleanup anyway
	static inline var MIN_GC_GAP:Float = 20;       // never clean more often than this (seconds)
	static inline var QUIET_TIME:Float = 1;        // seconds without notes to count as a quiet moment
	static inline var LEAK_WARN_MB:Float = 60;     // baseline rise per cleanup that looks like a leak

	static var lastInstance:PlayState = null;
	static var checkTimer:Float = 0;
	static var sinceLastGC:Float = 0;
	static var quietTimer:Float = 0;
	static var baselineMB:Float = 0;
	static var cleanups:Int = 0;

	static inline function memoryMB():Float
	{
		return System.totalMemory / 1048576;
	}

	static function reset():Void
	{
		checkTimer = 0;
		sinceLastGC = 0;
		quietTimer = 0;
		cleanups = 0;
		baselineMB = memoryMB();
	}

	public static function update(elapsed:Float):Void
	{
		if (!enabled) return;

		var game:PlayState = PlayState.instance;
		if (game == null || game.notes == null) return;

		// New song (new PlayState): start measuring from scratch
		if (game != lastInstance)
		{
			lastInstance = game;
			reset();
			return;
		}

		sinceLastGC += elapsed;

		// Count how long there have been no notes on screen
		if (game.notes.length == 0) quietTimer += elapsed;
		else quietTimer = 0;

		checkTimer += elapsed;
		if (checkTimer < CHECK_INTERVAL) return;
		checkTimer = 0;

		if (sinceLastGC < MIN_GC_GAP) return;

		var growth:Float = memoryMB() - baselineMB;
		var quiet:Bool = quietTimer >= QUIET_TIME;

		if (growth >= HARD_GROWTH_MB || (growth >= SOFT_GROWTH_MB && quiet))
			cleanup(growth);
	}

	static function cleanup(growth:Float):Void
	{
		var before:Float = memoryMB();
		System.gc();
		var after:Float = memoryMB();

		cleanups++;
		sinceLastGC = 0;

		// If the memory floor keeps going up after cleaning, something is not being released
		if (after - baselineMB > LEAK_WARN_MB)
			trace('[Optimizer] Possible leak: memory after cleanup rose ' + Math.round(after - baselineMB) + ' MB over the starting level');

		trace('[Optimizer] Cleanup #' + cleanups + ': ' + Math.round(before) + ' MB -> ' + Math.round(after) + ' MB (grew ' + Math.round(growth) + ' MB)');

		// Measure the next growth from the new floor, not from the old one
		baselineMB = after;
	}
}

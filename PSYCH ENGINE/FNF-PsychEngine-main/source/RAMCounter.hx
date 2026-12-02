package;

import openfl.text.TextField;
import openfl.text.TextFormat;
import openfl.events.Event;
import openfl.system.System;

/**
 * Contador de RAM en pantalla (se activa en Options > Graphics > Show RAM Usage).
 * Muestra la memoria del heap de Haxe: NO incluye texturas ni audio nativo,
 * así que marcará menos que el Administrador de tareas.
 */
class RAMCounter extends TextField
{
	var peak:Float = 0;
	var elapsedMs:Float = 0;
	var lastTime:Int = 0;

	public function new(x:Float = 10, y:Float = 22, color:Int = 0xFFFFFF)
	{
		super();
		this.x = x;
		this.y = y;
		selectable = false;
		mouseEnabled = false;
		defaultTextFormat = new TextFormat("_sans", 12, color);
		width = 300;
		height = 20;
		text = "RAM: ...";
		lastTime = openfl.Lib.getTimer();
		addEventListener(Event.ENTER_FRAME, onEnterFrame);
	}

	function onEnterFrame(_:Event):Void
	{
		if(!visible) return;
		var now:Int = openfl.Lib.getTimer();
		elapsedMs += now - lastTime;
		lastTime = now;
		if(elapsedMs < 500) return;
		elapsedMs = 0;

		var mb:Float = System.totalMemory / 1048576;
		if(mb > peak) peak = mb;
		text = "RAM: " + fmt(mb) + " / pico " + fmt(peak);
	}

	static function fmt(mb:Float):String
	{
		if(mb >= 1024) return (Math.round(mb / 1024 * 100) / 100) + " GB";
		return Math.round(mb) + " MB";
	}
}

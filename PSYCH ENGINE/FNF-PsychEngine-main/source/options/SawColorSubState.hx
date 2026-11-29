package options;

import flixel.FlxG;
import flixel.FlxSprite;
import flixel.text.FlxText;
import flixel.util.FlxColor;

//Ajustes > Gameplay > Saw Colors (por ahora vacio, se completa despues)
class SawColorSubState extends MusicBeatSubstate
{
	public function new()
	{
		super();

		var bg:FlxSprite = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, FlxColor.BLACK, true);
		bg.alpha = 0.9;
		bg.scrollFactor.set();
		add(bg);

		var bar:FlxSprite = new FlxSprite(0, 0).makeGraphic(FlxG.width, 6, 0xFFB44DFF, true);
		bar.scrollFactor.set();
		add(bar);

		var title:FlxText = new FlxText(110, 50, 0, "SAW COLORS", 48);
		title.setFormat(Paths.font("vcr.ttf"), 48, FlxColor.WHITE, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		title.scrollFactor.set();
		add(title);

		var info:FlxText = new FlxText(0, 320, FlxG.width, "Proximamente...", 40);
		info.setFormat(Paths.font("vcr.ttf"), 40, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		info.scrollFactor.set();
		add(info);

		var hint:FlxText = new FlxText(110, FlxG.height - 40, 0, "ESC: volver", 18);
		hint.setFormat(Paths.font("vcr.ttf"), 18, FlxColor.WHITE, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		hint.alpha = 0.6;
		hint.scrollFactor.set();
		add(hint);
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		if(controls.BACK)
		{
			FlxG.sound.play(Paths.sound('cancelMenu'), 0.6);
			close();
		}
	}
}

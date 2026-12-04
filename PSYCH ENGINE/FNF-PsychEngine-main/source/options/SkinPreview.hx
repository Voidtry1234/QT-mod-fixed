package options;

import flixel.FlxG;
import flixel.FlxSprite;
import flixel.graphics.frames.FlxAtlasFrames;
import flixel.group.FlxGroup;
import flixel.group.FlxGroup.FlxTypedGroup;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;
import flixel.util.FlxColor;
import SkinFolders.SkinSplash;

// Vista previa estilo Psych 0.7.3 (las flechas bajan desde arriba), sujetadas por las pincers.
class SkinPreview extends FlxGroup
{
	// Ajustes de la animación
	static inline var OUT_TIME:Float = 0.28;
	static inline var IN_TIME:Float = 0.40;
	static inline var SCALE:Float = 0.6;
	static inline var HIDDEN:Float = -340;
	// punto de agarre dentro de pincer-close.png (522x293)
	static inline var GRIP_X:Float = 425;
	static inline var GRIP_Y:Float = 142;

	// orden: left, down, up, right (mismas posiciones que la 0.7.3)
	var gripX:Array<Float> = [426, 566, 706, 846];
	var gripY:Float = 146;
	var pulls:Array<Float> = [0, 0, 0, 0];
	var slide:Float = HIDDEN;
	var shown:Bool = false;

	var arrows:Array<FlxSprite> = [];
	var pincers:Array<FlxSprite> = [];
	var arms:Array<FlxSprite> = []; // alargan el brazo de left y right hasta el borde
	var splashes:FlxTypedGroup<SkinSplash>;
	var tweens:Array<FlxTween> = [null, null, null, null];
	var slideTween:FlxTween;

	public function new()
	{
		super();
		for (i in 0...4)
		{
			var arrow:FlxSprite = new FlxSprite();
			arrows.push(arrow);
			add(arrow);
			loadArrow(i);
		}
		for (i in 0...2)
		{
			var arm:FlxSprite = new FlxSprite().makeGraphic(FlxG.width, 18, FlxColor.BLACK);
			flixel.util.FlxSpriteUtil.drawRect(arm, 0, 4, FlxG.width, 10, 0xFF808080);
			arms.push(arm);
			add(arm);
		}
		var angles:Array<Float> = [0, 90, 90, 180]; // left desde la izquierda, down/up desde arriba, right desde la derecha
		for (i in 0...4)
		{
			var pincer:FlxSprite = new FlxSprite().loadGraphic(Paths.image('hazard/qt-port/pincer-close'));
			pincer.antialiasing = ClientPrefs.globalAntialiasing;
			pincer.origin.set(GRIP_X, GRIP_Y);
			pincer.scale.set(SCALE, SCALE);
			pincer.angle = angles[i];
			pincers.push(pincer);
			add(pincer);
		}
		splashes = new FlxTypedGroup<SkinSplash>();
		add(splashes);
		place();
	}

	function loadArrow(i:Int):Void
	{
		var prefix:String = ['arrowLEFT', 'arrowDOWN', 'arrowUP', 'arrowRIGHT'][i];
		var atlas:FlxAtlasFrames = SkinFolders.load(SkinFolders.NOTES, ClientPrefs.noteSkinName);
		if (atlas == null || !SkinFolders.hasPrefix(atlas, prefix) || !SkinFolders.hasPrefix(atlas, 'purple0'))
			atlas = SkinFolders.load(SkinFolders.NOTES, 'Default');

		var arrow:FlxSprite = arrows[i];
		if (atlas == null)
		{
			arrow.makeGraphic(112, 112, FlxColor.GRAY);
			return;
		}
		arrow.frames = atlas;
		arrow.animation.addByPrefix('static', prefix);
		arrow.animation.play('static');
		arrow.antialiasing = ClientPrefs.globalAntialiasing;
		var s:Float = 112 / Math.max(arrow.frameWidth, arrow.frameHeight);
		arrow.scale.set(s, s);
		arrow.updateHitbox();
	}

	function place():Void
	{
		for (i in 0...4)
		{
			var x:Float = gripX[i];
			var y:Float = gripY + slide;
			if (i == 0) x -= pulls[i];
			else if (i == 3) x += pulls[i];
			else y -= pulls[i]; // down y up solo se mueven en vertical
			pincers[i].setPosition(x - GRIP_X, y - GRIP_Y);
			arrows[i].setPosition(x - arrows[i].width * 0.5, y - arrows[i].height * 0.5);

			// el brazo extra empieza donde termina la imagen de la pincer
			if (i == 0) arms[0].setPosition(x - 380 * SCALE - FlxG.width, y + 14 * SCALE - 9);
			else if (i == 3) arms[1].setPosition(x + 380 * SCALE, y - 14 * SCALE - 9);
		}
	}

	public function show(value:Bool):Void
	{
		if (shown == value) return;
		shown = value;
		if (slideTween != null) slideTween.cancel();
		if (!value) splashes.forEachAlive(function(s:SkinSplash) s.kill());
		slideTween = FlxTween.num(slide, value ? 0 : HIDDEN, 0.3, {ease: FlxEase.quadInOut}, function(v:Float) slide = v);
	}

	// Las pincers retiran las flechas y traen las de la skin nueva
	public function swapSkin():Void
	{
		splashes.forEachAlive(function(s:SkinSplash) s.kill());
		for (i in 0...4)
			swapLane(i);
	}

	function swapLane(lane:Int):Void
	{
		if (tweens[lane] != null) tweens[lane].cancel();
		var distance:Float = (lane == 0 || lane == 3) ? 620 : 320;
		tweens[lane] = FlxTween.num(pulls[lane], distance, OUT_TIME, {ease: FlxEase.backIn, onComplete: function(twn:FlxTween)
		{
			loadArrow(lane);
			tweens[lane] = FlxTween.num(distance, 0, IN_TIME, {ease: FlxEase.backOut}, function(v:Float) pulls[lane] = v);
		}}, function(v:Float) pulls[lane] = v);
	}

	public function testSplash():Void
	{
		var atlas:FlxAtlasFrames = SkinFolders.load(SkinFolders.SPLASHES, ClientPrefs.splashSkinName);
		if (atlas == null) return;
		for (i in 0...4)
		{
			var splash:SkinSplash = splashes.recycle(SkinSplash);
			splash.setup(arrows[i], i, atlas);
		}
	}

	override function update(elapsed:Float)
	{
		place();
		super.update(elapsed);
	}
}

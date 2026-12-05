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
	static inline var SCALE:Float = 0.6; // igual que el video; si las quieres mas grandes prueba 0.7
	static inline var HIDDEN:Float = -340;
	// down/up solo traen pincer durante el cambio de skin; el resto del tiempo esperan arriba, fuera de pantalla
	static inline var PARK:Float = 280;
	// punto de agarre dentro de pincer-close.png (522x293)
	static inline var GRIP_X:Float = 425;
	static inline var GRIP_Y:Float = 142;

	// orden: left, down, up, right (mismas posiciones que la 0.7.3)
	var gripX:Array<Float> = [426, 566, 706, 846];
	var gripY:Float = 146;
	var pulls:Array<Float> = [0, 0, 0, 0];
	var lifts:Array<Float> = [0, PARK, PARK, 0]; // desplazamiento extra hacia arriba solo de la pincer
	var slide:Float = HIDDEN;
	var shown:Bool = false;

	var arrows:Array<FlxSprite> = [];
	var pincers:Array<FlxSprite> = [];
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
		// pincer-close.png tiene el brazo hacia la izquierda: con 90° las 4 cuelgan de arriba (como en el video)
		for (i in 0...4)
		{
			var pincer:FlxSprite = new FlxSprite().loadGraphic(Paths.image('hazard/qt-port/pincer-close'));
			pincer.antialiasing = ClientPrefs.globalAntialiasing;
			pincer.origin.set(GRIP_X, GRIP_Y);
			pincer.scale.set(SCALE, SCALE);
			pincer.angle = 90;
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
			var y:Float = gripY + slide - pulls[i]; // las flechas suben y bajan con su pincer
			pincers[i].setPosition(x - GRIP_X, y - lifts[i] - GRIP_Y);
			arrows[i].setPosition(x - arrows[i].width * 0.5, y - arrows[i].height * 0.5);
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

	// left/right siempre tienen su pincer. down/up la bajan a agarrar la flecha, se llevan la vieja,
	// traen la nueva y la vuelven a subir (se quedan solo las flechas, como al principio).
	function swapLane(lane:Int):Void
	{
		if (tweens[lane] != null) tweens[lane].cancel();
		var extra:Bool = (lane == 1 || lane == 2);
		var delay:Float = extra ? 0.05 * (lane - 1) : 0;
		var distance:Float = 320;

		var retract:Void->Void = function()
		{
			if (extra) tweens[lane] = FlxTween.num(lifts[lane], PARK, 0.25, {ease: FlxEase.quadIn}, function(v:Float) lifts[lane] = v);
		};
		var bringIn:Void->Void = function()
		{
			loadArrow(lane);
			tweens[lane] = FlxTween.num(pulls[lane], 0, IN_TIME, {ease: FlxEase.backOut, onComplete: function(twn:FlxTween) retract()}, function(v:Float) pulls[lane] = v);
		};
		var pullOut:Void->Void = function()
		{
			tweens[lane] = FlxTween.num(pulls[lane], distance, OUT_TIME, {ease: FlxEase.backIn, onComplete: function(twn:FlxTween) bringIn()}, function(v:Float) pulls[lane] = v);
		};

		if (extra)
			tweens[lane] = FlxTween.num(lifts[lane], 0, 0.15, {ease: FlxEase.quadOut, startDelay: delay, onComplete: function(twn:FlxTween) pullOut()}, function(v:Float) lifts[lane] = v);
		else
			pullOut();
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

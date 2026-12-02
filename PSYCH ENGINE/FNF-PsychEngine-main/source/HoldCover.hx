package;

import flixel.FlxG;
import flixel.FlxSprite;

//Hold cover (efecto que sale sobre el strum mientras sostienes una hold note), con los assets holdCover<Color>.png / .xml
//Hay un cover por carril (se reutiliza siempre el mismo sprite, no se crean nuevos).
class HoldCover extends FlxSprite
{
	// ----- AJUSTES: cambia estos numeros si no sale donde quieres -----
	public static var FOLDER:String = '';              //subcarpeta dentro de images/ ('' = directo en images/, o por ejemplo 'holdcovers/')
	public static var LIBRARY:String = 'preload';      //'preload' = assets/preload/images (tambien se puede sobreescribir desde mods/images)
	public static var SCALE:Float = 1;                 //tamano extra (1 = normal, 1.2 = 20% mas grande)
	public static var OFFSET_X:Float = 0;              //mover a la derecha (+) o a la izquierda (-)
	public static var OFFSET_Y:Float = 0;              //mover hacia abajo (+) o hacia arriba (-)
	public static var OFFSET_Y_DOWNSCROLL:Float = 0;   //movimiento extra solo en downscroll
	public static var ANCHOR_X:Float = 161;            //punto del frame (300x400) que se pone sobre el centro del strum
	public static var ANCHOR_Y:Float = 151;            //(161,151 = centro visual del brillo del hold, medido en los frames)
	public static var FPS:Int = 24;
	// -------------------------------------------------------------------

	public static var COLORS:Array<String> = ['Purple', 'Blue', 'Green', 'Red']; //izquierda, abajo, arriba, derecha

	public var strum:StrumNote;
	public var noEnd:Bool = false; //true = al terminar se apaga directo, sin la animacion 'end' (se usa en el oponente)

	var available:Bool = true;
	var state:Int = 0; //0 = apagado, 1 = sosteniendo, 2 = terminando
	var holdTimer:Float = 0;
	var lastRatio:Float = -1;

	public function new(strum:StrumNote, lane:Int)
	{
		super(0, 0);
		this.strum = strum;

		var color:String = COLORS[lane % 4];
		frames = Paths.getSparrowAtlas(FOLDER + 'holdCover' + color, LIBRARY);
		if(frames == null) available = false; //faltan los archivos: no hace nada, pero no crashea

		if(available)
		{
			animation.addByPrefix('start', 'holdCoverStart' + color, FPS, false);
			animation.addByPrefix('hold', 'holdCover' + color, FPS, true);
			animation.addByPrefix('end', 'holdCoverEnd' + color, FPS, false);
		}

		antialiasing = ClientPrefs.globalAntialiasing;
		scrollFactor.set();
		moves = false;
		visible = false;
	}

	//Cuando golpeas la cabeza de una hold note
	public function startHold():Void
	{
		if(!available) return;
		holdTimer = 0;
		state = 1;
		visible = true;
		animation.play('start', true);
		updatePosition();
	}

	//Cada vez que se golpea un pedazo de la hold note (la mantiene encendido)
	public function keepHold():Void
	{
		if(!available) return;
		holdTimer = 0;
		if(state != 1) startHold();
	}

	//Cuando termina la hold note (o la sueltas)
	public function endHold():Void
	{
		if(!available || state != 1) return;
		if(noEnd)
		{
			state = 0;
			visible = false;
			return;
		}
		state = 2;
		animation.play('end', true);
	}

	function updatePosition():Void
	{
		if(strum == null) return;

		var ratio:Float = (strum.width / Note.swagWidth) * SCALE;
		if(ratio != lastRatio)
		{
			lastRatio = ratio;
			scale.set(ratio, ratio);
			updateHitbox();
		}

		var extraY:Float = OFFSET_Y + (ClientPrefs.downScroll ? OFFSET_Y_DOWNSCROLL : 0);
		x = strum.x + strum.width / 2 - width / 2 - (ANCHOR_X - frameWidth / 2) * ratio + OFFSET_X * ratio;
		y = strum.y + strum.height / 2 - height / 2 - (ANCHOR_Y - frameHeight / 2) * ratio + extraY * ratio;
		alpha = strum.alpha;
	}

	override function update(elapsed:Float)
	{
		if(state == 1)
		{
			holdTimer += elapsed;
			if(animation.curAnim != null && animation.curAnim.name == 'start' && animation.curAnim.finished)
				animation.play('hold', true);

			//si dejan de llegar pedazos de la hold (la soltaste), termina sola
			if(holdTimer > Conductor.stepCrochet * 1.6 / 1000) endHold();
		}
		else if(state == 2)
		{
			if(animation.curAnim == null || animation.curAnim.finished)
			{
				state = 0;
				visible = false;
			}
		}

		if(state != 0) updatePosition();
		super.update(elapsed);
	}
}

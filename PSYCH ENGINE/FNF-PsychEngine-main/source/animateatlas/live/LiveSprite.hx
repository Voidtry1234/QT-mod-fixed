package animateatlas.live;

import animateatlas.live.LiveAtlas;
import flixel.FlxCamera;
import flixel.FlxG;
import flixel.FlxSprite;
import flixel.math.FlxAngle;
import flixel.math.FlxMatrix;
import flixel.math.FlxPoint;
#if FLX_DEBUG
import flixel.FlxBasic;
#end

/**
 * FlxSprite that can also play a LiveAtlas (Animate texture atlas) without baking any frame.
 * With no atlas set it behaves exactly like a FlxSprite (draw() just calls super).
 *
 * The flixel animation controller keeps working: LiveAtlas.frames has one tiny frame per timeline frame,
 * so animation.play(), animation.curAnim.finished, curFrame, etc. all behave as usual.
 */
class LiveSprite extends FlxSprite
{
	public var live(default, null):LiveAtlas = null;

	var liveBase:FlxMatrix = new FlxMatrix();
	var livePiece:FlxMatrix = new FlxMatrix();
	var liveCamera:FlxCamera = null;
	var livePieceCb:LivePiece->FlxMatrix->Void = null;

	public function new(?x:Float = 0, ?y:Float = 0)
	{
		super(x, y);
		livePieceCb = drawPiece; // created once, so drawing does not allocate
	}

	/** Use this atlas. Call it before adding animations (it resets them, like setting `frames` does). */
	public function setLive(atlas:LiveAtlas):Void
	{
		live = atlas;
		frames = atlas.frames;
	}

	public function hasLabel(label:String):Bool
	{
		return live != null && live.labels.exists(label);
	}

	/**
	 * Adds an animation made of a frame label of the atlas.
	 * @param indices optional frames of that label (0 = first frame of the label), like Sparrow indices. null/empty = the whole label.
	 */
	public function addLabelAnim(name:String, label:String, fps:Float, loop:Bool, ?indices:Array<Int>):Bool
	{
		if (live == null)
			return false;
		var l:LiveLabel = live.labels.get(label);
		if (l == null)
		{
			trace('[LiveSprite] label "$label" does not exist in atlas "${live.key}" (labels: ${live.labelNames.join(", ")})');
			return false;
		}
		var idx:Array<Int> = [];
		if (indices != null && indices.length > 0)
		{
			for (i in indices)
				if (i >= 0 && i < l.length)
					idx.push(l.base + i);
		}
		else
		{
			for (i in 0...l.length)
				idx.push(l.base + i);
		}
		if (idx.length == 0)
			return false;
		animation.add(name, idx, fps, loop);
		return true;
	}

	override public function draw():Void
	{
		if (live == null)
		{
			super.draw();
			return;
		}
		if (alpha == 0)
			return;

		var fi:Int = animation.frameIndex;
		if (fi < 0 || fi >= live.rootFrames.length)
			fi = 0;
		var rootFrame:Int = live.rootFrames[fi];

		for (camera in cameras)
		{
			if (!camera.visible || !camera.exists || !isOnScreen(camera))
				continue;
			drawLive(camera, rootFrame);
			#if FLX_DEBUG
			FlxBasic.visibleCount++;
			#end
		}

		#if FLX_DEBUG
		if (FlxG.debugger.drawDebug)
			drawDebug();
		#end
	}

	function drawLive(camera:FlxCamera, rootFrame:Int):Void
	{
		var p:FlxPoint = FlxPoint.get();
		getScreenPosition(p, camera).subtractPoint(offset);

		// atlas area -> screen, the same steps FlxSprite uses (flip inside the frame, then origin / scale / angle, then position)
		var m:FlxMatrix = liveBase;
		m.identity();
		m.translate(-live.boundsX, -live.boundsY);
		if (flipX)
		{
			m.scale(-1, 1);
			m.translate(frameWidth, 0);
		}
		if (flipY)
		{
			m.scale(1, -1);
			m.translate(0, frameHeight);
		}
		m.translate(-origin.x, -origin.y);
		m.scale(scale.x, scale.y);
		if (angle != 0)
			m.rotate(angle * FlxAngle.TO_RAD);
		m.translate(p.x + origin.x, p.y + origin.y);
		p.put();

		liveCamera = camera;
		LiveAtlas.traverse(live.root, rootFrame, m, 0, livePieceCb);
		liveCamera = null;
	}

	function drawPiece(piece:LivePiece, m:FlxMatrix):Void
	{
		livePiece.copyFrom(piece.base);
		livePiece.concat(m);
		liveCamera.drawPixels(piece.frame, piece.frame.parent.bitmap, livePiece, colorTransform, blend, antialiasing, shader);
	}

	override public function destroy():Void
	{
		live = null;
		liveCamera = null;
		livePieceCb = null;
		super.destroy();
	}
}

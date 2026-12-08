package options;

import flixel.FlxG;
import flixel.FlxSprite;
import flixel.text.FlxText;
import flixel.util.FlxColor;
import flixel.graphics.FlxGraphic;
import flixel.input.keyboard.FlxKey;
import openfl.display.BitmapData;
import openfl.events.Event;
import openfl.events.IOErrorEvent;
import openfl.geom.ColorTransform;
import openfl.geom.Matrix;
import openfl.geom.Point;
import openfl.geom.Rectangle;
import openfl.net.FileReference;
import openfl.utils.AssetType;
import openfl.utils.Assets as OpenFlAssets;
#if (sys && MODS_ALLOWED)
import sys.FileSystem;
import sys.io.File;
#end

using StringTools;

//Options > Alert XML Editor
//Edits the numbers of the alert atlases (Sparrow xml) with a live preview. Mainly frameX / frameY (where the sprite sits inside its frame),
//but x / y / width / height / frameWidth / frameHeight can be typed too.
//The xml is saved EXACTLY as it is: only the numbers that changed are replaced inside their <SubTexture> tag (comments, tabs, order and line breaks stay).
//Saved to mods/images/<atlas>.xml (Paths.getSparrowAtlas reads it before the one in assets/, so the original is never touched).
//SHIFT+S (Save As) opens the system file dialog: the xml can be saved in any folder of the computer, with any name.
//Where there is no file system (no MODS_ALLOWED) S copies the xml to the clipboard instead.
//
//Compare: GHOST puts any other alert animation on top (with alpha, movable). ONION shows every frame of the animation at once,
//which is what you need to see a frame that jumps.
class AlertXmlEditorSubState extends MusicBeatSubstate
{
	static inline var PANEL_W:Int = 400;
	static inline var FRAME_TIME:Float = 1 / 24;
	static inline var ROW_Y:Int = 150;
	static inline var ROW_H:Int = 30;

	//Same folders AlertColorSubState searches for atlases that are not where they should be (Godi alerts)
	static var SEARCH:Array<String> = ['hazard/qt-port/godination/', 'hazard/', 'hazard/godination/', 'hazard/qt-port/', 'hazard/inhuman-port/', 'godination/'];

	static var lastAtlas:Int = 0;	//Remembered while the game is open
	static var lastAnim:Int = 0;

	var atlases:Array<AtlasData> = [];
	var ghostList:Array<GhostRef> = [];
	var ready:Bool = false;

	var atlasIdx:Int = 0;
	var animIdx:Int = 0;
	var frameIdx:Int = 0;
	var playing:Bool = false;
	var animTimer:Float = 0;
	var lockAnim:Bool = false;		//Moving a frame moves every frame of the animation

	var ghostMode:Int = 0;			//0 off, 1 another animation on top, 2 onion (every frame of this animation)
	var ghostIdx:Int = 0;
	var ghostAlpha:Float = 0.5;
	var ghostX:Float = 0;
	var ghostY:Float = 0;

	var dragMode:Int = 0;			//0 none, 1 frame, 2 ghost
	var dragStartX:Float = 0;
	var dragStartY:Float = 0;
	var dragAppliedX:Float = 0;
	var dragAppliedY:Float = 0;
	var holdTime:Float = 0;
	var repeatTimer:Float = 0;

	var editing:Bool = false;
	var editRow:Int = 0;
	var editBuffer:String = '';
	var exitArmed:Bool = false;
	var statusTimer:Float = 0;
	var fileRef:FileReference = null;	//Save As dialog (kept so it is not collected before it answers)
	var oldMouseVisible:Bool = false;
	var savedMuteKeys:Array<FlxKey>;
	var savedVolUpKeys:Array<FlxKey>;
	var savedVolDownKeys:Array<FlxKey>;

	var anchorX:Float;
	var anchorY:Float;
	var canvas:BitmapData;
	var canvasSpr:FlxSprite;
	var atlasText:FlxText;
	var animText:FlxText;
	var frameText:FlxText;
	var rowTexts:Array<FlxText> = [];
	var flagsText:FlxText;
	var ghostText:FlxText;
	var statusText:FlxText;

	public function new()
	{
		super();

		buildAtlases();

		anchorX = PANEL_W + (FlxG.width - PANEL_W) / 2;
		anchorY = (FlxG.height - 70) / 2;

		canvas = new BitmapData(FlxG.width, FlxG.height, true, 0xFF161616);
		canvasSpr = new FlxSprite(0, 0).loadGraphic(FlxGraphic.fromBitmapData(canvas, false, null, false));
		canvasSpr.antialiasing = false;
		addSpr(canvasSpr);

		addSpr(new FlxSprite(0, 0).makeGraphic(PANEL_W, FlxG.height, 0xD0000000, true));
		addSpr(makeText(14, 8, "ALERT XML EDITOR", 28));
		atlasText = makeText(14, 46, "", 20);
		addSpr(atlasText);
		animText = makeText(14, 74, "", 20);
		addSpr(animText);
		frameText = makeText(14, 102, "", 20);
		addSpr(frameText);
		for (i in 0...XFrame.ATTRS.length)
		{
			var row:FlxText = makeText(14, ROW_Y + i * ROW_H, "", 20);
			addSpr(row);
			rowTexts.push(row);
		}
		flagsText = makeText(14, ROW_Y + 8 * ROW_H + 14, "", 20);
		addSpr(flagsText);
		ghostText = makeText(14, ROW_Y + 8 * ROW_H + 50, "", 18);
		addSpr(ghostText);
		statusText = makeText(14, ROW_Y + 8 * ROW_H + 120, "", 18);
		statusText.fieldWidth = PANEL_W - 24;
		statusText.wordWrap = true;
		addSpr(statusText);

		var hint:FlxText = makeText(PANEL_W + 14, FlxG.height - 66, "Q/E: atlas   Z/X: animation   , .: frame   SPACE: play   ARROWS or DRAG: move the frame (SHIFT: x10)   A: all frames of the animation\nCLICK a value: type a number   G: ghost / onion / off   [ ]: ghost animation   K/L: ghost alpha   SHIFT+DRAG: move the ghost   R: reset ghost\nV: undo frame (SHIFT: whole atlas)   S: save in mods/images   SHIFT+S: save as... (any folder)   ESC: exit", 15);
		hint.alpha = 0.75;
		addSpr(hint);

		oldMouseVisible = FlxG.mouse.visible;
		FlxG.mouse.visible = true;

		if(atlases.length == 0)
		{
			addSpr(makeText(PANEL_W + 40, FlxG.height / 2 - 20, "NO ALERT ATLAS (png + xml) FOUND\nESC: exit", 28));
			return;
		}

		ready = true;
		atlasIdx = lastAtlas < atlases.length ? lastAtlas : 0;
		animIdx = lastAnim < curAtlas().anims.length ? lastAnim : 0;
		refreshSheets();
		redraw();
	}

	//---------------- Atlases ----------------

	static function xmlExists(key:String):Bool
	{
		try
		{
			#if (sys && MODS_ALLOWED)
			if(FileSystem.exists(Paths.modsXml(key))) return true;
			#end
			return OpenFlAssets.exists(Paths.getPath('images/' + key + '.xml', AssetType.TEXT), AssetType.TEXT);
		}
		catch(e:Dynamic) {}
		return false;
	}

	//Same path logic as AlertColorSubState.findAtlas, but it only looks at the xml so it does not load any big png
	static function resolveAtlas(path:String):String
	{
		if(xmlExists(path)) return path;
		var base:String = path.substr(path.lastIndexOf('/') + 1);
		for (f in SEARCH) if(xmlExists(f + base)) return f + base;
		return null;
	}

	//Every atlas used by the alert designs of the color menu (the ones that exist)
	function buildAtlases():Void
	{
		var seen:Map<String, Bool> = new Map<String, Bool>();
		for (sec in AlertColorSubState.SECTIONS)
		{
			for (st in sec.styles)
			{
				for (img in st.images)
				{
					var key:String = resolveAtlas(img);
					if(key == null || seen.exists(key)) continue;
					seen.set(key, true);
					var a:AtlasData = new AtlasData(key, key.substr(key.lastIndexOf('/') + 1));
					if(a.loadXml()) atlases.push(a);
				}
			}
		}

		//Every animation of every atlas, to pick the ghost
		for (ai in 0...atlases.length)
			for (an in 0...atlases[ai].anims.length)
				ghostList.push({atlas: ai, anim: an});
	}

	function curAtlas():AtlasData
	{
		return atlases[atlasIdx];
	}

	function curFrames():Array<XFrame>
	{
		var a:AtlasData = curAtlas();
		if(a.anims.length == 0) return [];
		return a.animFrames.get(a.anims[animIdx]);
	}

	function curFrame():XFrame
	{
		var list:Array<XFrame> = curFrames();
		if(list.length == 0) return null;
		if(frameIdx >= list.length) frameIdx = list.length - 1;
		return list[frameIdx];
	}

	function anyDirty():Bool
	{
		for (a in atlases) if(a.dirtyCount() > 0) return true;
		return false;
	}

	//The png of an atlas (30 MB each) is only kept in memory while it is being edited or used as ghost
	function refreshSheets():Void
	{
		var keep:Int = (ghostMode == 1 && ghostList.length > 0) ? ghostList[ghostIdx].atlas : -1;
		for (i in 0...atlases.length)
		{
			if(i == atlasIdx || i == keep) atlases[i].ensureSheet();
			else atlases[i].freeSheet();
		}
		if(!curAtlas().ensureSheet()) say('IMAGE NOT FOUND: ' + curAtlas().key);
	}

	//---------------- Drawing ----------------

	function makeText(x:Float, y:Float, text:String, size:Int):FlxText
	{
		var txt:FlxText = new FlxText(x, y, 0, text, size);
		txt.setFormat(Paths.font("vcr.ttf"), size, FlxColor.WHITE, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		return txt;
	}

	function addSpr(spr:FlxSprite):Void
	{
		spr.scrollFactor.set();
		add(spr);
	}

	function say(msg:String):Void
	{
		statusText.text = msg;
		statusTimer = 5;
	}

	function line(x:Int, y:Int, w:Int, h:Int, color:Int):Void
	{
		canvas.fillRect(new Rectangle(x, y, w, h), color);
	}

	function outline(x:Float, y:Float, w:Float, h:Float, color:Int):Void
	{
		var ix:Int = Std.int(Math.round(x));
		var iy:Int = Std.int(Math.round(y));
		var iw:Int = Std.int(Math.round(w));
		var ih:Int = Std.int(Math.round(h));
		line(ix, iy, iw, 1, color);
		line(ix, iy + ih - 1, iw, 1, color);
		line(ix, iy, 1, ih, color);
		line(ix + iw - 1, iy, 1, ih, color);
	}

	function drawGrid():Void
	{
		var ax:Int = Std.int(anchorX);
		var ay:Int = Std.int(anchorY);
		var x:Int = ax % 100;
		while(x < FlxG.width)
		{
			if(x > PANEL_W) line(x, 0, 1, FlxG.height, 0xFF202020);
			x += 100;
		}
		var y:Int = ay % 100;
		while(y < FlxG.height)
		{
			line(PANEL_W, y, FlxG.width - PANEL_W, 1, 0xFF202020);
			y += 100;
		}
		line(ax, 0, 1, FlxG.height, 0xFF3A3A3A);
		line(PANEL_W, ay, FlxG.width - PANEL_W, 1, 0xFF3A3A3A);
	}

	//Frame drawn like Sparrow does it: its top-left corner sits at (-frameX, -frameY) inside the frame canvas
	function drawFrameAt(a:AtlasData, f:XFrame, left:Float, top:Float, alpha:Float):Void
	{
		var bmp:BitmapData = a.crop(f);
		if(bmp == null) return;
		var px:Float = left + (f.framed() ? -f.cur[4] : 0);
		var py:Float = top + (f.framed() ? -f.cur[5] : 0);
		var m:Matrix = new Matrix(1, 0, 0, 1, Math.round(px), Math.round(py));
		var ct:ColorTransform = alpha < 1 ? new ColorTransform(1, 1, 1, alpha, 0, 0, 0, 0) : null;
		canvas.draw(bmp, m, ct, null, null, true);
	}

	function redraw():Void
	{
		canvas.fillRect(canvas.rect, 0xFF161616);
		drawGrid();

		var a:AtlasData = curAtlas();
		var frames:Array<XFrame> = curFrames();
		if(frames.length > 0)
		{
			//The canvas of the first frame is the reference (the sprite keeps its position while the animation plays)
			var refW:Float = frames[0].canvasW();
			var refH:Float = frames[0].canvasH();
			var left:Float = anchorX - refW / 2;
			var top:Float = anchorY - refH / 2;

			if(ghostMode == 2)
				for (i in 0...frames.length)
					if(i != frameIdx) drawFrameAt(a, frames[i], left, top, 0.22);

			drawFrameAt(a, curFrame(), left, top, 1);
			outline(left, top, refW, refH, 0xFF44FF66);

			if(ghostMode == 1 && ghostList.length > 0)
			{
				var g:GhostRef = ghostList[ghostIdx];
				var ga:AtlasData = atlases[g.atlas];
				var gf:Array<XFrame> = ga.framesOf(g.anim);
				if(gf.length > 0 && ga.ensureSheet())
				{
					var gw:Float = gf[0].canvasW();
					var gh:Float = gf[0].canvasH();
					var gl:Float = anchorX + ghostX - gw / 2;
					var gt:Float = anchorY + ghostY - gh / 2;
					drawFrameAt(ga, gf[frameIdx < gf.length ? frameIdx : gf.length - 1], gl, gt, ghostAlpha);
					outline(gl, gt, gw, gh, 0xFF33CCFF);
				}
			}
		}
		updateUI();
	}

	function rowText(f:XFrame, i:Int):String
	{
		var shown:Bool = i < 4 || f.present[i] || f.touchedFrame;
		var s:String = XFrame.ATTRS[i] + ': ';
		while(s.length < 14) s += ' ';
		if(editing && editRow == i) return s + editBuffer + '_';
		if(!shown) return s + '-';
		s += XFrame.fmt(f.cur[i]);
		if(f.cur[i] != f.orig[i]) s += '  (was ' + XFrame.fmt(f.orig[i]) + ')';
		return s;
	}

	function updateUI():Void
	{
		var a:AtlasData = curAtlas();
		var frames:Array<XFrame> = curFrames();
		var f:XFrame = curFrame();
		atlasText.text = a.label + (a.dirtyCount() > 0 ? ' *' : '') + '  [' + (atlasIdx + 1) + '/' + atlases.length + ']';
		animText.text = a.anims[animIdx] + '  [' + (animIdx + 1) + '/' + a.anims.length + ']';
		frameText.text = 'FRAME ' + (frameIdx + 1) + '/' + frames.length + '   ' + (playing ? 'PLAYING' : 'PAUSED');

		for (i in 0...rowTexts.length)
		{
			if(f == null) { rowTexts[i].text = ''; continue; }
			rowTexts[i].text = rowText(f, i);
			var rc:FlxColor = FlxColor.WHITE;
			if(editing && editRow == i) rc = 0xFFFFE066;
			else if(f.cur[i] != f.orig[i]) rc = 0xFFFFB347;
			rowTexts[i].color = rc;
		}

		flagsText.text = 'MOVE ALL FRAMES (A): ' + (lockAnim ? 'ON' : 'OFF');
		if(ghostMode == 1 && ghostList.length > 0)
		{
			var g:GhostRef = ghostList[ghostIdx];
			ghostText.text = 'GHOST: ' + atlases[g.atlas].label + '\n' + atlases[g.atlas].anims[g.anim] + '\nALPHA ' + Math.round(ghostAlpha * 10) / 10;
		}
		else if(ghostMode == 2) ghostText.text = 'ONION: every frame of this animation';
		else ghostText.text = 'GHOST: OFF (G)';
	}

	//---------------- Editing ----------------

	//Sets a value. If the frame has no frameX/frameY/frameWidth/frameHeight yet they are created (all four, Sparrow needs them together).
	function setVal(f:XFrame, i:Int, v:Float):Void
	{
		if(i >= 4 && !f.present[i] && !f.touchedFrame)
		{
			f.touchedFrame = true;
			if(!f.present[4]) f.cur[4] = 0;
			if(!f.present[5]) f.cur[5] = 0;
			if(!f.present[6]) f.cur[6] = f.cur[2];
			if(!f.present[7]) f.cur[7] = f.cur[3];
		}
		f.cur[i] = v;
		exitArmed = false;
	}

	function moveFrame(dfx:Float, dfy:Float):Void
	{
		var targets:Array<XFrame> = lockAnim ? curFrames() : [curFrame()];
		for (f in targets)
		{
			if(f == null) continue;
			setVal(f, 4, f.cur[4] + dfx);
			setVal(f, 5, f.cur[5] + dfy);
		}
		playing = false;
		redraw();
	}

	function revert(all:Bool):Void
	{
		var targets:Array<XFrame> = all ? curAtlas().entries : [curFrame()];
		for (f in targets)
		{
			if(f == null) continue;
			f.cur = f.orig.copy();
			f.touchedFrame = false;
		}
		say(all ? 'ATLAS RESTORED TO THE LAST SAVE' : 'FRAME RESTORED');
		redraw();
	}

	function lockVolumeKeys():Void
	{
		savedMuteKeys = FlxG.sound.muteKeys;
		savedVolUpKeys = FlxG.sound.volumeUpKeys;
		savedVolDownKeys = FlxG.sound.volumeDownKeys;
		FlxG.sound.muteKeys = [];
		FlxG.sound.volumeUpKeys = [];
		FlxG.sound.volumeDownKeys = [];
	}

	function startEditing(row:Int):Void
	{
		if(curFrame() == null) return;
		editing = true;
		editRow = row;
		editBuffer = '';
		lockVolumeKeys(); //0, + and - change the volume
		updateUI();
	}

	function stopEditing():Void
	{
		if(!editing) return;
		editing = false;
		FlxG.sound.muteKeys = savedMuteKeys;
		FlxG.sound.volumeUpKeys = savedVolUpKeys;
		FlxG.sound.volumeDownKeys = savedVolDownKeys;
	}

	function updateEditing():Void
	{
		var key:Int = FlxG.keys.firstJustPressed();
		if(key == -1) return;

		if(key == 13) //ENTER
		{
			var v:Float = Std.parseFloat(editBuffer);
			var f:XFrame = curFrame();
			if(f != null && !Math.isNaN(v))
			{
				setVal(f, editRow, v);
				playing = false;
				FlxG.sound.play(Paths.sound('confirmMenu'), 0.5);
			}
			stopEditing();
			redraw();
			return;
		}
		if(key == 27) //ESC: cancel
		{
			stopEditing();
			updateUI();
			return;
		}

		if(key == 8) //BACKSPACE
		{
			if(editBuffer.length > 0) editBuffer = editBuffer.substr(0, editBuffer.length - 1);
		}
		else if(editBuffer.length < 9)
		{
			if(key >= 48 && key <= 57) editBuffer += String.fromCharCode(key);				//0-9
			else if(key >= 96 && key <= 105) editBuffer += String.fromCharCode(key - 48);	//Numpad 0-9
			else if((key == 189 || key == 109) && editBuffer.length == 0) editBuffer = '-';	//- (only at the start)
			else if((key == 190 || key == 110) && editBuffer.indexOf('.') < 0 && editBuffer.length > 0) editBuffer += '.';
		}
		updateUI();
	}

	//---------------- Saving ----------------

	//Only the numbers that changed are replaced inside their own tag; everything else of the file is copied as it is
	function buildXml(a:AtlasData):String
	{
		var sb:StringBuf = new StringBuf();
		var cursor:Int = 0;
		for (f in a.entries)
		{
			sb.add(a.raw.substr(cursor, f.pos - cursor));
			sb.add(f.isDirty() ? f.newTag() : f.tag);
			cursor = f.pos + f.len;
		}
		sb.add(a.raw.substr(cursor));
		return sb.toString();
	}

	//Save As: the system file dialog, so the xml can go to any folder of the computer
	function saveAs():Void
	{
		var a:AtlasData = curAtlas();
		var out:String = buildXml(a);
		if(fileRef != null) closeFileRef();

		fileRef = new FileReference();
		fileRef.addEventListener(Event.COMPLETE, onSaveAsDone);
		fileRef.addEventListener(Event.CANCEL, onSaveAsCancel);
		fileRef.addEventListener(IOErrorEvent.IO_ERROR, onSaveAsError);
		try
		{
			fileRef.save(out, a.label + '.xml');
		}
		catch(e:Dynamic)
		{
			closeFileRef();
			say('COULD NOT OPEN THE SAVE DIALOG');
		}
	}

	function closeFileRef():Void
	{
		if(fileRef == null) return;
		fileRef.removeEventListener(Event.COMPLETE, onSaveAsDone);
		fileRef.removeEventListener(Event.CANCEL, onSaveAsCancel);
		fileRef.removeEventListener(IOErrorEvent.IO_ERROR, onSaveAsError);
		fileRef = null;
	}

	function onSaveAsDone(e:Event):Void
	{
		closeFileRef();
		exitArmed = false;
		FlxG.sound.play(Paths.sound('confirmMenu'), 0.6);
		say('SAVED with SAVE AS.\nThe game still uses its own xml until you copy this one over it.');
	}

	function onSaveAsCancel(e:Event):Void
	{
		closeFileRef();
	}

	function onSaveAsError(e:Event):Void
	{
		closeFileRef();
		say('COULD NOT SAVE THE FILE');
	}

	//Saves into mods/images (the xml the game reads first)
	function saveAtlas():Void
	{
		var a:AtlasData = curAtlas();
		if(a.dirtyCount() == 0)
		{
			say('NOTHING TO SAVE');
			return;
		}

		var out:String = buildXml(a);

		var where:String = writeXml(a.key, out);
		if(where == null)
		{
			say('COULD NOT SAVE THE XML');
			return;
		}
		a.raw = out;
		a.reparse();
		exitArmed = false;
		FlxG.sound.play(Paths.sound('confirmMenu'), 0.6);
		say('SAVED: ' + where + '\nThe game uses it the next time the atlas is loaded (re-enter the song).');
		redraw();
	}

	#if (sys && MODS_ALLOWED)
	static function ensureDir(dir:String):Void
	{
		if(dir == null || dir == '' || FileSystem.exists(dir)) return;
		ensureDir(haxe.io.Path.directory(dir));
		FileSystem.createDirectory(dir);
	}
	#end

	//Returns where it was written (null if it failed)
	function writeXml(key:String, content:String):String
	{
		#if (sys && MODS_ALLOWED)
		try
		{
			var path:String = Paths.modsXml(key);
			ensureDir(haxe.io.Path.directory(path));
			//First time over an existing file: keep a copy of it
			if(FileSystem.exists(path) && !FileSystem.exists(path + '.bak')) File.copy(path, path + '.bak');
			File.saveContent(path, content);
			return path;
		}
		catch(e:Dynamic)
		{
			trace('Alert XML editor: ' + e);
			return null;
		}
		#else
		try
		{
			lime.system.Clipboard.text = content;
			return 'COPIED TO THE CLIPBOARD (no file system here)';
		}
		catch(e:Dynamic) {}
		return null;
		#end
	}

	//---------------- Input ----------------

	function changeAtlas(step:Int):Void
	{
		atlasIdx = cycle(atlasIdx, step, atlases.length);
		animIdx = 0;
		frameIdx = 0;
		playing = false;
		refreshSheets();
		redraw();
	}

	function changeAnim(step:Int):Void
	{
		animIdx = cycle(animIdx, step, curAtlas().anims.length);
		frameIdx = 0;
		redraw();
	}

	function changeFrame(step:Int):Void
	{
		var n:Int = curFrames().length;
		if(n == 0) return;
		frameIdx = cycle(frameIdx, step, n);
		redraw();
	}

	function cycle(value:Int, step:Int, count:Int):Int
	{
		var n:Int = value + step;
		if(n < 0) n = count - 1;
		if(n >= count) n = 0;
		return n;
	}

	function rowAt(mx:Float, my:Float):Int
	{
		if(mx < 0 || mx > PANEL_W) return -1;
		for (i in 0...XFrame.ATTRS.length)
		{
			var y:Float = ROW_Y + i * ROW_H;
			if(my >= y && my < y + ROW_H) return i;
		}
		return -1;
	}

	function updateArrows(elapsed:Float):Void
	{
		var left:Bool = FlxG.keys.pressed.LEFT;
		var right:Bool = FlxG.keys.pressed.RIGHT;
		var up:Bool = FlxG.keys.pressed.UP;
		var down:Bool = FlxG.keys.pressed.DOWN;
		if(!left && !right && !up && !down)
		{
			holdTime = 0;
			repeatTimer = 0;
			return;
		}

		var fire:Bool = false;
		if(FlxG.keys.justPressed.LEFT || FlxG.keys.justPressed.RIGHT || FlxG.keys.justPressed.UP || FlxG.keys.justPressed.DOWN)
		{
			fire = true;
			holdTime = 0;
			repeatTimer = 0;
		}
		else
		{
			holdTime += elapsed;
			if(holdTime > 0.4)
			{
				repeatTimer += elapsed;
				if(repeatTimer >= 0.04) { repeatTimer = 0; fire = true; }
			}
		}
		if(!fire) return;

		//The arrow moves the sprite that way: frameX / frameY go the other way
		var step:Int = FlxG.keys.pressed.SHIFT ? 10 : 1;
		var dx:Int = (right ? 1 : 0) - (left ? 1 : 0);
		var dy:Int = (down ? 1 : 0) - (up ? 1 : 0);
		moveFrame(-dx * step, -dy * step);
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);

		if(statusTimer > 0)
		{
			statusTimer -= elapsed;
			if(statusTimer <= 0) statusText.text = '';
		}

		if(!ready)
		{
			if(FlxG.keys.justPressed.ESCAPE || FlxG.keys.justPressed.BACKSPACE) exitMenu();
			return;
		}

		if(editing)
		{
			updateEditing();
			return;
		}

		//Playback
		if(playing)
		{
			animTimer += elapsed;
			var changed:Bool = false;
			var n:Int = curFrames().length;
			while(animTimer >= FRAME_TIME && n > 0)
			{
				animTimer -= FRAME_TIME;
				frameIdx = (frameIdx + 1) % n;
				changed = true;
			}
			if(changed) redraw();
		}

		//Mouse: click a value to type it, drag to move the frame (SHIFT: the ghost)
		var mx:Float = FlxG.mouse.screenX;
		var my:Float = FlxG.mouse.screenY;
		if(FlxG.mouse.justPressed)
		{
			var row:Int = rowAt(mx, my);
			if(row >= 0) startEditing(row);
			else if(mx > PANEL_W)
			{
				dragMode = FlxG.keys.pressed.SHIFT ? 2 : 1;
				dragStartX = mx;
				dragStartY = my;
				dragAppliedX = 0;
				dragAppliedY = 0;
			}
		}
		if(!FlxG.mouse.pressed) dragMode = 0;
		if(dragMode != 0)
		{
			var tx:Float = Math.round(mx - dragStartX);
			var ty:Float = Math.round(my - dragStartY);
			var dx:Float = tx - dragAppliedX;
			var dy:Float = ty - dragAppliedY;
			if(dx != 0 || dy != 0)
			{
				dragAppliedX = tx;
				dragAppliedY = ty;
				if(dragMode == 1) moveFrame(-dx, -dy);
				else
				{
					ghostX += dx;
					ghostY += dy;
					redraw();
				}
			}
		}

		updateArrows(elapsed);

		if(FlxG.keys.justPressed.Q || FlxG.keys.justPressed.E) changeAtlas(FlxG.keys.justPressed.Q ? -1 : 1);
		else if(FlxG.keys.justPressed.Z || FlxG.keys.justPressed.X) changeAnim(FlxG.keys.justPressed.Z ? -1 : 1);
		else if(FlxG.keys.justPressed.COMMA || FlxG.keys.justPressed.PERIOD)
		{
			playing = false;
			changeFrame(FlxG.keys.justPressed.COMMA ? -1 : 1);
		}
		else if(FlxG.keys.justPressed.SPACE) { playing = !playing; animTimer = 0; updateUI(); }
		else if(FlxG.keys.justPressed.A) { lockAnim = !lockAnim; updateUI(); }
		else if(FlxG.keys.justPressed.G)
		{
			ghostMode = (ghostMode + 1) % 3;
			if(ghostMode == 1 && ghostList.length == 0) ghostMode = 2;
			refreshSheets();
			redraw();
		}
		else if(FlxG.keys.justPressed.LBRACKET || FlxG.keys.justPressed.RBRACKET)
		{
			if(ghostList.length > 0)
			{
				ghostIdx = cycle(ghostIdx, FlxG.keys.justPressed.LBRACKET ? -1 : 1, ghostList.length);
				ghostMode = 1;
				refreshSheets();
				redraw();
			}
		}
		else if(FlxG.keys.justPressed.K || FlxG.keys.justPressed.L)
		{
			ghostAlpha = Math.max(0.1, Math.min(1, ghostAlpha + (FlxG.keys.justPressed.K ? -0.1 : 0.1)));
			redraw();
		}
		else if(FlxG.keys.justPressed.R) { ghostX = 0; ghostY = 0; redraw(); }
		else if(FlxG.keys.justPressed.V) revert(FlxG.keys.pressed.SHIFT);
		else if(FlxG.keys.justPressed.S)
		{
			if(FlxG.keys.pressed.SHIFT) saveAs();
			else saveAtlas();
		}
		else if(FlxG.keys.justPressed.ESCAPE || FlxG.keys.justPressed.BACKSPACE)
		{
			if(anyDirty() && !exitArmed)
			{
				exitArmed = true;
				say('UNSAVED CHANGES\nS: save   ESC again: exit without saving');
			}
			else exitMenu();
		}

		lastAtlas = atlasIdx;
		lastAnim = animIdx;
	}

	function exitMenu():Void
	{
		stopEditing();
		FlxG.mouse.visible = oldMouseVisible;
		FlxG.sound.play(Paths.sound('cancelMenu'), 0.6);
		close();
	}

	override function destroy()
	{
		closeFileRef();
		for (a in atlases) a.freeSheet();
		if(canvas != null) canvas.dispose();
		atlases = [];
		super.destroy();
	}
}

private typedef GhostRef =
{
	var atlas:Int;
	var anim:Int;
}

//One <SubTexture> of the xml: its numbers, and where its tag is inside the text
private class XFrame
{
	public static var ATTRS:Array<String> = ['x', 'y', 'width', 'height', 'frameX', 'frameY', 'frameWidth', 'frameHeight'];

	public var name:String = '';
	public var prefix:String = '';
	public var index:Int = 0;
	public var cur:Array<Float> = [0, 0, 0, 0, 0, 0, 0, 0];		//Values being edited
	public var orig:Array<Float> = [0, 0, 0, 0, 0, 0, 0, 0];	//Values in the file
	public var present:Array<Bool> = [false, false, false, false, false, false, false, false];
	public var touchedFrame:Bool = false;	//Frame numbers added to a tag that had none
	public var pos:Int = 0;
	public var len:Int = 0;
	public var tag:String = '';

	public function new() {}

	public inline function framed():Bool
	{
		return present[4] || touchedFrame;
	}

	//Size of the frame canvas (frameWidth / frameHeight, or the size of the sprite if the tag has none)
	public function canvasW():Float
	{
		return (present[6] || touchedFrame) ? cur[6] : cur[2];
	}

	public function canvasH():Float
	{
		return (present[7] || touchedFrame) ? cur[7] : cur[3];
	}

	public function isDirty():Bool
	{
		if(touchedFrame) return true;
		for (i in 0...8) if(cur[i] != orig[i]) return true;
		return false;
	}

	//Same tag with only the changed numbers replaced
	public function newTag():String
	{
		var t:String = tag;
		for (i in 0...8)
		{
			if(present[i])
			{
				if(cur[i] != orig[i]) t = setAttr(t, ATTRS[i], fmt(cur[i]));
			}
			else if(i >= 4 && touchedFrame) t = addAttr(t, ATTRS[i], fmt(cur[i]));
		}
		return t;
	}

	public static function fmt(v:Float):String
	{
		if(v == Math.round(v)) return Std.string(Std.int(v));
		return Std.string(Math.round(v * 1000) / 1000);
	}

	static function setAttr(tag:String, name:String, value:String):String
	{
		var re:EReg = new EReg('(\\s' + name + '\\s*=\\s*["\'])([^"\']*)(["\'])', '');
		return re.map(tag, function(r:EReg):String return r.matched(1) + value + r.matched(3));
	}

	static function addAttr(tag:String, name:String, value:String):String
	{
		var at:Int = tag.lastIndexOf('/>');
		if(at < 0) at = tag.lastIndexOf('>');
		if(at < 0) return tag;
		return tag.substr(0, at) + ' ' + name + '="' + value + '"' + tag.substr(at);
	}

	public static function readAttr(tag:String, name:String):Null<Float>
	{
		var re:EReg = new EReg('\\s' + name + '\\s*=\\s*["\']([^"\']*)["\']', '');
		if(!re.match(tag)) return null;
		var v:Float = Std.parseFloat(re.matched(1));
		return Math.isNaN(v) ? 0 : v;
	}

	public static function readName(tag:String):String
	{
		var re:EReg = new EReg('\\sname\\s*=\\s*["\']([^"\']*)["\']', '');
		return re.match(tag) ? re.matched(1) : null;
	}
}

//One atlas: its xml text (kept as it is), its frames grouped by animation, and its png while it is needed
private class AtlasData
{
	public var key:String;
	public var label:String;
	public var raw:String = null;
	public var entries:Array<XFrame> = [];
	public var anims:Array<String> = [];
	public var animFrames:Map<String, Array<XFrame>> = new Map<String, Array<XFrame>>();
	public var sheet:BitmapData = null;
	var crops:Map<String, BitmapData> = new Map<String, BitmapData>();
	var sheetTried:Bool = false;

	public function new(key:String, label:String)
	{
		this.key = key;
		this.label = label;
	}

	public function loadXml():Bool
	{
		try { raw = Paths.getTextFromFile('images/' + key + '.xml'); }
		catch(e:Dynamic) { raw = null; }
		if(raw == null || raw.length == 0) return false;
		reparse();
		return entries.length > 0;
	}

	//Reads the tags of the text. Their position is kept, so saving can replace each one in place.
	public function reparse():Void
	{
		entries = [];
		anims = [];
		animFrames = new Map<String, Array<XFrame>>();

		var re:EReg = ~/<SubTexture\b[^>]*>/g;
		var numRe:EReg = ~/^(.*?)(\d+)$/;
		var p:Int = 0;
		while(p < raw.length && re.matchSub(raw, p))
		{
			var mp = re.matchedPos();
			var tag:String = re.matched(0);
			p = mp.pos + mp.len;

			var name:String = XFrame.readName(tag);
			if(name == null) continue;

			var f:XFrame = new XFrame();
			f.name = name;
			f.tag = tag;
			f.pos = mp.pos;
			f.len = mp.len;
			for (i in 0...XFrame.ATTRS.length)
			{
				var v:Null<Float> = XFrame.readAttr(tag, XFrame.ATTRS[i]);
				if(v != null)
				{
					f.cur[i] = v;
					f.orig[i] = v;
					f.present[i] = true;
				}
			}
			if(numRe.match(name))
			{
				f.prefix = numRe.matched(1);
				f.index = Std.parseInt(numRe.matched(2));
			}
			else f.prefix = name;
			entries.push(f);

			var list:Array<XFrame> = animFrames.get(f.prefix);
			if(list == null)
			{
				list = [];
				animFrames.set(f.prefix, list);
				anims.push(f.prefix);
			}
			list.push(f);
		}
		for (l in animFrames) l.sort(function(a:XFrame, b:XFrame):Int return a.index - b.index);
	}

	public function framesOf(anim:Int):Array<XFrame>
	{
		if(anim < 0 || anim >= anims.length) return [];
		return animFrames.get(anims[anim]);
	}

	public function dirtyCount():Int
	{
		var n:Int = 0;
		for (f in entries) if(f.isDirty()) n++;
		return n;
	}

	//A fresh copy of the png (not the one the game recolors)
	public function ensureSheet():Bool
	{
		if(sheet != null) return true;
		if(sheetTried) return false;
		sheetTried = true;
		try
		{
			#if (sys && MODS_ALLOWED)
			var p:String = Paths.modsImages(key);
			if(sys.FileSystem.exists(p)) sheet = BitmapData.fromFile(p);
			#end
			if(sheet == null)
			{
				var path:String = Paths.getPath('images/' + key + '.png', AssetType.IMAGE);
				if(OpenFlAssets.exists(path, AssetType.IMAGE)) sheet = OpenFlAssets.getBitmapData(path, false);
			}
		}
		catch(e:Dynamic) { trace('Alert XML editor: ' + e); }
		return sheet != null;
	}

	public function freeSheet():Void
	{
		for (c in crops) c.dispose();
		crops = new Map<String, BitmapData>();
		if(sheet != null) sheet.dispose();
		sheet = null;
		sheetTried = false;
	}

	//Pixels of a frame (x, y, width, height of its tag, as being edited)
	public function crop(f:XFrame):BitmapData
	{
		if(sheet == null) return null;
		var x:Int = Std.int(f.cur[0]);
		var y:Int = Std.int(f.cur[1]);
		var w:Int = Std.int(f.cur[2]);
		var h:Int = Std.int(f.cur[3]);
		if(w <= 0 || h <= 0 || x < 0 || y < 0) return null;

		var k:String = f.name + ':' + x + ',' + y + ',' + w + ',' + h;
		var c:BitmapData = crops.get(k);
		if(c != null) return c;

		var n:Int = 0;
		for (cc in crops) n++;
		if(n > 150)
		{
			for (old in crops) old.dispose();
			crops = new Map<String, BitmapData>();
		}

		c = new BitmapData(w, h, true, 0);
		c.copyPixels(sheet, new Rectangle(x, y, w, h), new Point(0, 0));
		crops.set(k, c);
		return c;
	}
}

package options;

#if desktop
import Discord.DiscordClient;
#end
import flash.text.TextField;
import flixel.FlxG;
import flixel.FlxSprite;
import flixel.addons.display.FlxGridOverlay;
import flixel.group.FlxGroup.FlxTypedGroup;
import flixel.math.FlxMath;
import flixel.text.FlxText;
import flixel.util.FlxColor;
import lime.utils.Assets;
import flixel.FlxSubState;
import flash.text.TextField;
import flixel.FlxG;
import flixel.FlxSprite;
import flixel.util.FlxSave;
import haxe.Json;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;
import flixel.util.FlxTimer;
import flixel.input.keyboard.FlxKey;
import flixel.graphics.FlxGraphic;
import Controls;

using StringTools;

class VisualsUISubState extends BaseOptionsMenu
{
	var noteSkinOption:Option;
	var splashSkinOption:Option;
	var skinPreview:SkinPreview;

	public function new()
	{
		title = 'Visuals and UI';
		rpcTitle = 'Visuals & UI Settings Menu'; //for Discord Rich Presence

		var noteSkins:Array<String> = SkinFolders.list(SkinFolders.NOTES);
		if(!noteSkins.contains(ClientPrefs.noteSkinName)) ClientPrefs.noteSkinName = 'Default';
		noteSkinOption = new Option('Note Skins:',
			"Select your prefered Note skin.",
			'noteSkinName',
			'string',
			'Default',
			noteSkins);
		addOption(noteSkinOption);
		noteSkinOption.onChange = function() skinPreview.swapSkin();

		var splashSkins:Array<String> = SkinFolders.list(SkinFolders.SPLASHES);
		if(!splashSkins.contains(ClientPrefs.splashSkinName)) ClientPrefs.splashSkinName = 'Default';
		splashSkinOption = new Option('Splash Skins:',
			"Select your prefered Note Splash skin.",
			'splashSkinName',
			'string',
			'Default',
			splashSkins);
		addOption(splashSkinOption);
		splashSkinOption.onChange = function() skinPreview.testSplash();

		var option:Option = new Option('Note Splashes',
			"If unchecked, hitting \"Sick!\" notes won't show particles.",
			'noteSplashes',
			'bool',
			true);
		addOption(option);

		var option:Option = new Option('Hold Covers',
			"If unchecked, hold notes won't show the cover effect while you hold them.",
			'holdCovers',
			'bool',
			true);
		addOption(option);

		var option:Option = new Option('Health Bar Lerp',
			"How fast the health bar slides to its new value. 0 = off (instant), higher = faster.",
			'healthBarLerp',
			'int',
			12);
		option.scrollSpeed = 8;
		option.minValue = 0;
		option.maxValue = 20;
		option.changeValue = 2;
		addOption(option);

		var option:Option = new Option('Hurt note transparency',
			"Allows you to customise how opaque the hurt notes are to allow you to read charts easier.",
			'hurtNoteAlpha',
			'percent',
			1);
		option.scrollSpeed = 1.6;
		option.minValue = 0.0;
		option.maxValue = 1;
		option.changeValue = 0.1;
		option.decimals = 1;
		addOption(option);

		var option:Option = new Option('Hide HUD',
			'If checked, hides most HUD elements.',
			'hideHud',
			'bool',
			false);
		addOption(option);
		
		var option:Option = new Option('Time Bar:',
			"What should the Time Bar display?",
			'timeBarType',
			'string',
			'Time Left',
			['Time Left', 'Time Elapsed', 'Song Name', 'Disabled']);
		addOption(option);

		var option:Option = new Option('Flashing Lights',
			"Uncheck this if you're sensitive to flashing lights!",
			'flashing',
			'bool',
			true);
		addOption(option);

		var option:Option = new Option('Camera Zooms',
			"If unchecked, the camera won't zoom in on a beat hit.",
			'camZooms',
			'bool',
			true);
		addOption(option);

		var option:Option = new Option('Score Text Zoom on Hit',
			"If unchecked, disables the Score text zooming\neverytime you hit a note.",
			'scoreZoom',
			'bool',
			true);
		addOption(option);

		var option:Option = new Option('Health Bar Transparency',
			'How much transparent should the health bar and icons be.',
			'healthBarAlpha',
			'percent',
			1);
		option.scrollSpeed = 1.6;
		option.minValue = 0.0;
		option.maxValue = 1;
		option.changeValue = 0.1;
		option.decimals = 1;
		addOption(option);
		
		#if !mobile
		var option:Option = new Option('FPS Counter',
			'If unchecked, hides FPS Counter.',
			'showFPS',
			'bool',
			true);
		addOption(option);
		option.onChange = onChangeFPSCounter;
		#end

		super();

		skinPreview = new SkinPreview();
		add(skinPreview);
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		if(skinPreview != null)
			skinPreview.show(curOption == noteSkinOption || curOption == splashSkinOption);
	}

	#if !mobile
	function onChangeFPSCounter()
	{
		if(Main.fpsVar != null)
			Main.fpsVar.visible = ClientPrefs.showFPS;
	}
	#end
}
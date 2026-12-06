package;

#if desktop
import Discord.DiscordClient;
#end

import flixel.FlxG;
import flixel.FlxObject;
import flixel.FlxSprite;
import flixel.FlxCamera;
import flixel.addons.transition.FlxTransitionableState;
import flixel.effects.FlxFlicker;
import flixel.group.FlxGroup.FlxTypedGroup;
import flixel.text.FlxText;
import flixel.math.FlxMath;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;
import flixel.util.FlxColor;
import lime.app.Application;
import Achievements;
import editors.MasterEditorMenu;
import flixel.input.keyboard.FlxKey;

using StringTools;

enum MainMenuColumn
{
    LEFT;
    CENTER;
    RIGHT;
}

class MainMenuState extends MusicBeatState
{
    public static var psychEngineVersion:String = '0.5.1';
    public static var curSelected:Int = 0;

    var curColumn:MainMenuColumn = CENTER;

    var menuItems:FlxTypedGroup<FlxSprite>;
    var leftItem:FlxSprite;
    var rightItem:FlxSprite;

    var optionShit:Array<String> = [
        'story_mode',
        'freeplay',
        #if MODS_ALLOWED 'mods', #end
        'credits'
    ];

    var leftOption:String = #if ACHIEVEMENTS_ALLOWED 'achievements' #else null #end;
    var rightOption:String = 'options';

    var magenta:FlxSprite;
    var camFollow:FlxObject;
    var camFollowPos:FlxObject;

    private var camGame:FlxCamera;
    private var camAchievement:FlxCamera;

    var debugKeys:Array<FlxKey>;
    var selectedSomethin:Bool = false;

    var timeNotMoving:Float = 0;
    var lastMouseX:Float = -1;
    var lastMouseY:Float = -1;

    override function create()
    {
        #if desktop
        DiscordClient.changePresence("In the Menus", null);
        #end

        debugKeys = ClientPrefs.copyKey(ClientPrefs.keyBinds.get('debug_1'));

        curSelected = 0;
        curColumn = CENTER;

        camGame = new FlxCamera();
        camAchievement = new FlxCamera();
        camAchievement.bgColor.alpha = 0;

        FlxG.cameras.reset(camGame);
        FlxG.cameras.add(camAchievement);
        FlxCamera.defaultCameras = [camGame];

        transIn = FlxTransitionableState.defaultTransIn;
        transOut = FlxTransitionableState.defaultTransOut;

        persistentUpdate = persistentDraw = true;

        var yScroll:Float = Math.max(0.25 - (0.05 * (optionShit.length - 4)), 0.1);

        var bg:FlxSprite = new FlxSprite(-80).loadGraphic(Paths.image('menuBG'));
        bg.scrollFactor.set(0, yScroll);
        bg.setGraphicSize(Std.int(bg.width * 1.175));
        bg.updateHitbox();
        bg.screenCenter();
        bg.antialiasing = ClientPrefs.globalAntialiasing;
        add(bg);

        camFollow = new FlxObject(0, 0, 1, 1);
        camFollowPos = new FlxObject(0, 0, 1, 1);
        add(camFollow);
        add(camFollowPos);

        magenta = new FlxSprite(-80).loadGraphic(Paths.image('menuDesat'));
        magenta.scrollFactor.set(0, yScroll);
        magenta.setGraphicSize(Std.int(magenta.width * 1.175));
        magenta.updateHitbox();
        magenta.screenCenter();
        magenta.visible = false;
        magenta.antialiasing = ClientPrefs.globalAntialiasing;
        magenta.color = 0xFFfd719b;
        add(magenta);

        menuItems = new FlxTypedGroup<FlxSprite>();
        add(menuItems);

        for (i in 0...optionShit.length)
        {
            var offset:Float = 90 + ((4 - optionShit.length) * 70);
            createMenuItem(optionShit[i], 0, (i * 140) + offset, true);
        }

        if (leftOption != null)
            leftItem = createMenuItem(leftOption, 60, 490, false);

        if (rightOption != null)
        {
            rightItem = createMenuItem(rightOption, FlxG.width - 60, 490, false);
            rightItem.x -= rightItem.width;
        }

        FlxG.camera.follow(camFollowPos, null, 1);

        // Textos de version: izquierda (Psych Engine arriba, FNF abajo) y derecha (QT Plus Reborn arriba, QT Mod abajo), a la misma altura
        var versionShit:FlxText = new FlxText(12, FlxG.height - 44, 0, "Psych Engine v" + psychEngineVersion, 12);
        versionShit.scrollFactor.set();
        versionShit.setFormat("VCR OSD Mono", 16, FlxColor.WHITE, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
        add(versionShit);

        var fnfVersion:FlxText = new FlxText(12, FlxG.height - 24, 0, "Friday Night Funkin' v" + Application.current.meta.get('version'), 12);
        fnfVersion.scrollFactor.set();
        fnfVersion.setFormat("VCR OSD Mono", 16, FlxColor.WHITE, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
        add(fnfVersion);

        var qtPlusVersion:FlxText = new FlxText(0, FlxG.height - 44, 0, "QT Plus Reborn - v2.1", 12);
        qtPlusVersion.scrollFactor.set();
        qtPlusVersion.setFormat("VCR OSD Mono", 16, FlxColor.WHITE, RIGHT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
        qtPlusVersion.x = FlxG.width - 12 - qtPlusVersion.width;
        add(qtPlusVersion);

        var qtVersion:FlxText = new FlxText(0, FlxG.height - 24, 0, "QT Mod - v2.2", 12);
        qtVersion.scrollFactor.set();
        qtVersion.setFormat("VCR OSD Mono", 16, FlxColor.WHITE, RIGHT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
        qtVersion.x = FlxG.width - 12 - qtVersion.width;
        add(qtVersion);

        // Use the operating system's mouse cursor instead of the game's one
        FlxG.mouse.useSystemCursor = true;
        FlxG.mouse.visible = false;

        changeItem();

        #if ACHIEVEMENTS_ALLOWED
        Achievements.loadAchievements();

        var leDate = Date.now();

        if (leDate.getDay() == 5 && leDate.getHours() >= 18)
        {
            var achieveID:Int = Achievements.getAchievementIndex('friday_night_play');

            if (achieveID >= 0 && !Achievements.isAchievementUnlocked(Achievements.achievementsStuff[achieveID][2]))
            {
                Achievements.achievementsMap.set(Achievements.achievementsStuff[achieveID][2], true);
                giveAchievement();
                ClientPrefs.saveSettings();
            }
        }
        #end

        super.create();
    }

    function createMenuItem(name:String, x:Float, y:Float, centered:Bool):FlxSprite
    {
        var item:FlxSprite = new FlxSprite(x, y);

        item.frames = Paths.getSparrowAtlas('mainmenu/menu_' + name);

        // Los botones centrales utilizan basic / white.
        // Achievements y Options utilizan idle / selected.
        var idlePrefix:String = name + " idle";
        var selectedPrefix:String = name + " selected";

        if (name == 'story_mode' || name == 'freeplay' || name == 'mods' || name == 'credits')
        {
            idlePrefix = name + " basic";
            selectedPrefix = name + " white";
        }

        item.animation.addByPrefix('idle', idlePrefix, 24);
        item.animation.addByPrefix('selected', selectedPrefix, 24);

        item.animation.play('idle');

        item.antialiasing = ClientPrefs.globalAntialiasing;
        item.scrollFactor.set();
        item.updateHitbox();

        if (centered)
        {
            item.screenCenter(X);
            item.ID = menuItems.length;
            menuItems.add(item);
        }
        else
        {
            item.ID = -1;
            add(item);
        }

        return item;
    }

    #if ACHIEVEMENTS_ALLOWED
    function giveAchievement()
    {
        add(new AchievementObject('friday_night_play', camAchievement));
        FlxG.sound.play(Paths.sound('confirmMenu'), 0.7);
        trace('Giving achievement "friday_night_play"');
    }
    #end

    override function update(elapsed:Float)
    {
        if (FlxG.sound.music.volume < 0.8)
            FlxG.sound.music.volume += 0.5 * FlxG.elapsed;

        var lerpVal:Float = CoolUtil.boundTo(elapsed * 7.5, 0, 1);

        camFollowPos.setPosition(
            FlxMath.lerp(camFollowPos.x, camFollow.x, lerpVal),
            FlxMath.lerp(camFollowPos.y, camFollow.y, lerpVal)
        );

        if (!selectedSomethin)
        {
            if (controls.UI_UP_P)
                changeItem(-1);

            if (controls.UI_DOWN_P)
                changeItem(1);

            var mouseMoved:Bool = (
                FlxG.mouse.screenX != lastMouseX ||
                FlxG.mouse.screenY != lastMouseY
            );

            if (mouseMoved || FlxG.mouse.justPressed)
            {
                FlxG.mouse.visible = true;
                timeNotMoving = 0;

                lastMouseX = FlxG.mouse.screenX; //posicion en pantalla: no cambia cuando la camara se mueve
                lastMouseY = FlxG.mouse.screenY;
            }
            else
            {
                timeNotMoving += elapsed;

                if (timeNotMoving > 2)
                    FlxG.mouse.visible = false;
            }

            var hoveredItem:FlxSprite = null;

            if (FlxG.mouse.visible)
            {
                if (leftItem != null && FlxG.mouse.overlaps(leftItem))
                    hoveredItem = leftItem;
                else if (rightItem != null && FlxG.mouse.overlaps(rightItem))
                    hoveredItem = rightItem;
                else
                {
                    for (item in menuItems)
                    {
                        if (FlxG.mouse.overlaps(item))
                        {
                            hoveredItem = item;
                            break;
                        }
                    }
                }
            }

            // The hovered button only takes the selection when the mouse MOVES (or clicks).
            // If the mouse stays still over a button, the keyboard can still change the selection.
            if (hoveredItem != null && (mouseMoved || FlxG.mouse.justPressed))
            {
                if (selectHoveredItem(hoveredItem))
                    changeItem(0, mouseMoved); // plays the scroll sound when hovering
            }

            switch (curColumn)
            {
                case CENTER:
                    if (controls.UI_LEFT_P && leftItem != null)
                    {
                        curColumn = LEFT;
                        changeItem();
                    }
                    else if (controls.UI_RIGHT_P && rightItem != null)
                    {
                        curColumn = RIGHT;
                        changeItem();
                    }

                case LEFT:
                    if (controls.UI_RIGHT_P)
                    {
                        curColumn = CENTER;
                        changeItem();
                    }

                case RIGHT:
                    if (controls.UI_LEFT_P)
                    {
                        curColumn = CENTER;
                        changeItem();
                    }
            }

            if (controls.BACK)
            {
                selectedSomethin = true;
                FlxG.mouse.visible = false;

                FlxG.sound.play(Paths.sound('cancelMenu'));
                MusicBeatState.switchState(new TitleState());
            }

            if (controls.ACCEPT || (FlxG.mouse.justPressed && hoveredItem != null))
            {
                var item:FlxSprite = getSelectedItem();
                var option:String = getSelectedOption();

                selectedSomethin = true;
                FlxG.mouse.visible = false;

                FlxG.sound.play(Paths.sound('confirmMenu'));

                if (ClientPrefs.flashing)
                    FlxFlicker.flicker(magenta, 1.1, 0.15, false);

                FlxFlicker.flicker(item, 1, 0.06, false, false, function(flick:FlxFlicker)
                {
                    switch (option)
                    {
                        case 'story_mode':
                            MusicBeatState.switchState(new StoryMenuState());

                        case 'freeplay':
                            MusicBeatState.switchState(new FreeplayState());

                        #if MODS_ALLOWED
                        case 'mods':
                            MusicBeatState.switchState(new ModsMenuState());
                        #end

                        case 'achievements':
                            MusicBeatState.switchState(new AchievementsMenuState());

                        case 'credits':
                            MusicBeatState.switchState(new CreditsState());

                        case 'options':
                            LoadingState.loadAndSwitchState(new options.OptionsState());
                    }
                });

                menuItems.forEach(function(spr:FlxSprite)
                {
                    if (spr != item)
                        FlxTween.tween(spr, {alpha: 0}, 0.4, {ease: FlxEase.quadOut});
                });

                if (leftItem != null && leftItem != item)
                    FlxTween.tween(leftItem, {alpha: 0}, 0.4, {ease: FlxEase.quadOut});

                if (rightItem != null && rightItem != item)
                    FlxTween.tween(rightItem, {alpha: 0}, 0.4, {ease: FlxEase.quadOut});
            }

            #if desktop
            else if (FlxG.keys.anyJustPressed(debugKeys))
            {
                selectedSomethin = true;
                FlxG.mouse.visible = false;
                MusicBeatState.switchState(new MasterEditorMenu());
            }
            #end
        }

        super.update(elapsed);

        menuItems.forEach(function(spr:FlxSprite)
        {
            spr.screenCenter(X);
        });
    }

    function selectHoveredItem(item:FlxSprite):Bool
    {
        if (item == leftItem)
        {
            if (curColumn == LEFT) return false;
            curColumn = LEFT;
        }
        else if (item == rightItem)
        {
            if (curColumn == RIGHT) return false;
            curColumn = RIGHT;
        }
        else
        {
            if (curColumn == CENTER && curSelected == item.ID) return false;
            curColumn = CENTER;
            curSelected = item.ID;
        }
        return true;
    }

    override function destroy()
    {
        // Give the game's own cursor back to the other states
        FlxG.mouse.useSystemCursor = false;
        super.destroy();
    }

    function getSelectedItem():FlxSprite
    {
        switch (curColumn)
        {
            case CENTER:
                return menuItems.members[curSelected];

            case LEFT:
                return leftItem;

            case RIGHT:
                return rightItem;
        }
    }

    function getSelectedOption():String
    {
        switch (curColumn)
        {
            case CENTER:
                return optionShit[curSelected];

            case LEFT:
                return leftOption;

            case RIGHT:
                return rightOption;
        }
    }

    function changeItem(change:Int = 0, playSound:Bool = false)
    {
        if (change != 0)
            curColumn = CENTER;

        curSelected = FlxMath.wrap(curSelected + change, 0, optionShit.length - 1);

        menuItems.forEach(function(spr:FlxSprite)
        {
            spr.animation.play('idle');
            spr.centerOffsets();
        });

        if (leftItem != null)
        {
            leftItem.animation.play('idle');
            leftItem.centerOffsets();
        }

        if (rightItem != null)
        {
            rightItem.animation.play('idle');
            rightItem.centerOffsets();
        }

        var selectedItem:FlxSprite = getSelectedItem();

        selectedItem.animation.play('selected');
        selectedItem.centerOffsets();

        camFollow.setPosition(
            selectedItem.getGraphicMidpoint().x,
            selectedItem.getGraphicMidpoint().y
        );

        if (change != 0 || playSound)
            FlxG.sound.play(Paths.sound('scrollMenu'));
    }
}
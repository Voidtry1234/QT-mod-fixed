package;

// Scripts Lua embebidos en el ejecutable. Se cargan desde PlayState con
// new FunkinLua('embedded/NombreDelScript.lua', EmbeddedScripts.nombre)
class EmbeddedScripts
{
	public static var sawbladeMechanicHell:String = "--new dodge system Made By EDWHAK_KB
--Credit me if You use this

local dodgeTiming = 0.2
local dodgeCooldown = 0.030
local dodgingC = false
local canDodgeC = true
local dodgingN = false
local canDodgeN = true
local dodgingS = false
local canDodgeS = true
Damage = 0.4
instakill = false
local hits = 0 --maximum hits = 4
local beHit = true
local maxHits = 4
local limitHits = 4
local FalseDodge = false
local falsedodging = false

function onEvent(name, v1, v2)
	if name == 'Godination_Alert_Poss' then
		--kiby
		setProperty('warning.x', 875)
		setProperty('warn.x', 770)
		setProperty('alerting.x', 720)
		setProperty('warned.x', 720)
		setProperty('alertation.x', 890)
		setProperty('alertationQ.x', 890)
		--ktb
		setProperty('warnad.x', 75)
		setProperty('caution.x', -20)
		setProperty('Hellish.x', -70)
		setProperty('Hellishing.x', -70)
		setProperty('alertationH.x', 40)
		setProperty('alertationQH.x', 40)
	end
	if name == 'KB_Alerts_Yellow' then
		if v1 == '1' then
			doWarning()
		end
		if v1 == '2' then
			doWarningDuo()
		end
		if v1 == '3' then
			doWarningTriple()
		end
		if v1 == '4' then
			doWarningQuadruple()
		end
		if v1 == '5' then
			doWarningQuintuple()
		end
		if v1 == '6' then
			doWarningSextuple()
		end
		if v2 == 'yes' then
			setProperty('SawBlade1.alpha', 1)
			objectPlayAnimation('SawBlade1', 'Preparing', true);
		end
	end
	if name == 'KB_Alerts_Red' then
		if v1 == '1' then
			FdoWarning()
		end
		if v1 == '2' then
			FdoWarningDuo()
		end
		if v1 == '3' then
			FdoWarningTriple()
		end
		if v1 == '4' then
			FdoWarningQuadruple()
		end
		if v1 == '5' then
			FdoWarningQuintuple()
		end
		if v1 == '6' then
			FdoWarningSextuple()
		end
		if v2 == 'yes' then
			setProperty('SawBlade1.alpha', 1)
			objectPlayAnimation('SawBlade1', 'Preparing', true);
		end
	end
	if name == 'KB_Alerts_Godi' then
		--value1 = alerta amarilla (1 a 6), value2 = alerta hell (1 a 6). Suenan y salen a la vez.
		--Salen en su posicion normal (el medio) o donde las haya movido Godination_Alert_Poss
		doGodiAlerts(v1, v2)
	end
	if name == 'KB_Alerts_Blue' then
		if v1 == '1' then
			doBWarning()
		end
		if v1 == '2' then
			doBWarningDuo()
		end
		if v1 == '3' then
			doBWarningTriple()
		end
		if v1 == '4' then
			doBWarningQuadruple()
		end
		if v2 == 'yes' then
			setProperty('SawBlade1.alpha', 1)
			objectPlayAnimation('SawBlade1', 'Preparing', true);
		end
	end
	if name == 'KB_AttacksC' then
		if v1 == '1' then
			doAttack()
			setProperty('SawBlade1.alpha', 0)
		end
		if v1 == '2' then
			doAttackDuo()
			setProperty('SawBlade1.alpha', 0)
		end
		if v1 == '3' then
			doAttackTriple()
			setProperty('SawBlade1.alpha', 0)
		end
		if v1 == '4' then
			doAttackQuadruple()
			setProperty('SawBlade1.alpha', 0)
		end
		if v1 == '5' then
			doAttackQuintuple()
			setProperty('SawBlade1.alpha', 0)
		end
		if v2 == 'yes' then
			instakill = true
		end
		if v2 == 'no' then
			instakill = false
		end
	end
	if name == 'KB_AttacksN' then
		if v1 == '1' then
			FdoAttack()
			setProperty('SawBlade1.alpha', 0)
		end
		if v1 == '2' then
			FdoAttackDuo()
			setProperty('SawBlade1.alpha', 0)
		end
		if v1 == '3' then
			FdoAttackTriple()
			setProperty('SawBlade1.alpha', 0)
		end
		if v1 == '4' then
			FdoAttackQuadruple()
			setProperty('SawBlade1.alpha', 0)
		end
		if v1 == '5' then
			FdoAttackQuintuple()
			setProperty('SawBlade1.alpha', 0)
		end
		if v2 == 'yes' then
			instakill = true
		end
		if v2 == 'no' then
			instakill = false
		end
	end
	if name == 'KB_AttacksSPACE' then
		if v1 == '1' then
			SdoAttack()
			setProperty('SawBlade1.alpha', 0)
		end
		if v1 == '2' then
			SdoAttackDuo()
			setProperty('SawBlade1.alpha', 0)
		end
		if v1 == '3' then
			SdoAttackTriple()
			setProperty('SawBlade1.alpha', 0)
		end
		if v1 == '4' then
			SdoAttackQuadruple()
			setProperty('SawBlade1.alpha', 0)
		end
		if v1 == '5' then
			SdoAttackQuintuple()
			setProperty('SawBlade1.alpha', 0)
		end
		if v2 == 'yes' then
			instakill = true
		end
		if v2 == 'no' then
			instakill = false
		end
	end
	if name == 'KB_Attacks_Blue' then
		FalseDodge = true
		if v1 == '1' then
			doBAttack()
			setProperty('SawBlade1.alpha', 0)
		end
		if v1 == '2' then
			doBAttackDuo()
			setProperty('SawBlade1.alpha', 0)
		end
		if v1 == '3' then
			doBAttackTriple()
			setProperty('SawBlade1.alpha', 0)
		end
		if v1 == '4' then
			doBAttackQuadruple()
			setProperty('SawBlade1.alpha', 0)
		end
		if v2 == 'yes' then
			instakill = true
		end
		if v2 == 'no' then
			instakill = false
		end
	end
    if name == '1-DodgeYSingle' then
        Sbeat0 = curBeat+1
		Sbeat1 = curBeat+2
		Sbeat2 = curBeat+3

		if v1 == 'true' then
			instakill = true
		end
    end
    if name == '2-DodgeYDuo' then
		Dbeat0 = curBeat+1
		Dbeat1 = curBeat+2
		Dbeat2 = curBeat+3
        Dbeat3 = curBeat+4

		if v1 == 'true' then
			instakill = true
		end
	end
    if name == '3-DodgeYTriple' then
		Tbeat0 = curBeat+1
		Tbeat1 = curBeat+2
		Tbeat2 = curBeat+3
        Tbeat3 = curBeat+4
		Tbeat4 = curBeat+5
		Tbeat5 = curBeat+6
        Tbeat6 = curBeat+7

		if v1 == 'true' then
			instakill = true
		end
	end
    if name == '4-DodgeYQuadruple' then
		Qbeat0 = curBeat+1
		Qbeat1 = curBeat+2
		Qbeat2 = curBeat+3
        Qbeat3 = curBeat+4
		Qbeat4 = curBeat+5
		Qbeat5 = curBeat+6
        Qbeat6 = curBeat+7
        Qbeat7 = curBeat+8

		if v1 == 'true' then
			instakill = true
		end
	end
	if name == '5-DodgeYQuintuple' then
		QNbeat0 = curBeat+1
		QNbeat1 = curBeat+2
		QNbeat2 = curBeat+3
        QNbeat3 = curBeat+4
		QNbeat4 = curBeat+5
		QNbeat5 = curBeat+6
        QNbeat6 = curBeat+7
        QNbeat7 = curBeat+8
		QNbeat8 = curBeat+9
		QNbeat9 = curBeat+10

		if v1 == 'true' then
			instakill = true
		end
	end
    if name == '6-DodgeYTripleFast' then
		TFbeat0 = curBeat+1
		TFbeat1 = curBeat+2
		TFbeat2 = curBeat+3
        TFbeat3 = curBeat+4
		TFbeat4 = curBeat+5

		if v1 == 'true' then
			instakill = true
		end
	end
    if name == '7-DodgeYQuadFast' then
		QFbeat0 = curBeat+1
		QFbeat1 = curBeat+2
		QFbeat2 = curBeat+3
        QFbeat3 = curBeat+4
		QFbeat4 = curBeat+5
        QFbeat5 = curBeat+6

		if v1 == 'true' then
			instakill = true
		end
	end
    if name == '8-DodgeYQuinFast' then
		QNFbeat0 = curBeat+1
		QNFbeat1 = curBeat+2
		QNFbeat2 = curBeat+3
        QNFbeat3 = curBeat+4
		QNFbeat4 = curBeat+5
        QNFbeat5 = curBeat+6
        QNFbeat6 = curBeat+7

		if v1 == 'true' then
			instakill = true
		end
	end
	if name == '9-FastBladeS' then
        SFbeat0 = curBeat+1
		SFbeat1 = curBeat+2

		if v1 == 'true' then
			instakill = true
		end
    end
    if name == '10-FastBladeD' then
		DFbeat0 = curBeat+1
		DFbeat1 = curBeat+2
		DFbeat2 = curBeat+3

		if v1 == 'true' then
			instakill = true
		end
	end
    if name == '11-FastBladeT' then
		TFSbeat0 = curBeat+1
		TFSbeat1 = curBeat+2
		TFSbeat2 = curBeat+3
        TFSbeat3 = curBeat+4

		if v1 == 'true' then
			instakill = true
		end
	end
    if name == '12-FastBladeQ' then
		QFSbeat0 = curBeat+1
		QFSbeat1 = curBeat+2
		QFSbeat2 = curBeat+3
        QFSbeat3 = curBeat+4
		QFSbeat4 = curBeat+5

		if v1 == 'true' then
			instakill = true
		end
	end
end

function onCreatePost()

    --SAWBLADE THING

	makeAnimatedLuaSprite('kill', 'attackv6', -2770, 630)
	addAnimationByPrefix('kill', 'fire', 'kb_attack_animation_fire', 24, false)
    scaleObject('kill', 1.15, 1.15)
	addLuaSprite('kill', true)
	setProperty('kill.alpha', 0)

    --PREPARE ANIMATION

	makeAnimatedLuaSprite('SawBlade1', 'attackv6Prepare', -820, 650)
    addAnimationByPrefix('SawBlade1', 'Preparing', 'kb_attack_animation_prepare', 20, false)
	scaleObject('SawBlade1', 1.15, 1.15)
    addLuaSprite('SawBlade1', true)
    setProperty('SawBlade1.alpha', 0)

	--HITS SHITS

	makeAnimatedLuaSprite('Lifehit', 'hit', 610, 79)
    addAnimationByPrefix('Lifehit', 'low', 'Hit-Low', 20, false)
	addAnimationByPrefix('Lifehit', 'quad', 'Hit-quarter', 20, false)
	addAnimationByPrefix('Lifehit', 'half', 'Hit-half', 20, false)
	scaleObject('Lifehit', 0.5, 0.5)
	setObjectCamera('Lifehit', 'camHUD')
    addLuaSprite('Lifehit', true)
    setProperty('Lifehit.alpha', 0)
	if not downscroll then
		setProperty('Lifehit.y', 640)
	end

	--SINGLE ALERT

	makeAnimatedLuaSprite('warning', 'hazard/qt-port/godination/attack_alert_YELLOW', 475, 180)
	addAnimationByPrefix('warning', 'alert', 'kb_attack_animation_alert-single', 24, false)
	scaleObject('warning', 1.4, 1.4)
	updateHitbox('warning')
	setObjectCamera('warning', 'camHUD')
	addLuaSprite('warning', true)
	setProperty('warning.alpha', 0)

    --DUO ALERT

    makeAnimatedLuaSprite('warn', 'hazard/qt-port/godination/attack_alert_YELLOW', 375, 100)
    addAnimationByPrefix('warn', 'alertdouble', 'kb_attack_animation_alert-double', 24, false)
	scaleObject('warn', 1.4, 1.4)
	updateHitbox('warn')
	setObjectCamera('warn', 'other')
	addLuaSprite('warn', true)
	setProperty('warn.alpha', 0)
	setProperty('warn.x', 370)
	setProperty('warn.y', 160)

    --TRIPLE ALERT

    makeAnimatedLuaSprite('alerting', 'hazard/qt-port/godination/attack_alert_YELLOW', 375, 100)
	addAnimationByPrefix('alerting', 'alerttriple', 'kb_attack_animation_alert-triple', 24, false)
	scaleObject('alerting', 1.4, 1.4)
	updateHitbox('alerting')
	setObjectCamera('alerting', 'camHUD')
	addLuaSprite('alerting', true)
	setProperty('alerting.alpha', 0)
	setProperty('alerting.x', 320)
	setProperty('alerting.y', 120)

    --QUADRUPLE ALERT

	makeAnimatedLuaSprite('warned', 'hazard/qt-port/godination/attack_alert_YELLOW', 375, 100)
	addAnimationByPrefix('warned', 'alertquad', 'kb_attack_animation_alert-quad', 24, false)
	scaleObject('warned', 1.4, 1.4)
	updateHitbox('warned')
	setObjectCamera('warned', 'hud')
	addLuaSprite('warned', true)
	setProperty('warned.alpha', 0)
	setProperty('warned.x', 320)
	setProperty('warned.y', 130)

    --QUINTUPLE ALERT (misma posicion que la sextuple)

    makeAnimatedLuaSprite('alertationQ', 'hazard/qt-port/godination/attack_alert_YELLOW', 375, 100)
	addAnimationByPrefix('alertationQ', 'alertquin', 'Attack_alert-QN', 24, false)
	scaleObject('alertationQ', 1.4, 1.4)
	updateHitbox('alertationQ')
	setObjectCamera('alertationQ', 'camHUD')
	addLuaSprite('alertationQ', true)
	setProperty('alertationQ.alpha', 0)
	setProperty('alertationQ.x', 490)
	setProperty('alertationQ.y', 170)

    --SEXTUPLE ALERT (DS)

    makeAnimatedLuaSprite('alertation', 'hazard/qt-port/godination/attack_alert_YELLOW', 375, 100)
	addAnimationByPrefix('alertation', 'alertsext', 'Attack_alert-DS', 24, false)
	scaleObject('alertation', 1.4, 1.4)
	updateHitbox('alertation')
	setObjectCamera('alertation', 'camHUD')
	addLuaSprite('alertation', true)
	setProperty('alertation.alpha', 0)
	setProperty('alertation.x', 490)
	setProperty('alertation.y', 170)

	--SINGLE ALERT

	makeAnimatedLuaSprite('warnad', 'hazard/qt-port/godination/attack_alert_HELL', 475, 180)
	addAnimationByPrefix('warnad', 'alertated', 'kb_attack_animation_alert-single', 24, false)
	scaleObject('warnad', 1.4, 1.4)
	updateHitbox('warnad')
	setObjectCamera('warnad', 'camHUD')
	addLuaSprite('warnad', true)
	setProperty('warnad.alpha', 0)

    --DUO ALERT

	makeAnimatedLuaSprite('caution', 'hazard/qt-port/godination/attack_alert_HELL', 375, 100)
	addAnimationByPrefix('caution', 'Dualed', 'kb_attack_animation_alert-double', 24, false)
	scaleObject('caution', 1.4, 1.4)
	updateHitbox('caution')
	setObjectCamera('caution', 'hud')
	addLuaSprite('caution', true)
	setProperty('caution.alpha', 0)
	setProperty('caution.x', 370)
	setProperty('caution.y', 160)

    --TRIPLE ALERT

	makeAnimatedLuaSprite('Hellish', 'hazard/qt-port/godination/attack_alert_HELL', 375, 100)
	addAnimationByPrefix('Hellish', 'alerttripleY', 'kb_attack_animation_alert-triple', 24, false)
	scaleObject('Hellish', 1.4, 1.4)
	updateHitbox('Hellish')
	setObjectCamera('Hellish', 'camHUD')
	addLuaSprite('Hellish', true)
	setProperty('Hellish.alpha', 0)
	setProperty('Hellish.x', 320)
	setProperty('Hellish.y', 120)

    --QUADRUPLE ALERT

	makeAnimatedLuaSprite('Hellishing', 'hazard/qt-port/godination/attack_alert_HELL', 375, 100)
	addAnimationByPrefix('Hellishing', 'alertquadY', 'kb_attack_animation_alert-quad', 24, false)
	scaleObject('Hellishing', 1.4, 1.4)
	updateHitbox('Hellishing')
	setObjectCamera('Hellishing', 'hud')
	addLuaSprite('Hellishing', true)
	setProperty('Hellishing.alpha', 0)
	setProperty('Hellishing.x', 320)
	setProperty('Hellishing.y', 130)

	--QUINTUPLE ALERT (misma posicion que la sextuple)

	makeAnimatedLuaSprite('alertationQH', 'hazard/qt-port/godination/attack_alert_HELL', 375, 100)
	addAnimationByPrefix('alertationQH', 'alertquin', 'Attack_alert-QN', 24, false)
	scaleObject('alertationQH', 1.4, 1.4)
	updateHitbox('alertationQH')
	setObjectCamera('alertationQH', 'camHUD')
	addLuaSprite('alertationQH', true)
	setProperty('alertationQH.alpha', 0)
	setProperty('alertationQH.x', 490)
	setProperty('alertationQH.y', 170)

	--SEXTUPLE ALERT (DS)

	makeAnimatedLuaSprite('alertationH', 'hazard/qt-port/godination/attack_alert_HELL', 375, 100)
	addAnimationByPrefix('alertationH', 'alertsext', 'Attack_alert-DS', 24, false)
	scaleObject('alertationH', 1.4, 1.4)
	updateHitbox('alertationH')
	setObjectCamera('alertationH', 'camHUD')
	addLuaSprite('alertationH', true)
	setProperty('alertationH.alpha', 0)
	setProperty('alertationH.x', 490)
	setProperty('alertationH.y', 170)

	--BLUE ALERTS

	makeAnimatedLuaSprite('Single', 'hazard/qt-port/godination/attack_alert_BLUE', 475, 180)
	addAnimationByPrefix('Single', 'alert', 'kb_attack_animation_alert-single', 24, false)
	scaleObject('Single', 1.4, 1.4)
	updateHitbox('Single')
	setObjectCamera('Single', 'hud')
	addLuaSprite('Single', true)
	setProperty('Single.alpha', 0)

    makeAnimatedLuaSprite('Double', 'hazard/qt-port/godination/attack_alert_BLUE', 375, 100)
	addAnimationByPrefix('Double', 'alert2', 'kb_attack_animation_alert-double', 24, false)
	scaleObject('Double', 1.4, 1.4)
	updateHitbox('Double')
	setObjectCamera('Double', 'hud')
	addLuaSprite('Double', true)
	setProperty('Double.alpha', 0)
    setProperty('Double.x', 370)
	setProperty('Double.y', 160)

    makeAnimatedLuaSprite('Trip', 'hazard/qt-port/godination/attack_alert_BLUE', 375, 100)
	addAnimationByPrefix('Trip', 'alert3', 'kb_attack_animation_alert-triple', 24, false)
	scaleObject('Trip', 1.4, 1.4)
	updateHitbox('Trip')
	setObjectCamera('Trip', 'hud')
	addLuaSprite('Trip', true)
	setProperty('Trip.alpha', 0)
    setProperty('Trip.x', 320)
	setProperty('Trip.y', 120)

    makeAnimatedLuaSprite('Quad', 'hazard/qt-port/godination/attack_alert_BLUE', 375, 100)
	addAnimationByPrefix('Quad', 'alert4', 'kb_attack_animation_alert-quad', 24, false)
	scaleObject('Quad', 1.4, 1.4)
	updateHitbox('Quad')
	setObjectCamera('Quad', 'hud')
	addLuaSprite('Quad', true)
	setProperty('Quad.alpha', 0)
    setProperty('Quad.x', 320)
	setProperty('Quad.y', 130)

end

function dodgeC()
    dodgingC = true
    canDodgeC = false
	falsedodging = true

    characterPlayAnim('bf', 'dodge', true)
    setProperty('boyfriend.specialAnim', true)
    playSound('dodge01')

    runTimer('dodgeC', dodgeTiming)
	runTimer('dodgingC', 0.25)
	runTimer('dodgingCB', 0.25)
end

function dodgeN()
    dodgingN = true
    canDodgeN = false
	falsedodging = true

    playSound('dodge01')

    runTimer('dodgeN', dodgeTiming)
	runTimer('dodgingN', 0.25)
	runTimer('dodgingNB', 0.25)
end

function dodgeS()
    dodgingS = true
    canDodgeS = false
	falsedodging = true

	characterPlayAnim('bf', 'dodge', true)
    setProperty('boyfriend.specialAnim', true)
    playSound('dodge01')

    runTimer('dodgeS', dodgeTiming)
	runTimer('dodgingS', 0.25)
	runTimer('dodgingSB', 0.25)
end

function onUpdate(elapsed)

	--HITS SYSTEM VISUALS

	if beHit then
		if hits == 1 then
			limitHits = 3
			setProperty('Lifehit.alpha', 1)
			objectPlayAnimation('Lifehit', 'low', false);
		elseif hits == 2 then
			limitHits = 2
			objectPlayAnimation('Lifehit', 'quad', false);
			setProperty('Lifehit.alpha', 1)
		elseif hits == 3 then
			limitHits = 1
			objectPlayAnimation('Lifehit', 'half', false);
			setProperty('Lifehit.alpha', 1)
		end
	end

	--BF SHITS

	if getProperty('health') <= .71 and hits == 1 then
		setProperty('iconP1.animation.curAnim.curFrame', 1)
	else
		setProperty('iconP1.animation.curAnim.curFrame', 0)
	end

	if getProperty('health') <= .63 and limitHits == 3 then
		setProperty('health', -1)
	end

	if getProperty('health') <= .90 and hits == 2 then
		setProperty('iconP1.animation.curAnim.curFrame', 1)
	else
		setProperty('iconP1.animation.curAnim.curFrame', 0)
	end

	if getProperty('health') <= .78 and limitHits == 2 then
		setProperty('health', -1)
	end

	if getProperty('health') <= 1.15 and hits == 3 then
		setProperty('iconP1.animation.curAnim.curFrame', 1)
	else
		setProperty('iconP1.animation.curAnim.curFrame', 0)
	end

	if getProperty('health') <= 1.1 and limitHits == 1 then
		setProperty('health', -1)
	end

	--DODGE MECHANIC FUNCTION

    if getPropertyFromClass('flixel.FlxG', 'keys.justPressed.C') and not dodgingC and canDodgeC and not botPlay then
        dodgeC()
    end
	if getPropertyFromClass('flixel.FlxG', 'keys.justPressed.N') and not dodgingN and canDodgeN and not botPlay then
        dodgeN()
    end
	if getPropertyFromClass('flixel.FlxG', 'keys.justPressed.SPACE') and not dodgingS and canDodgeS and not botPlay then
        dodgeS()
    end
end

function onTimerCompleted(tag)
    if tag == 'dodgeC' then
        characterDance('bf')

        runTimer('dodgeCooldownC', dodgeCooldown)
	elseif tag == 'dodgeN' then
		characterDance('bf')

		runTimer('dodgeCooldownN', dodgeCooldown)
	elseif tag == 'dodgeS' then
		characterDance('bf')

		runTimer('dodgeCooldownS', dodgeCooldown)
    elseif tag == 'dodgingC' then
        dodgingC = false
	elseif tag == 'dodgingN' then
        dodgingN = false
	elseif tag == 'dodgingS' then
        dodgingS = false
	elseif tag == 'dodgingNB' then
        falsedodging = false
	elseif tag == 'dodgingCB' then
        falsedodging = false
	elseif tag == 'dodgeCooldownC' then
        canDodgeC = true
	elseif tag == 'dodgeCooldownN' then
        canDodgeN = true
	elseif tag == 'dodgeCooldownS' then
        canDodgeS = true
    elseif tag == 'checkDodging' then
        if canDodgeC and not DodgingC and not botPlay then
            setProperty('health', getProperty('health') - Damage)
            characterPlayAnim('bf', 'hurt', true)
			setProperty('boyfriend.specialAnim', true)
			if beHit then
				hits = hits+1
				setProperty('Lifehit.alpha', 1)
			end
            if instakill then
                setProperty('health', -1)
            end
			if hits > maxHits then
				setProperty('health', -1)
			end
        end
	elseif tag == 'checkDodging2' then
        if canDodgeC and not DodgingC and not botPlay then
            setProperty('health', getProperty('health') - Damage)
            characterPlayAnim('bf', 'hurt', true)
			setProperty('boyfriend.specialAnim', true)
			if beHit then
				hits = hits+1
				setProperty('Lifehit.alpha', 1)
			end
            if instakill then
                setProperty('health', -1)
            end
			if hits > maxHits then
				setProperty('health', -1)
			end
        end
	elseif tag == 'checkDodging3' then
        if canDodgeC and not DodgingC and not botPlay then
            setProperty('health', getProperty('health') - Damage)
            characterPlayAnim('bf', 'hurt', true)
			setProperty('boyfriend.specialAnim', true)
			if beHit then
				hits = hits+1
				setProperty('Lifehit.alpha', 1)
			end
            if instakill then
                setProperty('health', -1)
            end
			if hits > maxHits then
				setProperty('health', -1)
			end
        end
	elseif tag == 'checkDodging4' then
        if canDodgeC and not DodgingC and not botPlay then
            setProperty('health', getProperty('health') - Damage)
            characterPlayAnim('bf', 'hurt', true)
			setProperty('boyfriend.specialAnim', true)
			if beHit then
				hits = hits+1
				setProperty('Lifehit.alpha', 1)
			end
            if instakill then
                setProperty('health', -1)
            end
			if hits > maxHits then
				setProperty('health', -1)
			end
        end
    elseif tag == 'checkdodgingF' then
        if canDodgeN and not dodgingN and not botPlay then
            setProperty('health', getProperty('health') - Damage)
			if beHit then
				hits = hits+1
				setProperty('Lifehit.alpha', 1)
			end
            if instakill then
                setProperty('health', -1)
            end
			if hits > maxHits then
				setProperty('health', -1)
			end
        end
	elseif tag == 'checkdodgingF2' then
        if canDodgeN and not dodgingN and not botPlay then
            setProperty('health', getProperty('health') - Damage)
			if beHit then
				hits = hits+1
				setProperty('Lifehit.alpha', 1)
			end
            if instakill then
                setProperty('health', -1)
            end
			if hits > maxHits then
				setProperty('health', -1)
			end
        end
	elseif tag == 'checkdodgingF3' then
        if canDodgeN and not dodgingN and not botPlay then
            setProperty('health', getProperty('health') - Damage)
			if beHit then
				hits = hits+1
				setProperty('Lifehit.alpha', 1)
			end
            if instakill then
                setProperty('health', -1)
            end
			if hits > maxHits then
				setProperty('health', -1)
			end
        end
	elseif tag == 'checkdodgingF4' then
        if canDodgeN and not dodgingN and not botPlay then
            setProperty('health', getProperty('health') - Damage)
			if beHit then
				hits = hits+1
				setProperty('Lifehit.alpha', 1)
			end
            if instakill then
                setProperty('health', -1)
            end
			if hits > maxHits then
				setProperty('health', -1)
			end
        end
	elseif tag == 'checkdodgingS' then
        if canDodgeS and not dodgingS and not botPlay then
            setProperty('health', getProperty('health') - Damage)
			if beHit then
				hits = hits+1
				setProperty('Lifehit.alpha', 1)
			end
            if instakill then
                setProperty('health', -1)
            end
			if hits > maxHits then
				setProperty('health', -1)
			end
        end
	elseif tag == 'checkdodgingS2' then
        if canDodgeS and not dodgingS and not botPlay then
            setProperty('health', getProperty('health') - Damage)
			if beHit then
				hits = hits+1
				setProperty('Lifehit.alpha', 1)
			end
            if instakill then
                setProperty('health', -1)
            end
			if hits > maxHits then
				setProperty('health', -1)
			end
        end
	elseif tag == 'checkdodgingS3' then
        if canDodgeS and not dodgingS and not botPlay then
            setProperty('health', getProperty('health') - Damage)
			if beHit then
				hits = hits+1
				setProperty('Lifehit.alpha', 1)
			end
            if instakill then
                setProperty('health', -1)
            end
			if hits > maxHits then
				setProperty('health', -1)
			end
        end
	elseif tag == 'checkdodgingS4' then
        if canDodgeS and not dodgingS and not botPlay then
            setProperty('health', getProperty('health') - Damage)
			if beHit then
				hits = hits+1
				setProperty('Lifehit.alpha', 1)
			end
            if instakill then
                setProperty('health', -1)
            end
			if hits > maxHits then
				setProperty('health', -1)
			end
        end
	elseif tag == 'checkdodgingB' then
        if FalseDodge and falsedodging and not botPlay then
            setProperty('health', getProperty('health') - Damage)
            characterPlayAnim('bf', 'hurt', true)
			setProperty('boyfriend.specialAnim', true)
			if beHit then
				hits = hits+1
				setProperty('Lifehit.alpha', 1)
			end
            if instakill then
                setProperty('health', -1)
            end
			if hits > maxHits then
				setProperty('health', -1)
			end
        end
	elseif tag == 'checkdodgingB2' then
        if FalseDodge and falsedodging and not botPlay then
            setProperty('health', getProperty('health') - Damage)
            characterPlayAnim('bf', 'hurt', true)
			setProperty('boyfriend.specialAnim', true)
			if beHit then
				hits = hits+1
				setProperty('Lifehit.alpha', 1)
			end
            if instakill then
                setProperty('health', -1)
            end
			if hits > maxHits then
				setProperty('health', -1)
			end
        end
	elseif tag == 'checkdodgingB3' then
        if FalseDodge and falsedodging and not botPlay then
            setProperty('health', getProperty('health') - Damage)
            characterPlayAnim('bf', 'hurt', true)
			setProperty('boyfriend.specialAnim', true)
			if beHit then
				hits = hits+1
				setProperty('Lifehit.alpha', 1)
			end
            if instakill then
                setProperty('health', -1)
            end
			if hits > maxHits then
				setProperty('health', -1)
			end
        end
	elseif tag == 'checkdodgingB4' then
        if FalseDodge and falsedodging and not botPlay then
            setProperty('health', getProperty('health') - Damage)
            characterPlayAnim('bf', 'hurt', true)
			setProperty('boyfriend.specialAnim', true)
			if beHit then
				hits = hits+1
				setProperty('Lifehit.alpha', 1)
			end
            if instakill then
                setProperty('health', -1)
            end
			if hits > maxHits then
				setProperty('health', -1)
			end
        end
    end
end

doWarning = function()
	playSound('alert', 1)
	setProperty('warning.alpha', 1)
	objectPlayAnimation('warning', 'alert', true);
	setProperty('kill.alpha', 1)
end
doWarningDuo = function()
	playSound('alertDouble', 1)
	setProperty('warn.alpha', 1)
	objectPlayAnimation('warn', 'alertdouble', true);
	setProperty('kill.alpha', 1)
end

doWarningTriple = function()
	playSound('alertTriple', 1)	
	setProperty('alerting.alpha', 1)
	objectPlayAnimation('alerting', 'alerttriple', true);
end

doWarningQuadruple = function()
	playSound('alertQuadruple', 1)	
	setProperty('warned.alpha', 1)
	objectPlayAnimation('warned', 'alertquad', true);
end

doWarningQuintuple = function()
	playSound('alertQuintuple', 1)	
	setProperty('alertationQ.alpha', 1)
	objectPlayAnimation('alertationQ', 'alertquin', true);
end

doWarningSextuple = function()
	playSound('alertSextuple', 1)	
	setProperty('alertation.alpha', 1)
	objectPlayAnimation('alertation', 'alertsext', true);
end

doAttack = function()
    playSound('attack', 0.75)	
	objectPlayAnimation('kill', 'fire', true);
    runTimer('checkDodging', 0.09)
	if botPlay then
		characterPlayAnim('bf', 'dodge', true)
		setProperty('boyfriend.specialAnim', true)
		playSound('dodge01')
	end
end

doAttackDuo = function()
    playSound('attack-double', 0.75)	
	objectPlayAnimation('kill', 'fire', true);
    runTimer('checkDodging2', 0.09)
	if botPlay then
		characterPlayAnim('bf', 'dodge', true)
		setProperty('boyfriend.specialAnim', true)
		playSound('dodge01')
	end
end

doAttackTriple = function()
    playSound('attack-triple', 0.75)	
	objectPlayAnimation('kill', 'fire', true);
    runTimer('checkDodging', 0.09)
	if botPlay then
		characterPlayAnim('bf', 'dodge', true)
		setProperty('boyfriend.specialAnim', true)
		playSound('dodge01')
	end
end

doAttackQuadruple = function()
    playSound('attack-quadruple', 0.75)	
	objectPlayAnimation('kill', 'fire', true);
    runTimer('checkDodging3', 0.09)
	if botPlay then
		characterPlayAnim('bf', 'dodge', true)
		setProperty('boyfriend.specialAnim', true)
		playSound('dodge01')
	end
end

doAttackQuintuple = function()
    playSound('attack-quadruple', 0.75)	
	objectPlayAnimation('kill', 'fire', true);
    runTimer('checkDodging4', 0.09)
	if botPlay then
		characterPlayAnim('bf', 'dodge', true)
		setProperty('boyfriend.specialAnim', true)
		playSound('dodge01')
	end
end

FdoWarning = function()
	playSound('alert', 1)
	setProperty('warnad.alpha', 1)
	objectPlayAnimation('warnad', 'alertated', true);
	setProperty('kill.alpha', 1)
end
FdoWarningDuo = function()
	playSound('alertDouble', 1)
	setProperty('caution.alpha', 1)
	objectPlayAnimation('caution', 'Dualed', true);
	setProperty('kill.alpha', 1)
end

FdoWarningTriple = function()
	playSound('alertTriple', 1)	
	setProperty('Hellish.alpha', 1)
	objectPlayAnimation('Hellish', 'alerttripleY', true);
end

FdoWarningQuadruple = function()
	playSound('alertQuadruple', 1)	
	setProperty('Hellishing.alpha', 1)
	objectPlayAnimation('Hellishing', 'alertquadY', true);
end

FdoWarningQuintuple = function()
	playSound('alertQuintuple', 1)	
	setProperty('alertationQH.alpha', 1)
	objectPlayAnimation('alertationQH', 'alertquin', true);
end

FdoWarningSextuple = function()
	playSound('alertSextuple', 1)	
	setProperty('alertationH.alpha', 1)
	objectPlayAnimation('alertationH', 'alertsext', true);
end

godiYellowAlerts = {
	['1'] = {'alert', 'warning', 'alert'},
	['2'] = {'alertDouble', 'warn', 'alertdouble'},
	['3'] = {'alertTriple', 'alerting', 'alerttriple'},
	['4'] = {'alertQuadruple', 'warned', 'alertquad'},
	['5'] = {'alertQuintuple', 'alertationQ', 'alertquin'},
	['6'] = {'alertSextuple', 'alertation', 'alertsext'}
}

godiHellAlerts = {
	['1'] = {'alert', 'warnad', 'alertated'},
	['2'] = {'alertDouble', 'caution', 'Dualed'},
	['3'] = {'alertTriple', 'Hellish', 'alerttripleY'},
	['4'] = {'alertQuadruple', 'Hellishing', 'alertquadY'},
	['5'] = {'alertQuintuple', 'alertationQH', 'alertquin'},
	['6'] = {'alertSextuple', 'alertationH', 'alertsext'}
}

doGodiAlerts = function(yellowType, hellType)
	local yellow = godiYellowAlerts[tostring(yellowType)]
	local hell = godiHellAlerts[tostring(hellType)]
	if yellow ~= nil then
		playSound(yellow[1], 1)
		setProperty(yellow[2] .. '.alpha', 1)
		objectPlayAnimation(yellow[2], yellow[3], true)
		if tostring(yellowType) == '1' or tostring(yellowType) == '2' then
			setProperty('kill.alpha', 1)
		end
	end
	if hell ~= nil then
		playSound(hell[1], 1)
		setProperty(hell[2] .. '.alpha', 1)
		objectPlayAnimation(hell[2], hell[3], true)
		if tostring(hellType) == '1' or tostring(hellType) == '2' then
			setProperty('kill.alpha', 1)
		end
	end
end

FdoAttack = function()
    playSound('attack', 0.75)	
	objectPlayAnimation('kill', 'fire', true);
    runTimer('checkdodgingF', 0.09)
	if botPlay then
		characterPlayAnim('bf', 'dodge', true)
		setProperty('boyfriend.specialAnim', true)
		playSound('dodge01')
	end
end

FdoAttackDuo = function()
    playSound('attack-double', 0.75)	
	objectPlayAnimation('kill', 'fire', true);
    runTimer('checkdodgingF2', 0.09)
	if botPlay then
		characterPlayAnim('bf', 'dodge', true)
		setProperty('boyfriend.specialAnim', true)
		playSound('dodge01')
	end
end

FdoAttackTriple = function()
    playSound('attack-triple', 0.75)	
	objectPlayAnimation('kill', 'fire', true);
    runTimer('checkdodgingF3', 0.09)
	if botPlay then
		characterPlayAnim('bf', 'dodge', true)
		setProperty('boyfriend.specialAnim', true)
		playSound('dodge01')
	end
end

FdoAttackQuadruple = function()
    playSound('attack-quadruple', 0.75)	
	objectPlayAnimation('kill', 'fire', true);
    runTimer('checkdodgingF4', 0.09)
	if botPlay then
		characterPlayAnim('bf', 'dodge', true)
		setProperty('boyfriend.specialAnim', true)
		playSound('dodge01')
	end
end

doBWarning = function()
	playSound('alert', 1)
	setProperty('Single.alpha', 1)
	objectPlayAnimation('Single', 'alert', true);
	setProperty('kill.alpha', 1)
end

doBWarningDuo = function()
	playSound('alertDouble', 1)
	setProperty('Double.alpha', 1)
	objectPlayAnimation('Double', 'alert2', true);
	setProperty('kill.alpha', 1)
end

doBWarningTriple = function()
	playSound('alertTriple', 1)	
	setProperty('Trip.alpha', 1)
	objectPlayAnimation('Trip', 'alert3', true);
end

doBWarningQuadruple = function()
	playSound('alertQuadruple', 1)	
	setProperty('Quad.alpha', 1)
	objectPlayAnimation('Quad', 'alert4', true);
end

doBAttack = function()
    playSound('attack', 0.75)	
	objectPlayAnimation('kill', 'fire', true);
    runTimer('checkdodgingB', 0.09)
end

doBAttackDuo = function()
    playSound('attack-double', 0.75)	
	objectPlayAnimation('kill', 'fire', true);
    runTimer('checkdodgingB2', 0.09)
end

doBAttackTriple = function()
    playSound('attack-triple', 0.75)	
	objectPlayAnimation('kill', 'fire', true);
    runTimer('checkdodgingB3', 0.09)
end

doBAttackQuadruple = function()
    playSound('attack-quadruple', 0.75)	
	objectPlayAnimation('kill', 'fire', true);
    runTimer('checkdodgingB4', 0.09)
end

SdoAttack = function()
    playSound('attack', 0.75)	
	objectPlayAnimation('kill', 'fire', true);
    runTimer('checkDodgingS', 0.09)
	if botPlay then
		characterPlayAnim('bf', 'dodge', true)
		setProperty('boyfriend.specialAnim', true)
		playSound('dodge01')
	end
end

SdoAttackDuo = function()
    playSound('attack-double', 0.75)	
	objectPlayAnimation('kill', 'fire', true);
    runTimer('checkDodgingS2', 0.09)
	if botPlay then
		characterPlayAnim('bf', 'dodge', true)
		setProperty('boyfriend.specialAnim', true)
		playSound('dodge01')
	end
end

SdoAttackTriple = function()
    playSound('attack-triple', 0.75)	
	objectPlayAnimation('kill', 'fire', true);
    runTimer('checkDodgingS', 0.09)
	if botPlay then
		characterPlayAnim('bf', 'dodge', true)
		setProperty('boyfriend.specialAnim', true)
		playSound('dodge01')
	end
end

SdoAttackQuadruple = function()
    playSound('attack-quadruple', 0.75)	
	objectPlayAnimation('kill', 'fire', true);
    runTimer('checkDodgingS3', 0.09)
	if botPlay then
		characterPlayAnim('bf', 'dodge', true)
		setProperty('boyfriend.specialAnim', true)
		playSound('dodge01')
	end
end

SdoAttackQuintuple = function()
    playSound('attack-quadruple', 0.75)	
	objectPlayAnimation('kill', 'fire', true);
    runTimer('checkDodgingS4', 0.09)
	if botPlay then
		characterPlayAnim('bf', 'dodge', true)
		setProperty('boyfriend.specialAnim', true)
		playSound('dodge01')
	end
end

function onBeatHit()

    --SINGLE MECHANIC

	if Sbeat0 == curBeat then
		doWarning()
		setProperty('SawBlade1.alpha', 1)
        objectPlayAnimation('SawBlade1', 'Preparing', true);
	end
	if Sbeat1 == curBeat then
		doWarning()
	end
	if Sbeat2 == curBeat then
	    doAttack()
		setProperty('SawBlade1.alpha', 0)
	end

    --DUO MECHANIC

    if Dbeat0 == curBeat then
		doWarning()
		setProperty('SawBlade1.alpha', 1)
        objectPlayAnimation('SawBlade1', 'Preparing', true);
	end
	if Dbeat1 == curBeat then
		doWarningDuo()
	end
	if Dbeat2 == curBeat then
	    doAttack()
		setProperty('SawBlade1.alpha', 0)
	end
	if Dbeat3 == curBeat then
	    doAttackDuo()
	end

    --TRIPLE MECHANIC

    if Tbeat0 == curBeat then
		doWarningDuo()
		setProperty('SawBlade1.alpha', 1)
        objectPlayAnimation('SawBlade1', 'Preparing', true);
	end
	if Tbeat1 == curBeat then
		doWarningDuo()
	end
	if Tbeat2 == curBeat then
		doWarningTriple()
	end
    if Tbeat3 == curBeat then
		doWarningTriple()
    end
	if Tbeat4 == curBeat then
		doAttack()
		setProperty('SawBlade1.alpha', 0)
	end
	if Tbeat5 == curBeat then
		doAttackDuo()
	end
	if Tbeat6 == curBeat then
		doAttackTriple()
	end

    --TRIPLE FAST VARIANT

    if TFbeat0 == curBeat then
		doWarning()
		setProperty('SawBlade1.alpha', 1)
        objectPlayAnimation('SawBlade1', 'Preparing', true);
	end
    if TFbeat1 == curBeat then
		doWarningTriple()
    end
	if TFbeat2 == curBeat then
		doAttack()
		setProperty('SawBlade1.alpha', 0)
	end
	if TFbeat3 == curBeat then
		doAttackDuo()
	end
	if TFbeat4 == curBeat then
		doAttackTriple()
	end

    --QUADRUPLE MECHANIC

    if Qbeat0 == curBeat then
		doWarning()
		setProperty('SawBlade1.alpha', 1)
        objectPlayAnimation('SawBlade1', 'Preparing', true);
	end
	if Qbeat1 == curBeat then
		doWarningDuo()
	end
	if Qbeat2 == curBeat then
		doWarningTriple()
	end
    if Qbeat3 == curBeat then
		doWarningQuadruple()
    end
	if Qbeat4 == curBeat then
		doAttack()
		setProperty('SawBlade1.alpha', 0)
	end
	if Qbeat5 == curBeat then
		doAttackDuo()
	end
	if Qbeat6 == curBeat then
		doAttackTriple()
	end
    if Qbeat7 == curBeat then
		doAttackQuadruple()
	end

    --QUADRUPLE FAST VARIANT

    if QFbeat0 == curBeat then
		doWarning()
		setProperty('SawBlade1.alpha', 1)
        objectPlayAnimation('SawBlade1', 'Preparing', true);
	end
    if QFbeat1 == curBeat then
		doWarningQuadruple()
    end
	if QFbeat2 == curBeat then
		doAttack()
		setProperty('SawBlade1.alpha', 0)
	end
	if QFbeat3 == curBeat then
		doAttackDuo()
	end
	if QFbeat4 == curBeat then
		doAttackTriple()
	end
    if QFbeat5 == curBeat then
		doAttackQuadruple()
	end

    --QUINTUPLE MECHANIC

    if QNbeat0 == curBeat then
		doWarning()
		setProperty('SawBlade1.alpha', 1)
        objectPlayAnimation('SawBlade1', 'Preparing', true);
	end
	if QNbeat1 == curBeat then
		doWarningDuo()
	end
	if QNbeat2 == curBeat then
		doWarningTriple()
	end
    if QNbeat3 == curBeat then
		doWarningQuadruple()
    end
	if QNbeat4 == curBeat then
		doWarningQuintuple()
	end
	if QNbeat5 == curBeat then
		doAttack()
        setProperty('SawBlade1.alpha', 0)
	end
	if QNbeat6 == curBeat then
		doAttackDuo()
	end
    if QNbeat7 == curBeat then
		doAttackTriple()
	end
    if QNbeat8 == curBeat then
		doAttackQuadruple()
	end
    if QNbeat9 == curBeat then
		doAttackQuintuple()
	end

    --QUINTUPLE FAST VARIANT

    if QNFbeat0 == curBeat then
		doWarning()
		setProperty('SawBlade1.alpha', 1)
        objectPlayAnimation('SawBlade1', 'Preparing', true);
	end
    if QNFbeat1 == curBeat then
		doWarningQuintuple()
    end
	if QNFbeat2 == curBeat then
		doAttack()
		setProperty('SawBlade1.alpha', 0)
	end
	if QNFbeat3 == curBeat then
		doAttackDuo()
	end
	if QNFbeat4 == curBeat then
		doAttackTriple()
	end
    if QNFbeat5 == curBeat then
		doAttackQuadruple()
	end
    if QNFbeat6 == curBeat then
		doAttackQuintuple()
	end

    --SINGLE MECHANIC

	if SFbeat0 == curBeat then
		FdoWarning()
		setProperty('SawBlade1.alpha', 1)
        objectPlayAnimation('SawBlade1', 'Preparing', true);
	end
	if SFbeat1 == curBeat then
	    FdoAttack()
		setProperty('SawBlade1.alpha', 0)
	end

    --DUO MECHANIC

    if DFbeat0 == curBeat then
		FdoWarningDuo()
		setProperty('SawBlade1.alpha', 1)
        objectPlayAnimation('SawBlade1', 'Preparing', true);
	end
	if DFbeat1 == curBeat then
	    FdoAttack()
		setProperty('SawBlade1.alpha', 0)
	end
	if DFbeat2 == curBeat then
	    FdoAttackDuo()
	end

    --TRIPLE MECHANIC

    if TFSbeat0 == curBeat then
		FdoWarningTriple()
		setProperty('SawBlade1.alpha', 1)
        objectPlayAnimation('SawBlade1', 'Preparing', true);
	end
	if TFSbeat1 == curBeat then
		FdoAttack()
		setProperty('SawBlade1.alpha', 0)
	end
	if TFSbeat2 == curBeat then
		FdoAttackDuo()
	end
	if TFSbeat3 == curBeat then
		FdoAttackTriple()
	end

    --QUADRUPLE MECHANIC

    if QFSbeat0 == curBeat then
		FdoWarningQuadruple()
		setProperty('SawBlade1.alpha', 1)
        objectPlayAnimation('SawBlade1', 'Preparing', true);
	end
	if QFSbeat1 == curBeat then
		FdoAttack()
		setProperty('SawBlade1.alpha', 0)
	end
	if QFSbeat2 == curBeat then
		FdoAttackDuo()
	end
	if QFSbeat3 == curBeat then
		FdoAttackTriple()
	end
    if QFSbeat4 == curBeat then
		FdoAttackQuadruple()
	end
end

local oldTimerCompleted = onTimerCompleted

function onTimerCompleted(tag)
	local before = getProperty('health')
	oldTimerCompleted(tag)

	if tag == 'sawStunEnd' then
		setProperty('boyfriend.stunned', false)
	elseif string.find(string.lower(tag), '^checkdodging') and getProperty('health') < before then
		if qtSawbladeBonk then
			playSound('bonk', 1)
		else
			playSound('hazard/sawbladeHit', 1)
		end
		characterPlayAnim('boyfriend', 'hurt', true)
		setProperty('boyfriend.specialAnim', true)
		setProperty('boyfriend.stunned', true)
		runTimer('sawStunEnd', 0.495)
	end
end
";
}

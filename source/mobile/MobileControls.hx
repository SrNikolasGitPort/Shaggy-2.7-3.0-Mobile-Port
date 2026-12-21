package mobile;

import flixel.FlxCamera;
import flixel.FlxG;
import flixel.group.FlxGroup;
import flixel.input.keyboard.FlxKey;
import flixel.util.FlxColor;
import mobile.objects.Hitbox;
import mobile.objects.MobileImages;
import mobile.objects.PauseButton;
import mobile.objects.TouchButton;
import mobile.objects.VirtualPad;
import mobile.options.MobileOptionsSubState;

@:access(flixel.FlxGame)
@:access(PlayState)
@:access(MASKstate)
class MobileControls extends FlxGroup
{
	public static var instance(default, null):MobileControls;

	var overlay:FlxCamera;
	var marginX:Int = 0;
	var marginY:Int = 0;
	var hitbox:Hitbox;
	var pauseButton:PauseButton;
	var pad:VirtualPad;
	var tapArea:TouchButton;
	var layout:String = '';

	public static function init():Void
	{
		if (instance != null)
			return;
		MobileInput.init();
		instance = new MobileControls();
		FlxG.plugins.add(instance);
		FlxG.signals.preStateSwitch.add(instance.unload);
		FlxG.signals.preUpdate.add(instance.refresh);
	}

	public static function lanePressed(lane:Int):Bool
		return instance?.laneAt(lane)?.pressed ?? false;

	public static function laneJustPressed(lane:Int):Bool
		return instance?.laneAt(lane)?.justPressed ?? false;

	public static function laneJustReleased(lane:Int):Bool
		return instance?.laneAt(lane)?.justReleased ?? false;

	public static function pauseRequested():Bool
	{
		return MobileInput.backTapped || (instance?.pauseButton?.justPressed ?? false);
	}

	public static function reload():Void
	{
		if (instance != null)
			instance.layout = '';
	}

	function laneAt(lane:Int):Null<TouchButton>
		return hitbox == null ? null : hitbox.lanes[lane];

	function refresh():Void
	{
		final wanted = '${currentLayout()}:${Math.ceil(ScreenMode.marginX)}:${Math.ceil(ScreenMode.marginY)}';
		if (wanted == layout)
			return;
		unload();
		layout = wanted;
		build(wanted.split(':'));
	}

	function currentLayout():String
	{
		final state = FlxG.state;
		if (state == null || MobileInput.keyboardActive || Std.isOfType(state.subState, CustomFadeTransition))
			return 'none';
		if (MP4Handler.playing)
			return 'tap';

		final sub = state.subState;
		if (sub != null)
		{
			if (Std.isOfType(sub, PauseSubState))
				return 'pad:up,down,a';
			if (Std.isOfType(sub, GameOverSubstate))
				return 'pad:a,b';
			if (Std.isOfType(sub, MobileOptionsSubState) || Std.isOfType(sub, OptionsState.ControlsSubstate) || Std.isOfType(sub, OptionsState.PreferencesSubstate))
				return 'pad:up,down,left,right,a,b';
			return 'none';
		}

		if (Std.isOfType(state, PlayState))
		{
			final game:PlayState = cast state;
			if (!game.startedCountdown || game.endingSong || game.inCutscene)
				return 'tap';
			final flying = ClientPrefs.flyButtons && game.godCutEnd && game.godMoveBf && PlayState.SONG.song.toLowerCase() == 'god-eater';
			return 'game:${PlayState.mania}:$flying';
		}

		if (Std.isOfType(state, MASKstate))
			return (cast state : MASKstate).state == 2 ? 'tap' : 'pad:up,down,a';
		if (Std.isOfType(state, MainMenuState))
			return 'pad:up,down,a,b';
		if (Std.isOfType(state, StoryMenuState))
			return 'pad:up,down,left,right,a,b';
		if (Std.isOfType(state, FreeplayState))
			return 'pad:up,down,left,right,a,b,x';
		if (Std.isOfType(state, OptionsState))
			return 'pad:up,down,a,b,y';
		if (Std.isOfType(state, CreditsState))
			return 'pad:up,down,a,b';
		if (Std.isOfType(state, AchievementsMenuState))
			return 'pad:up,down,b';
		if (Std.isOfType(state, FlashingState))
			return 'pad:a,b';
		if (Std.isOfType(state, GitarooPause))
			return 'pad:left,right,a';
		return 'none';
	}

	function build(parts:Array<String>):Void
	{
		if (parts[0] == 'none')
			return;

		marginX = Math.ceil(ScreenMode.marginX);
		marginY = Math.ceil(ScreenMode.marginY);
		overlay = new FlxCamera(-marginX, -marginY, FlxG.width + marginX * 2, FlxG.height + marginY * 2);
		overlay.bgColor = FlxColor.TRANSPARENT;
		FlxG.cameras.add(overlay, false);
		FlxG.cameras.list.remove(overlay);
		FlxG.cameras.list.unshift(overlay);
		FlxG.game.setChildIndex(overlay.flashSprite, FlxG.game.getChildIndex(FlxG.game._inputContainer) - 1);

		final opacity = ClientPrefs.mobileAlpha;
		switch (parts[0])
		{
			case 'game':
				final stretched = ClientPrefs.hitboxStretched;
				hitbox = new Hitbox(Std.parseInt(parts[1]), ClientPrefs.hitboxAlpha, ClientPrefs.hitboxVisible, stretched ? 0 : marginX, stretched ? 0 : marginY,
					stretched ? overlay.width : FlxG.width, stretched ? overlay.height : FlxG.height);
				addOverlay(hitbox);
				pauseButton = new PauseButton(FlxG.width - PauseButton.SIZE - 5 + marginX, 18 + marginY);
				addOverlay(pauseButton);
				if (parts[2] == 'true')
				{
					pad = new VirtualPad(['flyUp', 'flyDown'], opacity);
					pad.shift(marginX, marginY);
					addOverlay(pad);
				}
			case 'pad':
				pad = new VirtualPad(parts[1].split(','), opacity);
				pad.shift(marginX, marginY);
				addOverlay(pad);
			case 'tap':
				addTapArea();
		}
		MobileInput.sortButtons();
	}

	function addTapArea():Void
	{
		tapArea = new TouchButton(0, 0, MobileImages.get('lane'), overlay.width, overlay.height);
		tapArea.keyCode = FlxKey.SPACE;
		tapArea.priority = -1;
		tapArea.exclusive = false;
		tapArea.idleAlpha = tapArea.pressedAlpha = tapArea.alpha = 0;
		addOverlay(tapArea);
	}

	function addOverlay(object:flixel.FlxBasic):Void
	{
		object.cameras = [overlay];
		if (Std.isOfType(object, FlxTypedGroup))
			for (member in (cast object : FlxTypedGroup<TouchButton>).members)
				member.cameras = [overlay];
		add(object);
	}

	function unload():Void
	{
		MobileInput.releaseAll();
		for (object in members.copy())
			if (object != null)
				object.destroy();
		clear();
		hitbox = null;
		pauseButton = null;
		pad = null;
		tapArea = null;
		if (overlay != null && FlxG.cameras.list.contains(overlay))
			FlxG.cameras.remove(overlay);
		overlay = null;
		layout = '';
	}
}

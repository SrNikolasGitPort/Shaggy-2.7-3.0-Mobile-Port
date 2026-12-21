package mobile.options;

import flixel.FlxG;
import flixel.math.FlxMath;
import flixel.text.FlxText;
import flixel.util.FlxColor;
import mobile.MobileControls;
import mobile.ScreenMode;

class MobileOptionsSubState extends MusicBeatSubstate
{
	static inline var OPACITY = 0;
	static inline var HITBOX_OPACITY = 1;
	static inline var HITBOX_VISIBLE = 2;
	static inline var HITBOX_POSITION = 3;
	static inline var SCREEN_MODE = 4;
	static inline var FLY_BUTTONS = 5;
	static inline var SCROLL_SPEED = 6;
	static inline var TALLADEGA = 7;

	var labels:Array<Alphabet> = [];
	var values:Array<FlxText> = [];
	var checkbox:CheckboxThingie;
	var flyCheckbox:CheckboxThingie;
	var curSelected:Int = 0;
	var holdTime:Float = 0;
	var waitAccept:Int = 5;

	public function new()
	{
		super();

		final names = ['Mobile Controls Opacity', 'Hitbox Opacity', 'Hitbox Visible', 'Hitbox Position', 'Screen Mode', 'God Eater Buttons', 'Custom Scroll Speed', 'Unlock Talladega'];
		for (i => name in names)
		{
			final label = new Alphabet(0, 250 + i * 170, name, true, false);
			label.screenCenter(X);
			labels.push(label);
			add(label);

			final value = new FlxText(0, label.y + 80, FlxG.width, '', 40);
			value.setFormat(Paths.font('vcr.ttf'), 40, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
			values.push(value);
			add(value);
		}

		checkbox = new CheckboxThingie();
		checkbox.daValue = ClientPrefs.hitboxVisible;
		add(checkbox);
		flyCheckbox = new CheckboxThingie();
		flyCheckbox.daValue = ClientPrefs.flyButtons;
		add(flyCheckbox);
		placeCheckbox();

		refreshText();
		changeSelection();
	}

	override function update(elapsed:Float):Void
	{
		super.update(elapsed);

		if (controls.BACK)
		{
			FlxG.sound.play(Paths.sound('cancelMenu'));
			close();
			return;
		}

		if (controls.UI_UP_P || controls.UI_DOWN_P)
		{
			changeSelection(controls.UI_UP_P ? -1 : 1);
			FlxG.sound.play(Paths.sound('scrollMenu'));
		}

		final repeats = curSelected != HITBOX_POSITION && curSelected != SCREEN_MODE;

		if (controls.UI_LEFT_P || controls.UI_RIGHT_P)
		{
			changeValue(controls.UI_LEFT_P ? -1 : 1);
			holdTime = 0;
		}
		else if (repeats && (controls.UI_LEFT || controls.UI_RIGHT))
		{
			holdTime += elapsed;
			if (holdTime > 0.5)
			{
				changeValue(controls.UI_LEFT ? -1 : 1);
				holdTime = 0.4;
			}
		}

		if (controls.ACCEPT && waitAccept <= 0)
			accept();

		if (waitAccept > 0)
			waitAccept--;

		final ratio = Math.min(1, elapsed * 10);
		for (i => label in labels)
		{
			label.y = FlxMath.lerp(label.y, 250 + (i - curSelected) * 170, ratio);
			values[i].y = label.y + 80;
		}
		placeCheckbox();
	}

	function placeCheckbox():Void
	{
		checkbox.setPosition(labels[HITBOX_VISIBLE].x - 140, labels[HITBOX_VISIBLE].y - 45);
		flyCheckbox.setPosition(labels[FLY_BUTTONS].x - 140, labels[FLY_BUTTONS].y - 45);
	}

	function changeSelection(change:Int = 0):Void
	{
		curSelected = FlxMath.wrap(curSelected + change, 0, labels.length - 1);
		for (i => label in labels)
		{
			label.alpha = i == curSelected ? 1 : 0.6;
			values[i].alpha = label.alpha;
		}
	}

	function changeValue(direction:Int):Void
	{
		switch (curSelected)
		{
			case OPACITY:
				final value = step(ClientPrefs.mobileAlpha, direction, 1);
				if (value == ClientPrefs.mobileAlpha)
					return;
				ClientPrefs.mobileAlpha = value;
				MobileControls.reload();
			case HITBOX_OPACITY:
				final value = step(ClientPrefs.hitboxAlpha, direction, 1);
				if (value == ClientPrefs.hitboxAlpha)
					return;
				ClientPrefs.hitboxAlpha = value;
			case HITBOX_POSITION:
				ClientPrefs.hitboxStretched = !ClientPrefs.hitboxStretched;
			case SCREEN_MODE:
				ClientPrefs.screenMode = FlxMath.wrap(ClientPrefs.screenMode + direction, 0, ScreenMode.NAMES.length - 1);
				ScreenMode.apply();
				MobileControls.reload();
			case SCROLL_SPEED:
				var value = step(ClientPrefs.scrollSpeed, direction, 5);
				if (value > 0 && value < 1)
					value = direction > 0 ? 1 : 0;
				if (value == ClientPrefs.scrollSpeed)
					return;
				ClientPrefs.scrollSpeed = value;
			default:
				return;
		}

		refreshText();
		FlxG.sound.play(Paths.sound('scrollMenu'));
	}

	function step(current:Float, direction:Int, max:Float):Float
		return Math.round(Math.max(0, Math.min(max, current + direction * 0.1)) * 10) / 10;

	function accept():Void
	{
		switch (curSelected)
		{
			case HITBOX_VISIBLE:
				ClientPrefs.hitboxVisible = !ClientPrefs.hitboxVisible;
				checkbox.daValue = ClientPrefs.hitboxVisible;
				FlxG.sound.play(Paths.sound('scrollMenu'));
			case FLY_BUTTONS:
				ClientPrefs.flyButtons = !ClientPrefs.flyButtons;
				flyCheckbox.daValue = ClientPrefs.flyButtons;
				FlxG.sound.play(Paths.sound('scrollMenu'));
			case TALLADEGA:
				if (MASKstate.talladegaUnlocked())
					return;
				MASKstate.unlockTalladega();
				refreshText();
				FlxG.sound.play(Paths.sound('confirmMenu'));
		}
	}

	function refreshText():Void
	{
		values[OPACITY].text = '< ${Math.round(ClientPrefs.mobileAlpha * 100)}% >';
		values[HITBOX_OPACITY].text = '< ${Math.round(ClientPrefs.hitboxAlpha * 100)}% >';
		values[HITBOX_POSITION].text = ClientPrefs.hitboxStretched ? '< Stretched >' : '< Normal >';
		values[SCREEN_MODE].text = '< ${ScreenMode.NAMES[ClientPrefs.screenMode]} >';
		values[SCROLL_SPEED].text = ClientPrefs.scrollSpeed > 0 ? '< ${ClientPrefs.scrollSpeed} >' : '< Song Default >';
		values[TALLADEGA].text = MASKstate.talladegaUnlocked() ? 'Unlocked' : 'Press A to unlock';
	}
}

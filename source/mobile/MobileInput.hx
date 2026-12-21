package mobile;

import flixel.FlxG;
import flixel.math.FlxPoint;
import mobile.objects.TouchButton;
import openfl.events.KeyboardEvent;
import openfl.events.TouchEvent;

class MobileInput
{
	static final buttons:Array<TouchButton> = [];
	static final origins:Map<Int, TouchButton> = [];
	static final quickTaps:Array<Int> = [];
	static final keysDown:Map<Int, Bool> = [];
	static final point:FlxPoint = FlxPoint.get();
	static var started:Bool = false;
	static var backHeld:Bool = false;
	static var sending:Bool = false;

	public static var backTapped(default, null):Bool = false;
	public static var keyboardActive(default, null):Bool = false;

	public static function init():Void
	{
		if (started)
			return;
		started = true;
		FlxG.stage.addEventListener(TouchEvent.TOUCH_BEGIN, e ->
		{
			quickTaps.push(e.touchPointID);
			keyboardActive = false;
		});
		FlxG.stage.addEventListener(KeyboardEvent.KEY_DOWN, e ->
		{
			if (!sending && e.keyCode != flixel.input.keyboard.FlxKey.ESCAPE)
				keyboardActive = true;
		}, false, 1000);
		FlxG.signals.preUpdate.add(update);
		FlxG.signals.focusLost.add(releaseAll);
		#if android
		FlxG.android.preventDefaultKeys = [flixel.input.android.FlxAndroidKey.BACK];
		#end
	}

	public static function register(button:TouchButton):Void
		buttons.push(button);

	public static function unregister(button:TouchButton):Void
	{
		if (buttons.remove(button) && button.keyCode >= 0 && button.pressed)
			sendKey(button.keyCode, false);
	}

	public static function sortButtons():Void
		buttons.sort((a, b) -> b.priority - a.priority);

	public static function releaseAll():Void
	{
		for (code in [for (key in keysDown.keys()) key])
			sendKey(code, false);
		for (button in buttons)
		{
			if (button.pressed)
				button.blocked = true;
			button.clearState();
		}
		origins.clear();
	}

	static function sendKey(code:Int, down:Bool):Void
	{
		if (keysDown.exists(code) == down)
			return;
		if (down)
			keysDown.set(code, true);
		else
			keysDown.remove(code);
		sending = true;
		FlxG.stage.dispatchEvent(new KeyboardEvent(down ? KeyboardEvent.KEY_DOWN : KeyboardEvent.KEY_UP, true, false, 0, code));
		sending = false;
	}

	static function updateBack():Void
	{
		#if android
		if (backTapped)
			sendKey(flixel.input.keyboard.FlxKey.ESCAPE, false);
		final released = FlxG.android.justReleased.BACK;
		backTapped = released && !backHeld;
		backHeld = released;
		if (backTapped)
			sendKey(flixel.input.keyboard.FlxKey.ESCAPE, true);
		#end
	}

	static function update():Void
	{
		updateBack();

		final down:Map<TouchButton, Bool> = [];

		for (touch in FlxG.touches.list)
		{
			final id = touch.touchPointID;
			final tapped = touch.justReleased && quickTaps.contains(id);
			if (!touch.pressed && !tapped)
			{
				origins.remove(id);
				continue;
			}

			if (touch.justPressed || tapped)
				origins.set(id, buttonAt(touch));

			for (button in buttons)
			{
				if (!button.touchEnabled || (button.startOnly && origins.get(id) != button))
					continue;
				touch.getPositionInCameraView(button.camera, point);
				if (!button.containsPoint(point.x, point.y))
					continue;
				down.set(button, true);
				if (button.exclusive)
					break;
			}
		}
		quickTaps.resize(0);

		for (button in buttons)
		{
			var isDown = down.exists(button);
			if (button.blocked)
			{
				button.blocked = isDown;
				isDown = false;
			}
			button.setState(isDown);

			if (button.keyCode >= 0)
			{
				if (button.justPressed)
					sendKey(button.keyCode, true);
				else if (button.justReleased)
					sendKey(button.keyCode, false);
			}
		}
	}

	static function buttonAt(touch:flixel.input.touch.FlxTouch):Null<TouchButton>
	{
		for (button in buttons)
		{
			if (!button.touchEnabled)
				continue;
			touch.getPositionInCameraView(button.camera, point);
			if (button.containsPoint(point.x, point.y))
				return button;
		}
		return null;
	}
}

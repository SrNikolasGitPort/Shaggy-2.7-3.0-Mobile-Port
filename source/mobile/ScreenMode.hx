package mobile;

import flixel.FlxCamera;
import flixel.FlxG;
import flixel.FlxSprite;
import flixel.system.scaleModes.FillScaleMode;
import flixel.system.scaleModes.RatioScaleMode;

@:access(flixel.FlxCamera)
@:access(PlayState)
@:access(mobile.MobileControls)
class ScreenMode
{
	public static inline var NORMAL:Int = 0;
	public static inline var STRETCHED:Int = 1;
	public static inline var FULL:Int = 2;

	public static final NAMES:Array<String> = ['Normal', 'Stretched', 'Full Screen'];

	public static var marginX(get, never):Float;
	public static var marginY(get, never):Float;

	static var started:Bool = false;

	public static function apply():Void
	{
		if (!started)
		{
			started = true;
			FlxG.signals.preDraw.add(updateCameras);
		}
		FlxG.scaleMode = ClientPrefs.screenMode == STRETCHED ? new FillScaleMode() : new RatioScaleMode();
	}

	public static function cover(sprite:FlxSprite):Void
	{
		if (ClientPrefs.screenMode != FULL)
			return;
		final ratio = Math.max((FlxG.width + marginX * 2) / sprite.width, (FlxG.height + marginY * 2) / sprite.height);
		if (ratio > 1)
			sprite.scale.set(sprite.scale.x * ratio, sprite.scale.y * ratio);
	}

	static function get_marginX():Float
		return Math.max(0, FlxG.scaleMode.offset.x / FlxG.scaleMode.scale.x);

	static function get_marginY():Float
		return Math.max(0, FlxG.scaleMode.offset.y / FlxG.scaleMode.scale.y);

	static function wantsFullScreen(camera:FlxCamera):Bool
	{
		final controls = MobileControls.instance;
		if (controls != null && camera == controls.overlay)
			return false;
		if (ClientPrefs.screenMode != FULL || MP4Handler.playing)
			return false;
		return !(Std.isOfType(FlxG.state, PlayState) && camera == (cast FlxG.state : PlayState).camHUD);
	}

	static function updateCameras():Void
	{
		if (ClientPrefs.screenMode != FULL)
			return;
		for (camera in FlxG.cameras.list)
		{
			camera.updateScrollRect();
			camera.calcOffsetX();
			camera.calcOffsetY();
			if (wantsFullScreen(camera))
				expand(camera);
		}
	}

	static function expand(camera:FlxCamera):Void
	{
		final x = marginX * FlxG.scaleMode.scale.x;
		final y = marginY * FlxG.scaleMode.scale.y;
		if (x <= 0 && y <= 0)
			return;

		final rect = camera._scrollRect.scrollRect;
		rect.x = -x;
		rect.y = -y;
		camera._scrollRect.x -= x;
		camera._scrollRect.y -= y;
		rect.width += x * 2;
		rect.height += y * 2;
		camera._scrollRect.scrollRect = rect;

		camera.viewOffsetX -= x / camera.totalScaleX;
		camera.viewOffsetWidth += x / camera.totalScaleX;
		camera.viewOffsetY -= y / camera.totalScaleY;
		camera.viewOffsetHeight += y / camera.totalScaleY;
	}
}

package mobile.objects;

import flixel.FlxSprite;
import flixel.graphics.FlxGraphic;

class TouchButton extends FlxSprite
{
	public var priority:Int = 0;
	public var exclusive:Bool = true;
	public var startOnly:Bool = true;
	public var touchEnabled:Bool = true;
	public var hitPadding:Float = 0;
	public var keyCode:Int = -1;

	public var idleAlpha:Float = 0.6;
	public var pressedAlpha:Float = 1;
	public var pressedScale:Float = 0.92;

	public var pressed(default, null):Bool = false;
	public var justPressed(default, null):Bool = false;
	public var justReleased(default, null):Bool = false;

	public var blocked:Bool = false;

	var baseX:Float = 1;
	var baseY:Float = 1;

	public function new(x:Float, y:Float, graphic:FlxGraphic, width:Int, height:Int)
	{
		super(x, y);
		loadGraphic(graphic);
		fit(width, height);
		scrollFactor.set();
		moves = false;
		antialiasing = true;
		MobileInput.register(this);
	}

	public function fit(width:Int, height:Int):Void
	{
		setGraphicSize(width, height);
		updateHitbox();
		baseX = scale.x;
		baseY = scale.y;
	}

	public inline function containsPoint(px:Float, py:Float):Bool
		return px >= x - hitPadding && px < x + width + hitPadding && py >= y - hitPadding && py < y + height + hitPadding;

	public function setState(down:Bool):Void
	{
		justPressed = down && !pressed;
		justReleased = !down && pressed;
		pressed = down;
	}

	public function clearState():Void
		pressed = justPressed = justReleased = false;

	override function update(elapsed:Float):Void
	{
		super.update(elapsed);
		alpha = pressed ? pressedAlpha : idleAlpha;
		final size = pressed ? pressedScale : 1;
		scale.set(baseX * size, baseY * size);
	}

	override function destroy():Void
	{
		MobileInput.unregister(this);
		super.destroy();
	}
}

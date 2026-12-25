package mobile.objects;

import flixel.FlxSprite;

class PauseButton extends TouchButton
{
	public static inline var SIZE:Int = 100;

	final circle:FlxSprite;
	var held:Bool = false;

	public function new(x:Float, y:Float)
	{
		super(x, y, MobileImages.get('pill'), 82, 76);
		priority = 10;
		hitPadding = 18;
		pressedScale = 1;
		idleAlpha = 1;

		frames = MobileImages.pauseAtlas();
		animation.addByIndices('idle', 'pause', [0], '', 24, false);
		animation.addByIndices('confirm', 'pause', [for (i in 6...33) i], '', 24, false);
		animation.play('idle');
		fit(82, 76);

		circle = new FlxSprite(0, 0, MobileImages.get('pauseCircle'));
		circle.scrollFactor.set();
		circle.antialiasing = true;
		circle.alpha = 0.1;
		circle.setGraphicSize(SIZE, SIZE);
		circle.updateHitbox();
	}

	override function update(elapsed:Float):Void
	{
		super.update(elapsed);
		if (held != pressed)
		{
			held = pressed;
			animation.play(held ? 'confirm' : 'idle', true);
		}
	}

	override function draw():Void
	{
		circle.cameras = cameras;
		circle.setPosition(x + (width - circle.width) / 2, y + (height - circle.height) / 2);
		circle.draw();
		super.draw();
	}

	override function destroy():Void
	{
		circle.destroy();
		super.destroy();
	}
}

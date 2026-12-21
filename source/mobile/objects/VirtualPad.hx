package mobile.objects;

import flixel.group.FlxGroup.FlxTypedGroup;
import flixel.input.keyboard.FlxKey;

class VirtualPad extends FlxTypedGroup<TouchButton>
{
	static final KEYS:Map<String, Int> = [
		'up' => FlxKey.UP, 'down' => FlxKey.DOWN, 'left' => FlxKey.LEFT, 'right' => FlxKey.RIGHT, 'a' => FlxKey.ENTER, 'b' => FlxKey.BACKSPACE,
		'x' => FlxKey.SPACE, 'y' => FlxKey.R, 'flyUp' => FlxKey.UP, 'flyDown' => FlxKey.DOWN
	];

	public function new(ids:Array<String>, opacity:Float)
	{
		super();

		final root = Xml.parse(MobileImages.text('pad.xml')).firstElement();
		for (node in root.elementsNamed('button'))
		{
			final id = node.get('id');
			if (!ids.contains(id))
				continue;
			final size = Std.parseInt(node.get('size'));
			final button = new TouchButton(Std.parseFloat(node.get('x')), Std.parseFloat(node.get('y')), MobileImages.get(node.get('image')), size, size);
			button.keyCode = KEYS.get(id);
			button.priority = 5;
			button.hitPadding = 8;
			button.idleAlpha = opacity;
			button.pressedAlpha = opacity > 0 ? 1 : 0;
			button.alpha = opacity;
			add(button);
		}
	}

	public function shift(x:Float, y:Float):Void
	{
		for (button in members)
		{
			button.x += x;
			button.y += y;
		}
	}
}

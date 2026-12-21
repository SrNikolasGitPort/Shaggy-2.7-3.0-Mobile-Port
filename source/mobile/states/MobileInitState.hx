package mobile.states;

import flixel.FlxG;
import flixel.FlxState;
import flixel.text.FlxText;
import lime.utils.Assets;

class MobileInitState extends FlxState
{
	var pending:Int = 2;
	var status:FlxText;

	override function create():Void
	{
		super.create();

		status = new FlxText(0, FlxG.height / 2 - 16, FlxG.width, 'Loading...', 32);
		status.alignment = CENTER;
		add(status);

		lime.system.System.allowScreenTimeout = false;

		for (library in ['shared', 'songs'])
			Assets.loadLibrary(library).onComplete(_ -> pending--).onError(error -> status.text = 'Could not load "$library":\n$error');
	}

	override function update(elapsed:Float):Void
	{
		super.update(elapsed);
		if (pending == 0)
			FlxG.switchState(new TitleState());
	}
}

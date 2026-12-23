package mobile.objects;

import flixel.FlxG;
import flixel.graphics.FlxGraphic;
import flixel.graphics.frames.FlxAtlasFrames;
import openfl.utils.Assets;

class MobileImages
{
	public static function get(name:String):FlxGraphic
	{
		final graphic = FlxG.bitmap.add(Paths.getPreloadPath('images/mobile/$name.png'));
		graphic.persist = true;
		return graphic;
	}

	public static function text(file:String):String
		return Assets.getText(Paths.getPreloadPath('images/mobile/$file'));

	public static function pauseAtlas():FlxAtlasFrames
		return FlxAtlasFrames.fromSparrow(get('pauseButton'), text('pauseButton.xml'));
}

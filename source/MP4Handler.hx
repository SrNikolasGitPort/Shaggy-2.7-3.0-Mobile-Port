package;

#if mobile
import flixel.FlxG;
import flixel.util.FlxColor;
import flixel.util.FlxTimer;
import hxvlc.openfl.Video;
import openfl.events.Event;
import openfl.utils.Assets;

class MP4Handler
{
	public static var playing(default, null):Bool = false;

	public var finishCallback:Void->Void;

	var video:Video;
	var done:Bool = false;

	public function new()
	{
		FlxG.autoPause = false;
	}

	public function playMP4(path:String):Void
	{
		if (FlxG.sound.music != null)
			FlxG.sound.music.stop();

		playing = true;

		video = new Video();
		video.onFormatSetup.add(resize);
		video.onEndReached.add(finish);
		video.onEncounteredError.add(error ->
		{
			trace('video error: $error');
			finish();
		});
		FlxG.addChildBelowMouse(video);
		FlxG.stage.addEventListener(Event.ENTER_FRAME, update);

		if (!video.load(Assets.getBytes(path)) || !video.play())
			finish();
	}

	function resize():Void
	{
		video.width = FlxG.scaleMode.gameSize.x;
		video.height = FlxG.scaleMode.gameSize.y;
	}

	function update(e:Event):Void
	{
		if (FlxG.keys.justPressed.ENTER || FlxG.keys.justPressed.SPACE)
			finish();
		else if (video != null)
			video.volume = FlxG.sound.muted ? 0 : Std.int(FlxG.sound.volume * 100);
	}

	function finish():Void
	{
		if (done)
			return;
		done = true;

		FlxG.stage.removeEventListener(Event.ENTER_FRAME, update);
		FlxG.camera.fade(FlxColor.BLACK, 0, false);

		new FlxTimer().start(0.3, _ ->
		{
			playing = false;
			FlxG.autoPause = true;
			FlxG.removeChild(video);
			video.dispose();
			video = null;

			if (finishCallback != null)
				finishCallback();
		});
	}
}
#else

import flixel.FlxG;
import flixel.FlxSprite;
import flixel.FlxState;
import flixel.util.FlxColor;
import flixel.util.FlxTimer;
import openfl.events.Event;
import vlc.VlcBitmap;

// THIS IS FOR TESTING
// DONT STEAL MY CODE >:(
class MP4Handler
{
	public var finishCallback:Void->Void;
	public var stateCallback:FlxState;

	public var bitmap:VlcBitmap;

	public var sprite:FlxSprite;

	public function new()
	{
		FlxG.autoPause = false;
	}

	public function playMP4(path:String, ?repeat:Bool = false, ?outputTo:FlxSprite = null, ?isWindow:Bool = false, ?isFullscreen:Bool = false,
			?midSong:Bool = false):Void
	{
		if (!midSong)
		{
			if (FlxG.sound.music != null)
			{
				FlxG.sound.music.stop();
			}
		}

		bitmap = new VlcBitmap();
		bitmap.set_height(FlxG.stage.stageHeight);
		bitmap.set_width(FlxG.stage.stageHeight * (16 / 9));

		trace("Setting width to " + FlxG.stage.stageHeight * (16 / 9));
		trace("Setting height to " + FlxG.stage.stageHeight);

		bitmap.onVideoReady = onVLCVideoReady;
		bitmap.onComplete = onVLCComplete;
		bitmap.onError = onVLCError;

		FlxG.stage.addEventListener(Event.ENTER_FRAME, update);

		if (repeat)
			bitmap.repeat = -1;
		else
			bitmap.repeat = 0;

		bitmap.inWindow = isWindow;
		bitmap.fullscreen = isFullscreen;

		FlxG.addChildBelowMouse(bitmap);
		bitmap.play(checkFile(path));

		if (outputTo != null)
		{
			// lol this is bad kek
			bitmap.alpha = 0;

			sprite = outputTo;
		}
	}

	function checkFile(fileName:String):String
	{
		var pDir = "";
		var appDir = "file:///" + Sys.getCwd() + "/";

		if (fileName.indexOf(":") == -1) // Not a path
			pDir = appDir;
		else if (fileName.indexOf("file://") == -1 || fileName.indexOf("http") == -1) // C:, D: etc? ..missing "file:///" ?
			pDir = "file:///";

		return pDir + fileName;
	}

	/////////////////////////////////////////////////////////////////////////////////////

	function onVLCVideoReady()
	{
		trace("video loaded!");

		if (sprite != null)
			sprite.loadGraphic(bitmap.bitmapData);
	}

	public function onVLCComplete()
	{
		bitmap.stop();

		// Clean player, just in case! Actually no.

		FlxG.camera.fade(FlxColor.BLACK, 0, false);

		trace("Big, Big Chungus, Big Chungus!");

		new FlxTimer().start(0.3, function(tmr:FlxTimer)
		{
			if (finishCallback != null)
			{
				finishCallback();
			}
			else if (stateCallback != null)
			{
				LoadingState.loadAndSwitchState(stateCallback);
			}

			bitmap.dispose();

			if (FlxG.game.contains(bitmap))
			{
				FlxG.game.removeChild(bitmap);
			}
		});
	}

	public function kill()
	{
		bitmap.stop();

		if (finishCallback != null)
		{
			finishCallback();
		}

		bitmap.visible = false;
	}

	function onVLCError()
	{
		if (finishCallback != null)
		{
			finishCallback();
		}
		else if (stateCallback != null)
		{
			LoadingState.loadAndSwitchState(stateCallback);
		}
	}

	function update(e:Event)
	{
		if (FlxG.keys.justPressed.ENTER || FlxG.keys.justPressed.SPACE)
		{
			if (bitmap.isPlaying)
			{
				onVLCComplete();
			}
		}

		bitmap.volume = FlxG.sound.volume + 0.3; // shitty volume fix. then make it louder.

		if (FlxG.sound.volume <= 0.1)
			bitmap.volume = 0;
	}
}
#end

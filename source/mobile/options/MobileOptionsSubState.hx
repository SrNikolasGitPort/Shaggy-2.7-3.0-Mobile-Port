package mobile.options;

import flixel.FlxG;
import flixel.text.FlxText;
import flixel.util.FlxColor;
import mobile.MobileControls;

class MobileOptionsSubState extends MusicBeatSubstate
{
	var labels:Array<Alphabet> = [];
	var opacityText:FlxText;
	var checkbox:CheckboxThingie;
	var curSelected:Int = 0;
	var holdTime:Float = 0;
	var waitAccept:Int = 5;

	public function new()
	{
		super();

		for (i => name in ['Mobile Controls Opacity', 'Hitbox Visible'])
		{
			final label = new Alphabet(0, 200 + i * 200, name, true, false);
			label.screenCenter(X);
			labels.push(label);
			add(label);
		}

		opacityText = new FlxText(0, 290, FlxG.width, '', 40);
		opacityText.setFormat(Paths.font('vcr.ttf'), 40, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		add(opacityText);

		checkbox = new CheckboxThingie(labels[1].x - 140, labels[1].y - 45);
		checkbox.daValue = ClientPrefs.hitboxVisible;
		add(checkbox);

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
			changeSelection(1);
			FlxG.sound.play(Paths.sound('scrollMenu'));
		}

		if (curSelected == 0)
		{
			if (controls.UI_LEFT_P || controls.UI_RIGHT_P)
			{
				changeOpacity(controls.UI_LEFT_P ? -0.1 : 0.1);
				holdTime = 0;
			}
			else if (controls.UI_LEFT || controls.UI_RIGHT)
			{
				holdTime += elapsed;
				if (holdTime > 0.5)
				{
					changeOpacity(controls.UI_LEFT ? -0.1 : 0.1);
					holdTime = 0.4;
				}
			}
		}
		else if (controls.ACCEPT && waitAccept <= 0)
		{
			ClientPrefs.hitboxVisible = !ClientPrefs.hitboxVisible;
			checkbox.daValue = ClientPrefs.hitboxVisible;
			FlxG.sound.play(Paths.sound('scrollMenu'));
		}

		if (waitAccept > 0)
			waitAccept--;
	}

	function changeSelection(change:Int = 0):Void
	{
		curSelected = (curSelected + change) % labels.length;
		for (i => label in labels)
			label.alpha = i == curSelected ? 1 : 0.6;
	}

	function changeOpacity(change:Float):Void
	{
		final value = Math.round(Math.max(0, Math.min(1, ClientPrefs.mobileAlpha + change)) * 10) / 10;
		if (value == ClientPrefs.mobileAlpha)
			return;
		ClientPrefs.mobileAlpha = value;
		refreshText();
		MobileControls.reload();
		FlxG.sound.play(Paths.sound('scrollMenu'));
	}

	function refreshText():Void
		opacityText.text = '< ${Math.round(ClientPrefs.mobileAlpha * 100)}% >';
}

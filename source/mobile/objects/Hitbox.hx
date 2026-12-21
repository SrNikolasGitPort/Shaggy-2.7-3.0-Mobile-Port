package mobile.objects;

import flixel.group.FlxGroup.FlxTypedGroup;

class Hitbox extends FlxTypedGroup<TouchButton>
{
	static final LANE_COLORS:Map<String, Int> = [
		'A' => 0xFFC24B99, 'B' => 0xFF00FFFF, 'C' => 0xFF12FA05, 'D' => 0xFFF9393F, 'E' => 0xFFCCCCCC, 'F' => 0xFFFFFF00, 'G' => 0xFF8B4AFF,
		'H' => 0xFFFF0000, 'I' => 0xFF0033FF
	];

	public var lanes(default, null):Array<TouchButton> = [];

	public function new(mania:Int, opacity:Float, showLanes:Bool, left:Float, top:Float, width:Float, height:Float)
	{
		super();

		final keys = Main.ammo[mania];
		final idle = showLanes ? opacity * 0.5 : 0;
		final held = showLanes && opacity > 0 ? Math.min(1, idle + 0.45) : 0;

		for (i in 0...keys)
		{
			final x = Math.round(left + i * width / keys);
			final next = Math.round(left + (i + 1) * width / keys);
			final lane = new TouchButton(x, top, MobileImages.get('lane'), next - x, Math.ceil(height));
			lane.color = LANE_COLORS.get(Main.gfxLetter[Main.gfxIndex[mania][i]]) & 0xFFFFFF;
			lane.startOnly = false;
			lane.pressedScale = 1;
			lane.idleAlpha = idle;
			lane.pressedAlpha = held;
			lane.alpha = idle;
			lane.antialiasing = false;
			lanes.push(lane);
			add(lane);
		}
	}
}

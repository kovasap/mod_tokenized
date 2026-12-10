// Drive Tokenized's on-map Token Overlay every tactical frame alongside Reforged's HitchanceOverlay
::Tokenized.HooksMod.hook("scripts/ui/screens/tactical/modules/orientation_overlay/orientation_overlay", function(q) {
	q.update = @(__original) { function update()
	{
		__original();
		::Tokenized.UI.TokenOverlay.onFrame();
	}}.update;
});

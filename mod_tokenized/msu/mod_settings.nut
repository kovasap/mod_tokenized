{
	local page = ::Tokenized.Mod.ModSettings.addPage("Tokenized");

	page.addTitle("OverlayTitle", "Tactical Token Overlay");
	page.addBooleanSetting(
		"ShowTokenOverlay",
		true,
		"Show On-Map Token Overlay",
		"Display color-coded Darkest Dungeon II style token pills above/below units in tactical combat."
	);
	page.addBooleanSetting(
		"ShowDefenseMeter",
		true,
		"Show Defense Meter Bar",
		"Display each actor's Melee Guard / Dodge charge meter progress in the tactical token overlay."
	);
	page.addBooleanSetting(
		"ShowKillIndicator",
		true,
		"Show Lethal Kill Indicator",
		"Highlight enemies with a clear LETHAL / KILL indicator in attack previews and overlays when your selected attack will deterministically kill them."
	);
	page.addRangeSetting(
		"TokenOverlayScale",
		1.0,
		0.6,
		1.5,
		0.1,
		"Token Overlay Scale",
		"Scale multiplier for the on-map token badges."
	);

	page.addDivider("CombatDivider");
	page.addTitle("CombatTitle", "Combat Logging & Debug");
	page.addBooleanSetting(
		"VerboseTokenLogs",
		true,
		"Detailed Token Combat Logs",
		"Log every token application, cancellation, resistance check, and consumption to the tactical combat log."
	);
	page.addBooleanSetting(
		"EnableDebugTools",
		false,
		"Enable Debug Helpers",
		"Enable debug console helpers (::Tokenized.Debug) for spawning, clearing, and inspecting tokens during testing."
	);
}

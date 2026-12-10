::Tokenized <- {
	ID = "mod_tokenized",
	Name = "Tokenized",
	Version = "0.1.0",
	GitHubURL = "",
	Const = {},
	Tokens = {},
	Combat = {},
	Stats = {},
	UI = {},
	Debug = {},
	Temp = {
		ActiveAoESkillCounter = null,
		PendingOffensiveTokensConsumed = {},
		IsPredicting = false,
		CurrentAttackContext = null
	}
};

::Tokenized.HooksMod <- ::Hooks.register(::Tokenized.ID, ::Tokenized.Version, ::Tokenized.Name);
::Tokenized.HooksMod.require([
	"mod_reforged >= 0.9.0",
	"mod_hardened >= 1.27.0",
	"mod_msu >= 1.9.0",
	"mod_dynamic_perks >= 0.5.0",
	"mod_nested_tooltips >= 0.5.5",
	"mod_modern_hooks >= 0.4.10"
]);

::Tokenized.HooksMod.queue([">mod_reforged", ">mod_hardened"], function() {
	::includeFiles(::IO.enumerateFiles("mod_tokenized/hooks_early"));
}, ::Hooks.QueueBucket.Early);

::Tokenized.HooksMod.queue([">mod_reforged", ">mod_hardened"], function() {
	::Tokenized.Mod <- ::MSU.Class.Mod(::Tokenized.ID, ::Tokenized.Version, ::Tokenized.Name);

	::include("mod_tokenized/load");
	::include("mod_tokenized/ui/load");
});

::Tokenized.HooksMod.queue([">mod_reforged", ">mod_hardened"], function() {
	::includeFiles(::IO.enumerateFiles("mod_tokenized/hooks_last"));
}, ::Hooks.QueueBucket.Last);

::Tokenized.HooksMod.queue([">mod_reforged", ">mod_hardened"], function() {
	::includeFiles(::IO.enumerateFiles("mod_tokenized/hooks_first_world_init"));
}, ::Hooks.QueueBucket.FirstWorldInit);

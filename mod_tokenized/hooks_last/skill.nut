// Last-bucket overrides (guaranteed to run AFTER Hardened's hooks_last)
// Ensure Hardened's hit-chance cap override never re-clamps our 100% deterministic hits to 95%
::Tokenized.HooksMod.hook("scripts/skills/skill", function(q) {
	q.getHitchance = @(__original) function( _targetEntity )
	{
		if (!this.isAttack() || !this.isUsingHitchance()) return 100;
		local actor = this.getContainer().getActor();
		if (::MSU.isNull(actor) || ::MSU.isNull(_targetEntity)) return 100;
		return ::Tokenized.Combat.calculateHitChance(this, actor, _targetEntity);
	};
});

// Phase 2 Reach Overhaul: Reach Advantage grants +10% melee damage + Dodge bypass/Riposte prevention
::Tokenized.HooksMod.hook("scripts/skills/special/rf_reach", function(q) {
	q.create = @(__original) function()
	{
		__original();
		this.m.Description = "Reach Advantage grants +10% melee damage, ignores 1 regular Dodge token, and prevents Riposte at Reach difference >= 2.";
	};

	q.onAnySkillUsed = @() function( _skill, _targetEntity, _properties )
	{
		if (this.hasReachAdvantage(_skill, _targetEntity, _properties))
		{
			_properties.MeleeDamageMult *= (1.0 + ::Tokenized.Const.Combat.ReachAdvantageDamageBonus);
		}
	};

	q.onGetHitFactors = @() function( _skill, _targetTile, _tooltip )
	{
		// Handled cleanly inside skill.getHitFactors in Tokenized
	};
});

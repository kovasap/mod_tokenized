// Phase 2 Crowded Overhaul: 2-tile melee attacks with adjacent enemies suffer -15% damage instead of hit malus
::Tokenized.HooksMod.hook("scripts/skills/special/rf_polearm_adjacency", function(q) {
	q.create = @(__original) function()
	{
		__original();
		this.m.Description = "Long-range melee attacks deal -15% damage when crowded by adjacent enemies.";
	};

	q.onAnySkillUsed = @() function( _skill, _targetEntity, _properties )
	{
		if (this.getModifierForSkill(_skill) < 0)
		{
			_properties.DamageTotalMult *= (1.0 - ::Tokenized.Const.Combat.CrowdedDamagePenalty);
		}
	};
});

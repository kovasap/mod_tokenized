// Phase 2 Stat Scaling hook: wires MSk/RSk prowess damage, MDef/RDef passive DR,
// Surround damage, Elevation damage, and deterministic Ranged Cover into tk_token_manager.
::Tokenized.HooksMod.hook("scripts/skills/special/tk_token_manager", function(q) {
	q.onAnySkillUsed = @() function( _skill, _targetEntity, _properties )
	{
		if (!_skill.isAttack()) return;

		local actor = this.getContainer().getActor();
		local isRanged = _skill.isRanged();
		local cfg = ::Tokenized.Const.Combat;

		// 1. Melee / Ranged Prowess damage scaling (MSk/RSk)
		_properties.DamageTotalMult *= ::Tokenized.Combat.getSkillProwessDamageMult(actor, isRanged);

		if (::MSU.isNull(_targetEntity) || !_targetEntity.isAlive()) return;

		// 2. Deterministic Ranged Cover penalty (-50% damage, replaces 75% scatter RNG)
		if (isRanged && ::Tokenized.Combat.isRangedTargetInCover(actor, _skill, _targetEntity))
		{
			_properties.DamageTotalMult *= cfg.CoverDamageMult;
		}

		// 3. Elevation damage modifier (+15% high ground / -15% uphill)
		if (actor.isPlacedOnMap() && _targetEntity.isPlacedOnMap())
		{
			local levelDiff = actor.getTile().Level - _targetEntity.getTile().Level;
			if (levelDiff > 0)
			{
				_properties.DamageTotalMult *= (1.0 + cfg.HighGroundDamageBonus);
			}
			else if (levelDiff < 0)
			{
				_properties.DamageTotalMult *= (1.0 - cfg.LowGroundDamagePenalty);
			}
		}

		// 4. Surround deterministic damage bonus (+10% per extra surrounding ally)
		if (!isRanged && !_targetEntity.getSkills().hasSkill("perk.underdog"))
		{
			local surroundCount = _targetEntity.getSurroundedCount();
			if (surroundCount > 0)
			{
				local perAlly = cfg.SurroundDamagePerAlly;
				if (actor.getSkills().hasSkill("perk.backstabber")) perAlly *= 2.0;
				_properties.DamageTotalMult *= (1.0 + surroundCount * perAlly);
			}
		}
	};

	q.onBeingAttacked = @() function( _attacker, _skill, _properties )
	{
		if (!_skill.isAttack()) return;

		local defender = this.getContainer().getActor();
		// Passive MDef / RDef damage mitigation even when out of Block/Dodge tokens
		_properties.DamageReceivedTotalMult *= ::Tokenized.Combat.getPassiveDefenseMult(defender, _skill.isRanged());
	};
});

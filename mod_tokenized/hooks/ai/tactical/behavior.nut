// Phase 5 Tactical AI Extension: Teach AI to respect Stealth, Taunt, Guarded,
// Combo payoffs, Token-stripping, and deterministic Kill priorities.
::Tokenized.HooksMod.hook("scripts/ai/tactical/behavior", function(q) {
	q.queryTargetValue = @(__original) function( _entity, _target, _skill = null )
	{
		if (::MSU.isNull(_entity) || ::MSU.isNull(_target) || !_target.isAlive()) return 0.0;

		// 1. Stealth enforcement: non-adjacent single-target skills cannot target Stealth
		if (::Tokenized.Tokens.hasToken(_target, "tk.stealth"))
		{
			if (_skill == null || !_skill.isAOE())
			{
				local dist = (_entity.isPlacedOnMap() && _target.isPlacedOnMap()) ? _entity.getTile().getDistanceTo(_target.getTile()) : 1;
				if ((_skill != null && _skill.isRanged()) || dist > 1)
				{
					return 0.0;
				}
			}
		}

		// 2. Guarded evaluation: score against the guardian who will intercept the attack
		local evalTarget = (_skill != null) ? ::Tokenized.Combat.getEffectiveTarget(_skill, _target) : _target;
		local score = __original(_entity, evalTarget, _skill);

		// 3. Taunt compulsion
		if (::Tokenized.Tokens.hasToken(_target, "tk.taunt"))
		{
			score *= 4.0;
		}

		if (_skill != null && _skill.isAttack())
		{
			// 4. Deterministic Kill priority
			local outcome = ::Tokenized.Combat.predictAttackOutcome(_skill, _entity, _target);
			if (outcome != null && outcome.GuaranteedKill)
			{
				score *= 1.65;
			}
			else if (outcome != null && outcome.WillKill)
			{
				score *= 1.30;
			}

			// 5. Combo payoff priority
			if (::Tokenized.Tokens.hasToken(evalTarget, "tk.combo") && ("TK_ComboDesc" in _skill.m) && _skill.m.TK_ComboDesc != "")
			{
				score *= 1.45;
			}

			// 6. Token-stripping vs heavy-commit heuristic
			local hasHeavyDef = ::Tokenized.Tokens.hasToken(evalTarget, "tk.block_plus") || ::Tokenized.Tokens.hasToken(evalTarget, "tk.dodge_plus");
			if (hasHeavyDef)
			{
				local isStripper = (_skill.getActionPointCost() <= 3) || _skill.isAOE()
					|| ("TK_StripBlockStacks" in _skill.m && _skill.m.TK_StripBlockStacks > 0)
					|| _skill.getID() == "actives.split_shield" || _skill.getID() == "actives.crush_armor" || _skill.getID() == "actives.demolish_armor";

				if (isStripper)
				{
					score *= 1.35;
				}
				else if (::Tokenized.Tokens.hasToken(_entity, "tk.crit") || ::Tokenized.Tokens.hasToken(_entity, "tk.strength"))
				{
					// Don't waste Crit/Strength into Block+/Dodge+ if an unblocked target exists
					score *= 0.55;
				}
			}
		}

		return score;
	};
});

// Phase 3 Weapon Skills: Daggers, Spears, and Polearms (Vanilla + Reforged + Hardened)

// --- DAGGERS: Combo Assassins, Cheap Strippers & Block Bypass ---
::Tokenized.HooksMod.hook("scripts/skills/actives/stab", function(q) {
	q.onScheduledTargetHit = @(__original) function( _info )
	{
		local target = _info.TargetEntity;
		local hadDef = !::MSU.isNull(target) && (::Tokenized.Tokens.hasToken(target, "tk.block") || ::Tokenized.Tokens.hasToken(target, "tk.block_plus") || ::Tokenized.Tokens.hasToken(target, "tk.dodge") || ::Tokenized.Tokens.hasToken(target, "tk.dodge_plus"));
		__original(_info);
		if (!::MSU.isNull(target) && target.isAlive() && !hadDef)
		{
			::Tokenized.Tokens.addToken(target, "tk.combo", 1, { IgnoreResistance = true });
		}
	};
});

::Tokenized.HooksMod.hook("scripts/skills/actives/puncture", function(q) {
	q.create = @(__original) function()
	{
		__original();
		this.m.TK_IgnoreBlockLevel = 2; // Ignores Armor AND Block/Block+
	};
});

::Tokenized.HooksMod.hook("scripts/skills/actives/deathblow_skill", function(q) {
	q.create = @(__original) function()
	{
		__original();
		this.m.TK_ComboDesc = "Guaranteed Crit burst (+50% damage & max roll)";
	};
	q.onAnySkillUsed = @(__original) function( _skill, _targetEntity, _properties )
	{
		__original(_skill, _targetEntity, _properties);
		if (_skill == this && !::MSU.isNull(_targetEntity))
		{
			if (::Tokenized.Tokens.hasToken(_targetEntity, "tk.combo")
				|| ::Tokenized.Tokens.hasToken(_targetEntity, "tk.daze")
				|| ::Tokenized.Tokens.hasToken(_targetEntity, "tk.stun")
				|| ::Tokenized.Tokens.hasToken(_targetEntity, "tk.immobilize"))
			{
				_properties.DamageTotalMult *= 1.50;
				_properties.DamageRegularMin = _properties.DamageRegularMax;
			}
		}
	};
});

// --- SPEARS: Zone Control, Immobilize & Reach Block ---
foreach (spearScript in ["scripts/skills/actives/thrust", "scripts/skills/actives/prong_skill"])
{
	::Tokenized.HooksMod.hook(spearScript, function(q) {
		q.create = @(__original) function()
		{
			__original();
			this.m.TK_ComboDesc = "Inflict Immobilize";
		};
		q.onScheduledTargetHit = @(__original) function( _info )
		{
			__original(_info);
			if (!::MSU.isNull(_info.User) && _info.User.isAlive() && ::Tokenized.Combat.hasReachAdvantage(_info.User, _info.TargetEntity))
			{
				::Tokenized.Tokens.addToken(_info.User, "tk.block", 1, { IgnoreResistance = true });
			}
		};
		q.TK_onComboHit = @() function( _user, _target, _hitInfo )
		{
			::Tokenized.Tokens.addToken(_target, "tk.immobilize", 1, { Attacker = _user, ComboGuaranteed = true });
		};
	});
}

// --- POLEARMS: Safe Combo Setup & Formation Disruption ---
foreach (poleSetup in ["scripts/skills/actives/impale", "scripts/skills/actives/strike_skill", "scripts/skills/actives/rupture", "scripts/skills/actives/reap_skill"])
{
	::Tokenized.HooksMod.hook(poleSetup, function(q) {
		q.create = @(__original) function()
		{
			__original();
			this.m.TK_ApplyTokens = [{ ID = "tk.combo", Stacks = 1, Target = "target" }];
		};
	});
}

::Tokenized.HooksMod.hook("scripts/skills/actives/hook", function(q) {
	q.onUse = @(__original) function( _user, _targetTile )
	{
		local target = _targetTile.IsOccupiedByActor ? _targetTile.getEntity() : null;
		local ret = __original(_user, _targetTile);
		if (ret && !::MSU.isNull(target) && target.isAlive())
		{
			::Tokenized.Tokens.stripPositiveTokens(target, ["tk.guarded", "tk.riposte"], 2);
			::Tokenized.Tokens.addToken(target, "tk.vulnerable", 1, { Attacker = _user });
		}
		return ret;
	};
});

::Tokenized.HooksMod.hook("scripts/skills/actives/repel", function(q) {
	q.onUse = @(__original) function( _user, _targetTile )
	{
		local target = _targetTile.IsOccupiedByActor ? _targetTile.getEntity() : null;
		local ret = __original(_user, _targetTile);
		if (ret && !::MSU.isNull(target) && target.isAlive())
		{
			::Tokenized.Tokens.stripPositiveTokens(target, ["tk.guarded", "tk.riposte"], 2);
			::Tokenized.Tokens.addToken(target, "tk.immobilize", 1, { Attacker = _user });
		}
		return ret;
	};
});

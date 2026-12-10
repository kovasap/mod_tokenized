// Phase 3 Weapon Skills: Hammers, Cleavers, and Flails (Vanilla + Reforged + Hardened)

// --- HAMMERS: Armor Destruction & Block -> Vulnerable Conversion ---
foreach (hammerBasic in ["scripts/skills/actives/hammer", "scripts/skills/actives/batter_skill"])
{
	::Tokenized.HooksMod.hook(hammerBasic, function(q) {
		q.onScheduledTargetHit = @(__original) function( _info )
		{
			__original(_info);
			if (!::MSU.isNull(_info.TargetEntity) && _info.TargetEntity.isAlive())
			{
				local bodyMax = _info.TargetEntity.getArmorMax(::Const.BodyPart.Body);
				local bodyCur = _info.TargetEntity.getArmor(::Const.BodyPart.Body);
				if (bodyMax <= 0 || bodyCur <= bodyMax * 0.5)
				{
					::Tokenized.Tokens.addToken(_info.TargetEntity, "tk.vulnerable", 1, { Attacker = _info.User });
				}
			}
		};
	});
}

foreach (hammerCrush in ["scripts/skills/actives/crush_armor", "scripts/skills/actives/demolish_armor_skill"])
{
	::Tokenized.HooksMod.hook(hammerCrush, function(q) {
		q.onScheduledTargetHit = @(__original) function( _info )
		{
			local target = _info.TargetEntity;
			local blockStacks = !::MSU.isNull(target) ? (::Tokenized.Tokens.getStacks(target, "tk.block") + ::Tokenized.Tokens.getStacks(target, "tk.block_plus")) : 0;
			__original(_info);
			if (!::MSU.isNull(target) && target.isAlive())
			{
				// Converts enemy Block/Block+ directly into Vulnerable!
				if (blockStacks > 0)
				{
					::Tokenized.Tokens.stripPositiveTokens(target, ["tk.block_plus", "tk.block"], 99);
					::Tokenized.Tokens.addToken(target, "tk.vulnerable", ::Math.min(3, blockStacks), { Attacker = _info.User, IgnoreResistance = true });
				}
				else
				{
					::Tokenized.Tokens.addToken(target, "tk.vulnerable", 1, { Attacker = _info.User });
				}
			}
		};
	});
}

foreach (hammerStagger in ["scripts/skills/actives/smite_skill", "scripts/skills/actives/shatter_skill"])
{
	::Tokenized.HooksMod.hook(hammerStagger, function(q) {
		q.create = @(__original) function()
		{
			__original();
			this.m.TK_ApplyTokens = [
				{ ID = "tk.daze", Stacks = 1, Target = "target" },
				{ ID = "tk.vulnerable", Stacks = 1, Target = "target" }
			];
		};
	});
}

::Tokenized.HooksMod.hook("scripts/skills/actives/rf_pummel_skill", function(q) {
	q.create = @(__original) function()
	{
		__original();
		this.m.TK_ApplyTokens = [
			{ ID = "tk.combo", Stacks = 1, Target = "target" },
			{ ID = "tk.daze", Stacks = 1, Target = "target" }
		];
	};
});

// --- CLEAVERS: Bleed, Combo Payoff & Vulnerable Executes ---
foreach (cleaveExec in ["scripts/skills/actives/decapitate", "scripts/skills/actives/rf_gouge_skill"])
{
	::Tokenized.HooksMod.hook(cleaveExec, function(q) {
		q.create = @(__original) function()
		{
			__original();
			this.m.TK_ComboDesc = "Gain 1x Crit for massive execute damage";
		};
		q.onAnySkillUsed = @(__original) function( _skill, _targetEntity, _properties )
		{
			__original(_skill, _targetEntity, _properties);
			if (_skill == this && !::MSU.isNull(_targetEntity))
			{
				if (::Tokenized.Tokens.hasToken(_targetEntity, "tk.combo") || ::Tokenized.Tokens.hasToken(_targetEntity, "tk.vulnerable"))
				{
					_properties.DamageTotalMult *= 1.35;
				}
			}
		};
		q.TK_onComboHit = @() function( _user, _target, _hitInfo )
		{
			::Tokenized.Tokens.addToken(_user, "tk.crit", 1, { IgnoreResistance = true });
		};
	});
}

::Tokenized.HooksMod.hook("scripts/skills/actives/whip_skill", function(q) {
	q.create = @(__original) function()
	{
		__original();
		this.m.TK_ApplyTokens = [{ ID = "tk.blind", Stacks = 1, Target = "target" }];
	};
});

::Tokenized.HooksMod.hook("scripts/skills/actives/disarm_skill", function(q) {
	q.onUse = @(__original) function( _user, _targetTile )
	{
		local target = _targetTile.IsOccupiedByActor ? _targetTile.getEntity() : null;
		local ret = __original(_user, _targetTile);
		if (ret && !::MSU.isNull(target) && target.isAlive())
		{
			::Tokenized.Tokens.stripPositiveTokens(target, ["tk.strength", "tk.crit", "tk.riposte"], 3);
			::Tokenized.Tokens.addToken(target, "tk.weak", 2, { Attacker = _user });
		}
		return ret;
	};
});

// --- FLAILS: Anti-Block & Multi-Hit Token Strippers ---
foreach (flailLash in ["scripts/skills/actives/lash_skill", "scripts/skills/actives/rf_lash_pole_skill"])
{
	::Tokenized.HooksMod.hook(flailLash, function(q) {
		q.create = @(__original) function()
		{
			__original();
			this.m.TK_IsHeadTargeting = true;
			this.m.TK_ComboDesc = "Inflict Daze + gain 1x Crit";
		};
		q.TK_onComboHit = @() function( _user, _target, _hitInfo )
		{
			::Tokenized.Tokens.addToken(_target, "tk.daze", 1, { Attacker = _user, ComboGuaranteed = true });
			::Tokenized.Tokens.addToken(_user, "tk.crit", 1, { IgnoreResistance = true });
		};
	});
}

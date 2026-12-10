// Phase 3 Weapon Skills: Swords, Axes, and Maces (Vanilla + Reforged + Hardened)

// --- SWORDS: Tempo, Riposte, Dodge, Combo Consumers ---
::Tokenized.HooksMod.hook("scripts/skills/actives/slash", function(q) {
	q.create = @(__original) function()
	{
		__original();
		this.m.TK_ComboDesc = "Gain 1x Dodge";
	};
	q.TK_onComboHit = @() function( _user, _target, _hitInfo )
	{
		::Tokenized.Tokens.addToken(_user, "tk.dodge", 1, { IgnoreResistance = true });
	};
});

::Tokenized.HooksMod.hook("scripts/skills/actives/rf_sword_thrust_skill", function(q) {
	q.create = @(__original) function()
	{
		__original();
		this.m.TK_ComboDesc = "Gain 1x Riposte";
	};
	q.TK_onComboHit = @() function( _user, _target, _hitInfo )
	{
		::Tokenized.Tokens.addToken(_user, "tk.riposte", 1, { IgnoreResistance = true });
	};
});

::Tokenized.HooksMod.hook("scripts/skills/actives/riposte", function(q) {
	q.onUse = @(__original) function( _user, _targetTile )
	{
		local ret = __original(_user, _targetTile);
		if (ret)
		{
			// Replace vanilla miss-only riposte effect with 2x DD2 Riposte tokens (triggers on hit or miss!)
			_user.getSkills().removeByID("effects.riposte");
			::Tokenized.Tokens.addToken(_user, "tk.riposte", 2, { IgnoreResistance = true });
			if (_user.getSkills().hasSkill("perk.mastery.sword"))
			{
				::Tokenized.Tokens.addToken(_user, "tk.block", 1, { IgnoreResistance = true });
			}
		}
		return ret;
	};
});

::Tokenized.HooksMod.hook("scripts/skills/actives/lunge_skill", function(q) {
	q.onAnySkillUsed = @(__original) function( _skill, _targetEntity, _properties )
	{
		__original(_skill, _targetEntity, _properties);
		if (_skill == this)
		{
			local actor = this.getContainer().getActor();
			if (::Tokenized.Tokens.hasToken(actor, "tk.speed") || ::Tokenized.Tokens.hasToken(actor, "tk.dodge") || ::Tokenized.Tokens.hasToken(actor, "tk.dodge_plus"))
			{
				_properties.DamageTotalMult *= 1.40;
			}
		}
	};
	q.onUse = @(__original) function( _user, _targetTile )
	{
		local target = _targetTile.IsOccupiedByActor ? _targetTile.getEntity() : null;
		local ret = __original(_user, _targetTile);
		if (ret)
		{
			if (::Tokenized.Tokens.hasToken(_user, "tk.speed")) ::Tokenized.Tokens.consumeToken(_user, "tk.speed", 1);
			else if (::Tokenized.Tokens.hasToken(_user, "tk.dodge")) ::Tokenized.Tokens.consumeToken(_user, "tk.dodge", 1);

			if (!::MSU.isNull(target) && !target.isAlive())
			{
				::Tokenized.Tokens.addToken(_user, "tk.dodge", 1, { IgnoreResistance = true });
			}
		}
		return ret;
	};
});

::Tokenized.HooksMod.hook("scripts/skills/actives/gash_skill", function(q) {
	q.create = @(__original) function()
	{
		__original();
		this.m.TK_ApplyTokens = [{ ID = "tk.vulnerable", Stacks = 1, Target = "target" }];
	};
});

::Tokenized.HooksMod.hook("scripts/skills/actives/overhead_strike", function(q) {
	q.create = @(__original) function()
	{
		__original();
		this.m.TK_IsHeadTargeting = true;
		this.m.TK_ApplyTokens = [{ ID = "tk.combo", Stacks = 1, Target = "target" }];
	};
});

::Tokenized.HooksMod.hook("scripts/skills/actives/split", function(q) {
	q.create = @(__original) function()
	{
		__original();
		this.m.TK_ApplyTokens = [{ ID = "tk.vulnerable", Stacks = 1, Target = "target" }];
	};
});

// --- AXES: Block Shredders & Strength Execution ---
foreach (axeScript in ["scripts/skills/actives/chop", "scripts/skills/actives/rf_hew_skill"])
{
	::Tokenized.HooksMod.hook(axeScript, function(q) {
		q.create = @(__original) function()
		{
			__original();
			this.m.TK_StripBlockStacks = 1; // Consumes 1 on hit + strips 1 extra = 2 Block shredded!
		};
	});
}

::Tokenized.HooksMod.hook("scripts/skills/actives/split_man", function(q) {
	q.create = @(__original) function()
	{
		__original();
		this.m.TK_StripBlockStacks = 1;
	};
});

::Tokenized.HooksMod.hook("scripts/skills/actives/round_swing", function(q) {
	q.onUse = @(__original) function( _user, _targetTile )
	{
		local enemies = 0;
		foreach (t in ::MSU.Tile.getNeighbors(_user.getTile()))
		{
			if (t.IsOccupiedByActor && !_user.isAlliedWith(t.getEntity())) enemies++;
		}
		local ret = __original(_user, _targetTile);
		if (ret && enemies >= 3)
		{
			::Tokenized.Tokens.addToken(_user, "tk.strength", 1, { IgnoreResistance = true });
		}
		return ret;
	};
});

::Tokenized.HooksMod.hook("scripts/skills/actives/split_shield", function(q) {
	q.onUse = @(__original) function( _user, _targetTile )
	{
		local target = _targetTile.IsOccupiedByActor ? _targetTile.getEntity() : null;
		local ret = __original(_user, _targetTile);
		if (ret && !::MSU.isNull(target) && target.isAlive())
		{
			// Strips ALL Block / Block+ and applies Vulnerable (+ Daze with Axe Mastery)
			local stripped = ::Tokenized.Tokens.stripPositiveTokens(target, ["tk.block_plus", "tk.block"], 99);
			::Tokenized.Tokens.addToken(target, "tk.vulnerable", 1, { Attacker = _user, IgnoreResistance = stripped > 0 });
			if (_user.getSkills().hasSkill("perk.mastery.axe"))
			{
				::Tokenized.Tokens.addToken(target, "tk.daze", 1, { Attacker = _user });
			}
		}
		return ret;
	};
});

foreach (beardedScript in ["scripts/skills/actives/rf_bearded_blade_skill", "scripts/skills/actives/hd_bearded_blade_skill"])
{
	::Tokenized.HooksMod.hook(beardedScript, function(q) {
		q.onUse = @(__original) function( _user, _targetTile )
		{
			local target = _targetTile.IsOccupiedByActor ? _targetTile.getEntity() : null;
			local ret = __original(_user, _targetTile);
			if (ret && !::MSU.isNull(target) && target.isAlive())
			{
				::Tokenized.Tokens.stripPositiveTokens(target, ["tk.riposte", "tk.strength"], 2);
				::Tokenized.Tokens.addToken(target, "tk.weak", 1, { Attacker = _user });
			}
			return ret;
		};
	});
}

// --- MACES: Daze, Stun & Weak Control ---
foreach (maceBasic in ["scripts/skills/actives/bash", "scripts/skills/actives/cudgel_skill", "scripts/skills/actives/crumble_skill"])
{
	::Tokenized.HooksMod.hook(maceBasic, function(q) {
		q.create = @(__original) function()
		{
			__original();
			this.m.TK_ApplyTokens = [
				{ ID = "tk.daze", Stacks = 1, Target = "target" },
				{ ID = "tk.weak", Stacks = 1, Target = "target" }
			];
		};
	});
}

foreach (maceStun in ["scripts/skills/actives/knock_out", "scripts/skills/actives/strike_down_skill", "scripts/skills/actives/knock_over_skill"])
{
	::Tokenized.HooksMod.hook(maceStun, function(q) {
		q.create = @(__original) function()
		{
			__original();
			this.m.TK_ComboDesc = "Guaranteed Stun";
			this.m.TK_ApplyTokens = [
				{ ID = "tk.daze", Stacks = 1, Target = "target" },
				{ ID = "tk.weak", Stacks = 1, Target = "target" }
			];
		};
		q.TK_onComboHit = @() function( _user, _target, _hitInfo )
		{
			::Tokenized.Tokens.addToken(_target, "tk.stun", 1, { Attacker = _user, ComboGuaranteed = true });
		};
	});
}

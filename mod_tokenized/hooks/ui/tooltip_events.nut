// Phase 2 Stat Breakdown Tooltips: append live Tokenized combat derivations to Character & Tactical tooltips
::Tokenized.HooksMod.hook("scripts/ui/screens/tooltip/tooltip_events", function(q) {
	q.general_queryUIElementTooltipData = @(__original) function( _entityId, _elementId, _elementOwner )
	{
		local ret = __original(_entityId, _elementId, _elementOwner);
		if (ret == null || _entityId == null) return ret;

		local entity = ::Tactical.isActive() ? ::Tactical.getEntityByID(_entityId) : ::World.getEntityByID(_entityId);
		if (::MSU.isNull(entity) || !::MSU.isKindOf(entity, "actor")) return ret;

		if (_elementId == "character-stats.MeleeSkill")
		{
			local dmgPct = ::Math.floor((::Tokenized.Combat.getSkillProwessDamageMult(entity, false) - 1.0) * 100.0 + 0.5);
			local pierce = ::Tokenized.Tokens.getPierce(entity, false, false);
			ret.push({
				id = 901,
				type = "text",
				icon = "ui/icons/regular_damage.png",
				text = "Melee Damage Modifier: " + (dmgPct >= 0 ? ::MSU.Text.colorPositive("+" + dmgPct + "%") : ::MSU.Text.colorNegative(dmgPct + "%"))
			});
			ret.push({
				id = 902,
				type = "text",
				icon = "ui/icons/special.png",
				text = "Melee Token Pierce: " + ::MSU.Text.colorPositive("+" + pierce + "%")
			});
		}
		else if (_elementId == "character-stats.RangedSkill")
		{
			local dmgPct = ::Math.floor((::Tokenized.Combat.getSkillProwessDamageMult(entity, true) - 1.0) * 100.0 + 0.5);
			local pierce = ::Tokenized.Tokens.getPierce(entity, true, false);
			ret.push({
				id = 901,
				type = "text",
				icon = "ui/icons/regular_damage.png",
				text = "Ranged Damage Modifier: " + (dmgPct >= 0 ? ::MSU.Text.colorPositive("+" + dmgPct + "%") : ::MSU.Text.colorNegative(dmgPct + "%"))
			});
			ret.push({
				id = 902,
				type = "text",
				icon = "ui/icons/special.png",
				text = "Ranged Token Pierce: " + ::MSU.Text.colorPositive("+" + pierce + "%")
			});
		}
		else if (_elementId == "character-stats.MeleeDefense")
		{
			local mgr = ::Tokenized.Tokens.getManager(entity);
			local drPct = ::Math.floor((1.0 - ::Tokenized.Combat.getPassiveDefenseMult(entity, false)) * 100.0 + 0.5);
			if (mgr != null)
			{
				local tokenName = mgr.getUpgradedDefenseTokenType(mgr.getDefenseTokenType()) == "tk.dodge_plus" ? "Dodge+"
					: mgr.getDefenseTokenType() == "tk.dodge" ? "Dodge"
					: mgr.getUpgradedDefenseTokenType("tk.block") == "tk.block_plus" ? "Block+" : "Block";
				ret.push({
					id = 901,
					type = "text",
					icon = "ui/icons/melee_defense.png",
					text = "Defense Meter: " + ::MSU.Text.colorPositive("+" + mgr.getMeleeDefenseMeterGainPerTurn() + " / turn") + " (100 = +1 " + tokenName + ")"
				});
			}
			ret.push({
				id = 902,
				type = "text",
				icon = "ui/icons/armor_body.png",
				text = "Passive Melee Damage Reduction: " + ::MSU.Text.colorPositive("-" + drPct + "%")
			});
		}
		else if (_elementId == "character-stats.RangedDefense")
		{
			local mgr = ::Tokenized.Tokens.getManager(entity);
			local drPct = ::Math.floor((1.0 - ::Tokenized.Combat.getPassiveDefenseMult(entity, true)) * 100.0 + 0.5);
			if (mgr != null)
			{
				ret.push({
					id = 901,
					type = "text",
					icon = "ui/icons/ranged_defense.png",
					text = "Ranged Dodge Meter: " + ::MSU.Text.colorPositive("+" + mgr.getRangedDefenseMeterGainPerTurn() + " / turn") + " (100 = +1 Dodge)"
				});
			}
			ret.push({
				id = 902,
				type = "text",
				icon = "ui/icons/armor_body.png",
				text = "Passive Ranged Damage Reduction: " + ::MSU.Text.colorPositive("-" + drPct + "%")
			});
		}
		else if (_elementId == "character-stats.Bravery")
		{
			local debuffRes = ::Tokenized.Tokens.getResistance(entity, "debuff");
			local stunRes = ::Tokenized.Tokens.getResistance(entity, "stun");
			ret.push({
				id = 901,
				type = "text",
				icon = "ui/icons/bravery.png",
				text = "Debuff Resistance: " + ::MSU.Text.colorPositive(debuffRes + "%") + " | Stun/Daze Resistance: " + ::MSU.Text.colorPositive(stunRes + "%")
			});
		}

		return ret;
	};
});

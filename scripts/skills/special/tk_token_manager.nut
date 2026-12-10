// Innate special skill attached to every actor to coordinate token lifecycles,
// Stun Immunity, Poise absorption, Defense Meters, and AoE token consumption.
this.tk_token_manager <- this.inherit("scripts/skills/skill", {
	m = {
		StunImmunityTurns = 0,
		PoiseUsedThisRound = false,
		MeleeDefenseMeter = 0,
		RangedDefenseMeter = 0,
		AttacksLandedCount = 0,
		RangedHitsCount = 0,
		HasMovedThisTurn = false,
		TilesMovedThisTurn = 0,
		AttackedByActorIDs = null,
		CombatStarted = false
	},

	function create()
	{
		this.m.ID = "special.tk_token_manager";
		this.m.Name = "Token Manager";
		this.m.Type = ::Const.SkillType.Special;
		this.m.IsHidden = true;
		this.m.IsSerialized = false;
		this.m.IsActive = false;
		this.m.Order = ::Const.SkillOrder.VeryLast;
		this.m.AttackedByActorIDs = {};
	}

	function isStunImmune()
	{
		return this.m.StunImmunityTurns > 0;
	}

	function grantStunImmunity( _turns = 1 )
	{
		if (_turns > this.m.StunImmunityTurns)
		{
			this.m.StunImmunityTurns = _turns;
		}
	}

	function tryAbsorbDebuffWithPoise( _tokenID )
	{
		if (this.m.PoiseUsedThisRound) return false;
		local actor = this.getContainer().getActor();
		if (actor.getSkills().hasSkill("perk.rf_poise"))
		{
			this.m.PoiseUsedThisRound = true;
			return true;
		}
		return false;
	}

	function getDefenseTokenType()
	{
		local actor = this.getContainer().getActor();
		local offhand = actor.getOffhandItem();
		if (!::MSU.isNull(offhand) && offhand.isItemType(::Const.Items.ItemType.Shield))
		{
			return "tk.block";
		}

		// Check combined armor weight (Hardened/Reforged StaminaModifier is negative)
		local body = actor.getBodyItem();
		local head = actor.getHeadItem();
		local weight = 0;
		if (!::MSU.isNull(body)) weight += ::Math.abs(body.getStaminaModifier());
		if (!::MSU.isNull(head)) weight += ::Math.abs(head.getStaminaModifier());

		if (weight <= ::Tokenized.Const.Stats.LightArmorWeightThreshold)
		{
			return "tk.dodge";
		}
		return "tk.block";
	}

	function getUpgradedDefenseTokenType( _baseType )
	{
		local actor = this.getContainer().getActor();
		if (_baseType == "tk.dodge" && actor.getSkills().hasSkill("perk.nimble"))
		{
			return "tk.dodge_plus";
		}
		if (_baseType == "tk.block" && actor.getSkills().hasSkill("perk.battle_forged"))
		{
			local totalArmor = actor.getArmorMax(::Const.BodyPart.Body) + actor.getArmorMax(::Const.BodyPart.Head);
			if (totalArmor >= 350) return "tk.block_plus";
		}
		return _baseType;
	}

	function getMeleeDefenseMeterGainPerTurn()
	{
		local actor = this.getContainer().getActor();
		local p = actor.getCurrentProperties();
		local gain = ::Math.max(0, p.getMeleeDefense());

		// Dodge perk adds +25% current Initiative to Defense Meter
		if (actor.getSkills().hasSkill("perk.dodge"))
		{
			local initBonus = ::Math.floor(::Math.max(0, actor.getInitiative()) * 0.25);
			gain += initBonus;
		}
		// Brawny adds +10 Defense Meter/turn
		if (actor.getSkills().hasSkill("perk.brawny"))
		{
			gain += 10;
		}
		// Parry perk (1H empty offhand) converts 50% of RDef into MDef Meter
		if (actor.getSkills().hasSkill("perk.hd_parry"))
		{
			local main = actor.getMainhandItem();
			local off = actor.getOffhandItem();
			if (!::MSU.isNull(main) && main.isItemType(::Const.Items.ItemType.OneHanded) && ::MSU.isNull(off))
			{
				gain += ::Math.floor(::Math.max(0, p.getRangedDefense()) * 0.5);
			}
		}

		gain += p.TK_DefenseMeterBonus;
		return ::Math.max(0, gain);
	}

	function getRangedDefenseMeterGainPerTurn()
	{
		local actor = this.getContainer().getActor();
		return ::Math.max(0, actor.getCurrentProperties().getRangedDefense());
	}

	function addDefenseMeter( _amount, _isRanged = false )
	{
		if (_amount <= 0) return;
		local actor = this.getContainer().getActor();
		local threshold = ::Tokenized.Const.Stats.DefenseMeterThreshold;

		if (_isRanged)
		{
			this.m.RangedDefenseMeter += _amount;
			while (this.m.RangedDefenseMeter >= threshold)
			{
				this.m.RangedDefenseMeter -= threshold;
				local tokenType = this.getUpgradedDefenseTokenType("tk.dodge");
				::Tokenized.Tokens.addToken(actor, tokenType, 1, { IgnoreResistance = true });
			}
		}
		else
		{
			this.m.MeleeDefenseMeter += _amount;
			while (this.m.MeleeDefenseMeter >= threshold)
			{
				this.m.MeleeDefenseMeter -= threshold;
				local baseType = this.getDefenseTokenType();
				local tokenType = this.getUpgradedDefenseTokenType(baseType);
				::Tokenized.Tokens.addToken(actor, tokenType, 1, { IgnoreResistance = true });
			}
		}
	}

	function onCombatStarted()
	{
		this.m.CombatStarted = true;
		this.m.StunImmunityTurns = 0;
		this.m.PoiseUsedThisRound = false;
		this.m.MeleeDefenseMeter = 0;
		this.m.RangedDefenseMeter = 0;
		this.m.AttacksLandedCount = 0;
		this.m.RangedHitsCount = 0;
		this.m.AttackedByActorIDs = {};

		local actor = this.getContainer().getActor();
		if (::MSU.isNull(actor) || !actor.isAlive()) return;

		// Pre-charge Defense Meter at MDef * 2 (Decision 6)
		local startCharge = ::Math.floor(this.getMeleeDefenseMeterGainPerTurn() * ::Tokenized.Const.Stats.DefenseMeterStartMult);
		this.addDefenseMeter(startCharge, false);

		// Equipped Shield grants +1 Block (or +1 Block+ for Heavy/Heater/Tower) at combat start
		local offhand = actor.getOffhandItem();
		if (!::MSU.isNull(offhand) && offhand.isItemType(::Const.Items.ItemType.Shield))
		{
			local isHeavyShield = offhand.getMeleeDefense() >= 20;
			::Tokenized.Tokens.addToken(actor, isHeavyShield ? "tk.block_plus" : "tk.block", 1, { IgnoreResistance = true });
		}
	}

	function onNewRound()
	{
		this.m.PoiseUsedThisRound = false;
	}

	function onTurnStart()
	{
		local actor = this.getContainer().getActor();
		this.m.HasMovedThisTurn = false;
		this.m.TilesMovedThisTurn = 0;

		if (this.m.StunImmunityTurns > 0)
		{
			this.m.StunImmunityTurns--;
		}

		// Accumulate MDef and RDef meters at turn start
		this.addDefenseMeter(this.getMeleeDefenseMeterGainPerTurn(), false);
		this.addDefenseMeter(this.getRangedDefenseMeterGainPerTurn(), true);

		// Resilient (Hold Out) auto-cleanses 1 negative token at turn start
		if (actor.getSkills().hasSkill("perk.hold_out"))
		{
			::Tokenized.Tokens.cleanseNegativeTokens(actor, 1);
		}

		// Speed token is consumed upon taking the front-of-round turn
		if (::Tokenized.Tokens.hasToken(actor, "tk.speed"))
		{
			::Tokenized.Tokens.consumeToken(actor, "tk.speed", 1);
		}
	}

	function onMovementFinished()
	{
		this.m.HasMovedThisTurn = true;
		this.m.TilesMovedThisTurn++;

		local actor = this.getContainer().getActor();
		// Break Guarded if our guardian moved away or we moved away from guardian
		local guarded = ::Tokenized.Tokens.getTokenSkill(actor, "tk.guarded");
		if (guarded != null)
		{
			guarded.validateGuardian();
		}
	}

	function onTurnEnd()
	{
		local actor = this.getContainer().getActor();
		// Bulwark: ending turn without moving grants +1 Block+
		if (!this.m.HasMovedThisTurn && actor.getSkills().hasSkill("perk.rf_bulwark"))
		{
			::Tokenized.Tokens.addToken(actor, "tk.block_plus", 1, { IgnoreResistance = true });
		}
		::Tokenized.UI.TokenOverlay.setDirty();
	}

	function onCombatFinished()
	{
		this.m.CombatStarted = false;
		this.m.MeleeDefenseMeter = 0;
		this.m.RangedDefenseMeter = 0;
		this.m.StunImmunityTurns = 0;
		this.m.AttackedByActorIDs = {};
	}
});

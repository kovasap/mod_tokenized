// Base abstract class for all DD2-style Tokens in mod_tokenized
this.tk_token_abstract <- this.inherit("scripts/skills/skill", {
	m = {
		TK_TokenID = "",
		TK_Category = "positive",
		TK_MaxStacks = 3,
		TK_DefaultTurns = 3,
		TK_ExpireMode = "turn3",
		TK_StackTurns = null // Array of remaining turns per stack (FIFO)
	},

	function create()
	{
		this.m.Type = ::Const.SkillType.StatusEffect;
		this.m.IsActive = false;
		this.m.IsStacking = false;
		this.m.IsRemovedAfterBattle = true;
		this.m.IsSerialized = false;
		this.m.IsHidingIconMini = true; // Rendered cleanly by JS Token Overlay instead of cramped vanilla brush strip
		this.m.Order = ::Const.SkillOrder.First + 20;
		this.m.TK_StackTurns = [];
	}

	function initFromDef( _tokenID )
	{
		local def = ::Tokenized.Tokens.getDef(_tokenID);
		this.m.ID = def.ID;
		this.m.TK_TokenID = def.ID;
		this.m.Name = def.Name;
		this.m.Icon = def.Icon;
		this.m.TK_Category = def.Category;
		this.m.TK_MaxStacks = def.MaxStacks;
		this.m.TK_DefaultTurns = def.DefaultTurns;
		this.m.TK_ExpireMode = def.ExpireMode;
	}

	function getStacks()
	{
		return this.m.TK_StackTurns.len();
	}

	function setInitialStacks( _count )
	{
		this.m.TK_StackTurns = [];
		this.addStacks(_count);
	}

	function addStacks( _count )
	{
		for (local i = 0; i < _count; i++)
		{
			if (this.m.TK_StackTurns.len() < this.m.TK_MaxStacks)
			{
				this.m.TK_StackTurns.push(this.m.TK_DefaultTurns);
			}
			else if (this.m.TK_StackTurns.len() > 0)
			{
				// Refresh oldest stack to full duration
				this.m.TK_StackTurns.remove(0);
				this.m.TK_StackTurns.push(this.m.TK_DefaultTurns);
			}
		}
	}

	function consumeStacks( _count = 1 )
	{
		local consumed = 0;
		while (consumed < _count && this.m.TK_StackTurns.len() > 0)
		{
			this.m.TK_StackTurns.remove(0);
			consumed++;
		}
		if (this.m.TK_StackTurns.len() <= 0)
		{
			this.removeSelf();
		}
		return consumed;
	}

	function getRemainingTurnsSummary()
	{
		if (this.m.TK_StackTurns.len() == 0) return "";
		local s = "";
		foreach (idx, t in this.m.TK_StackTurns)
		{
			if (idx > 0) s += ", ";
			s += t + "t";
		}
		return s;
	}

	function getName()
	{
		local stacks = this.getStacks();
		if (stacks > 1)
			return this.m.Name + " (x" + stacks + ")";
		return this.m.Name;
	}

	function getTooltip()
	{
		local ret = [
			{
				id = 1,
				type = "title",
				text = this.getName()
			},
			{
				id = 2,
				type = "description",
				text = this.getDescription()
			}
		];

		local summary = this.getRemainingTurnsSummary();
		if (summary != "")
		{
			ret.push({
				id = 10,
				type = "text",
				icon = "ui/icons/special.png",
				text = "Stacks: " + ::MSU.Text.colorNeutral(this.getStacks() + " / " + this.m.TK_MaxStacks) + " (Remaining: " + summary + ")"
			});
		}

		return ret;
	}

	function onTurnEnd()
	{
		if (this.m.TK_ExpireMode == "turn3")
		{
			for (local i = this.m.TK_StackTurns.len() - 1; i >= 0; i--)
			{
				this.m.TK_StackTurns[i]--;
				if (this.m.TK_StackTurns[i] <= 0)
				{
					this.m.TK_StackTurns.remove(i);
				}
			}
			if (this.m.TK_StackTurns.len() <= 0)
			{
				this.removeSelf();
			}
		}
		else if (this.m.TK_ExpireMode == "decay1")
		{
			this.consumeStacks(1);
		}
		else if (this.m.TK_ExpireMode == "turn1")
		{
			this.removeSelf();
		}

		::Tokenized.UI.TokenOverlay.setDirty();
	}

	function onRoundEnd()
	{
		if (this.m.TK_ExpireMode == "round")
		{
			this.removeSelf();
			::Tokenized.UI.TokenOverlay.setDirty();
		}
	}
});

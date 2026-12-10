this.tk_token_stealth <- this.inherit("scripts/skills/tokens/tk_token_abstract", {
	m = {},
	function create()
	{
		this.tk_token_abstract.create();
		this.initFromDef("tk.stealth");
		this.m.Description = "Cannot be directly targeted by single-target ranged or non-adjacent attacks. Decays by 1 stack at turn end, and is broken immediately upon attacking or receiving Taunt.";
	}

	function onUpdate( _properties )
	{
		_properties.TargetAttractionMult *= 0.1;
	}

	function onAnySkillExecuted( _skill, _targetTile, _targetEntity, _forFree )
	{
		if (_skill.isAttack())
		{
			this.removeSelf();
			::Tokenized.UI.TokenOverlay.setDirty();
		}
	}
});

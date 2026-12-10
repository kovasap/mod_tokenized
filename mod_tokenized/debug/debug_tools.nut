// Debug helpers for playtesting tokens in tactical combat
::Tokenized.Debug <- {
	function getActiveOrHoveredActor()
	{
		if (!::Tactical.isActive()) return null;
		local hovered = ::Tactical.TurnSequenceBar.m.ActiveEntityMouseHover;
		if (!::MSU.isNull(hovered) && hovered.isAlive()) return hovered;
		return ::Tactical.TurnSequenceBar.getActiveEntity();
	}

	function grant( _tokenID, _stacks = 1, _actor = null )
	{
		local target = _actor != null ? _actor : this.getActiveOrHoveredActor();
		if (::MSU.isNull(target)) return false;
		return ::Tokenized.Tokens.addToken(target, _tokenID, _stacks, { IgnoreResistance = true });
	}

	function clearAll( _actor = null )
	{
		local target = _actor != null ? _actor : this.getActiveOrHoveredActor();
		if (::MSU.isNull(target)) return;
		foreach (tokenID, _ in ::Tokenized.Const.TokenDefs)
		{
			::Tokenized.Tokens.removeToken(target, tokenID, 99);
		}
	}

	function dump( _actor = null )
	{
		local target = _actor != null ? _actor : this.getActiveOrHoveredActor();
		if (::MSU.isNull(target)) return;
		local tokens = ::Tokenized.Tokens.getActorTokensUIData(target);
		::logInfo("=== Tokenized Dump: " + target.getName() + " ===");
		foreach (t in tokens)
		{
			::logInfo("  " + t.id + " x" + t.stacks + " (" + t.category + ")");
		}
	}
};

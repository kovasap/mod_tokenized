"use strict";

var Tokenized = Tokenized || { Hooks: {} };

Tokenized.Hooks.TacticalScreen_createDIV = TacticalScreen.prototype.createDIV;
TacticalScreen.prototype.createDIV = function( _parentDiv )
{
	Tokenized.Hooks.TacticalScreen_createDIV.call(this, _parentDiv);
	this.mTK_TokenOverlay = new TK_TokenOverlay();
	this.mTK_TokenOverlay.create(this.mContainer);
};

Tokenized.Hooks.TacticalScreen_destroyDIV = TacticalScreen.prototype.destroyDIV;
TacticalScreen.prototype.destroyDIV = function()
{
	if (this.mTK_TokenOverlay !== null && this.mTK_TokenOverlay !== undefined)
	{
		this.mTK_TokenOverlay.destroy();
		this.mTK_TokenOverlay = null;
	}
	Tokenized.Hooks.TacticalScreen_destroyDIV.call(this);
};

TacticalScreen.prototype.TK_setTokenOverlay = function( _entries )
{
	if (this.mTK_TokenOverlay !== null && this.mTK_TokenOverlay !== undefined)
	{
		this.mTK_TokenOverlay.setData(_entries);
	}
};

TacticalScreen.prototype.TK_clearTokenOverlay = function()
{
	if (this.mTK_TokenOverlay !== null && this.mTK_TokenOverlay !== undefined)
	{
		this.mTK_TokenOverlay.clear();
	}
};

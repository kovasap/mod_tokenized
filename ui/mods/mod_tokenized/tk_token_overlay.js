"use strict";

var TK_TokenOverlay = function()
{
	this.mContainer = null;
	this.mNodes = {};
};

TK_TokenOverlay.prototype.create = function( _parentDiv )
{
	this.mContainer = $('<div class="tk-token-overlay"/>');
	_parentDiv.prepend(this.mContainer);
};

TK_TokenOverlay.prototype.destroy = function()
{
	this.clear();
	if (this.mContainer !== null)
	{
		this.mContainer.remove();
		this.mContainer = null;
	}
};

TK_TokenOverlay.prototype.clear = function()
{
	for (var id in this.mNodes)
	{
		this.mNodes[id].remove();
	}
	this.mNodes = {};
};

TK_TokenOverlay.prototype.setData = function( _entries )
{
	if (this.mContainer === null)
		return;

	var seen = {};
	var centerX = window.innerWidth * 0.5;
	var centerY = window.innerHeight * 0.5;

	for (var i = 0; i < _entries.length; i++)
	{
		var e = _entries[i];
		seen[e.id] = true;

		var node = this.mNodes[e.id];
		if (node === undefined)
		{
			node = $('<div class="tk-actor-anchor"/>');
			this.mContainer.append(node);
			this.mNodes[e.id] = node;
		}

		// Render Kill / Damage Banner (Decision 2: clear lethal indicator)
		var html = '';
		if (e.kill !== null && e.kill !== undefined)
		{
			if (e.kill.guaranteedKill)
			{
				html += '<div class="tk-kill-banner tk-kill-guaranteed">&#9760; KILL (' + e.kill.damage + ')</div>';
			}
			else if (e.kill.willKill)
			{
				html += '<div class="tk-kill-banner tk-kill-chance">&#9760; KILL ' + e.kill.hitChance + '% (' + e.kill.damage + ')</div>';
			}
			else if (e.kill.nineLives)
			{
				html += '<div class="tk-kill-banner tk-kill-ninelives">9 LIVES (' + e.kill.damage + ')</div>';
			}
			else
			{
				html += '<div class="tk-dmg-preview">' + e.kill.damage + ' HP' + (e.kill.hitChance < 100 ? (' · ' + e.kill.hitChance + '%') : '') + '</div>';
			}
		}

		// Render Token Strip (DD2 color-coded badges)
		if (e.tokens && e.tokens.length > 0)
		{
			html += '<div class="tk-token-strip">';
			for (var t = 0; t < e.tokens.length; t++)
			{
				var tok = e.tokens[t];
				html += '<div class="tk-token-pill tk-cat-' + tok.category + '" title="' + tok.name + ' (' + tok.turns + ')">';
				html += '<img class="tk-token-icon" src="coui://' + tok.icon + '"/>';
				if (tok.stacks > 1)
				{
					html += '<span class="tk-token-stack">' + tok.stacks + '</span>';
				}
				html += '</div>';
			}
			html += '</div>';
		}

		// Render Defense Meter Mini-Bar
		if (e.meter !== null && e.meter !== undefined && e.meter.max > 0)
		{
			var pct = Math.max(0, Math.min(100, Math.round((e.meter.value / e.meter.max) * 100)));
			html += '<div class="tk-meter-track tk-meter-' + e.meter.type + '"><div class="tk-meter-fill" style="width:' + pct + '%"></div></div>';
		}

		node.html(html);

		var leftPx = Math.round(centerX + e.x);
		var topPx = Math.round(centerY + e.y);
		node.css({
			left: leftPx + 'px',
			top: topPx + 'px',
			transform: 'translate(-50%, -100%) scale(' + e.scale.toFixed(3) + ')'
		});
	}

	// Prune actors no longer visible or tokenized
	for (var id in this.mNodes)
	{
		if (!seen[id])
		{
			this.mNodes[id].remove();
			delete this.mNodes[id];
		}
	}
};

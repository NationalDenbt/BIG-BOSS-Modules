params ["_allPoints", "_sides", "_activeObjectives"];

private _filteredBySide = [];

{
	private _sideIdx = switch (_x) do {
		case west:       { 0 };
		case east:       { 1 };
		case resistance: { 2 };
		default          { 0 };
	};

	private _sideBlocks = _allPoints select _sideIdx;
	private _activeBlocks = [];

	{
		private _linkedObjPos = _x param [2, []];
		private _uid = _x param [3, ""];

		// Active only if synced to a specific objective that is currently in _activeObjectives
		private _isActive = !(_linkedObjPos isEqualTo []) && {
			(_activeObjectives findIf { ((_x select 1) distance2D _linkedObjPos) < 5 }) != -1
		};

		if (_isActive) then {
			_activeBlocks pushBack _x;
		};

		// Update debug line opacity to reflect active/inactive status
		if (_uid != "") then {
			private _alpha = if (_isActive) then { 1 } else { 0.15 };
			if !(_linkedObjPos isEqualTo []) then {
				(format ["mrk_aor_unload_objline_%1", _uid]) setMarkerAlpha _alpha;
			} else {
				(format ["mrk_aor_unload_dot_%1", _uid]) setMarkerAlpha _alpha;
			};
			if !((_x select 1) isEqualTo []) then {
				(format ["mrk_aor_unload_line_%1", _uid]) setMarkerAlpha _alpha;
			};
		};
	} forEach _sideBlocks;

	_filteredBySide pushBack _activeBlocks;
} forEach _sides;

_filteredBySide
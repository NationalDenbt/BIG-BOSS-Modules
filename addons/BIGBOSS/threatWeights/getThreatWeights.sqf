params ["_threatMatrix", "_knownEnemyGroups", "_activeFriendlyGroups", "_allSquadInfo", "_baseCount"];

private _totalSquadTypes = count (_allSquadInfo select 0);

// Fallback: If no enemy forces detected, return baseline vector of 1.0 for all squad types
if (_knownEnemyGroups isEqualTo []) exitWith {
	private _defaultWeights = [];
	_defaultWeights resize [_totalSquadTypes, 1.0];
	_defaultWeights
};

// Build Enemy Presence Vector for base types
private _enemyPresence = [];
_enemyPresence resize [_baseCount, 0];

{
	if (!isNull _x) then {
		private _typeIdx = _x getVariable ["DNBT_TypeIndex", 0];
		private _power   = _x getVariable ["DNBT_SquadPower", 1];

		// Record power if unit belongs to a base type
		if (_typeIdx < _baseCount) then {
			_enemyPresence set [_typeIdx, (_enemyPresence select _typeIdx) + _power];
		};
	};
} forEach _knownEnemyGroups;

// Build Stationed Friendly Presence Vector for base types
private _friendlyStationed = [];
_friendlyStationed resize [_baseCount, 0];

{
	if (!isNull _x) then {
		private _typeIdx = _x getVariable ["DNBT_TypeIndex", 0];
		private _power   = _x getVariable ["DNBT_SquadPower", 1];

		if (_typeIdx < _baseCount) then {
			_friendlyStationed set [_typeIdx, (_friendlyStationed select _typeIdx) + _power];
		};
	};
} forEach _activeFriendlyGroups;

private _totalEnemyPower = 0;
{ _totalEnemyPower = _totalEnemyPower + _x; } forEach _enemyPresence;

// Fallback: If total enemy power is 0, return baseline vector of 1.0
if (_totalEnemyPower <= 0) exitWith {
	private _defaultWeights = [];
	_defaultWeights resize [_totalSquadTypes, 1.0];
	_defaultWeights
};

// Compute Net Threat Weights (Matrix Multiplication with Friendly Saturation Offset)
private _baseThreatWeights = [];

for "_i" from 0 to (_baseCount - 1) do {
	private _friendlyRow = _threatMatrix select _i;
	private _rawThreatScore = 0;

	// Calculate baseline required force based on enemy compositions
	{
		_rawThreatScore = _rawThreatScore + (_x * (_enemyPresence select _forEachIndex));
	} forEach _friendlyRow;

	// Subtract already stationed friendly power of this specific asset type (_i)
	private _alreadyStationedPower = _friendlyStationed select _i;
	private _netThreat = _rawThreatScore - _alreadyStationedPower;

	// Normalize score relative to enemy power and apply a lower clamp (0.1) so weights don't drop to 0
	private _normalizedWeight = ((_netThreat / _totalEnemyPower) max 0.1);
	_baseThreatWeights pushBack _normalizedWeight;
};

// 4. Compute Combined Squad Threat Weights
private _finalThreatWeights = _baseThreatWeights;
private _squadCategories = _allSquadInfo select 2;

// Extract indices for Infantry (_cat == 0) and Transport (_cat == 2) base types
private _infIndices = [];
private _transIndices = [];

for "_i" from 0 to (_baseCount - 1) do {
	private _cat = _squadCategories select _i;
	if (_cat == 0) then { _infIndices pushBack _i; };
	if (_cat == 2) then { _transIndices pushBack _i; };
};

// Replicate exact pairing sequence from combineSquadInfo.sqf
{
	private _infIdx = _x;
	private _infThreat = _baseThreatWeights select _infIdx;

	{
		private _transIdx = _x;
		private _transThreat = _baseThreatWeights select _transIdx;

		// Blend Infantry and Transport threat ratings (50/50 split)
		private _combinedThreat = (_infThreat * 0.5) + (_transThreat * 0.5);
		_finalThreatWeights pushBack _combinedThreat;

	} forEach _transIndices;
} forEach _infIndices;

_finalThreatWeights;
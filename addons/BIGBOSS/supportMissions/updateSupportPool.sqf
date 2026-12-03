params ["_currentSupportPool"];

private _newSupportPool = [];

for "_commanderIndex" from 0 to 1 do
{
	// ==================== UPDATE SUPPORT POOL ====================

	private _cleanedSupportPool = [];

	{
		private _supportGroup = _x;

		// Check if group is null, leader is dead, or all units are dead
		private _isDestroyed = isNull _supportGroup || {!alive (leader _supportGroup)} || {{alive _x} count (units _supportGroup) == 0};

		if (isNull _veh || { _veh == (leader _supportGroup) } || { !alive _veh } || { damage _veh >= 0.9 } || { !canMove _veh }) then {
			_isDestroyed = true;
		};

		// Check vehicle health if group is still alive
		if (!_isDestroyed) then {
			private _veh = vehicle (leader _supportGroup);

			if (!isNull _veh && {!alive _veh || damage _veh >= 0.9 || !canMove _veh}) then {
				_isDestroyed = true;
			};
		};

		//only push back active, alive groups
		if (!_isDestroyed) then
		{
			_cleanedSupportPool pushBack _x;
		};
	} 
	forEach (_currentSupportPool select _commanderIndex);

	_newSupportPool pushBack _cleanedSupportPool;
};

_newSupportPool;
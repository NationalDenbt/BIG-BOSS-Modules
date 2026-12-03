params [
	"_inputForces",
	"_assignedGroups",
	"_objInfo",
	"_commanderIndex",
	"_assignRadius"
];

private _remainingForces = [];

if (!(_inputForces isEqualTo []) && { !(_objInfo isEqualTo []) }) then
{
	private _sideAssigned = _assignedGroups select _commanderIndex;

	{
		private _grp = _x;
		private _assigned = false;

		if (!isNull _grp && { ({ alive _x } count (units _grp)) > 0 }) then
		{
			private _grpPos = getPosATL (leader _grp);
			private _bestObjIdx = -1;
			private _bestDist = _assignRadius;

			{
				private _objPos = _x select 2;
				private _dist = _grpPos distance2D _objPos;
				if (_dist <= _bestDist) then
				{
					_bestDist = _dist;
					_bestObjIdx = _forEachIndex;
				};
			} forEach _objInfo;

			if (_bestObjIdx != -1) then
			{
				// Assign directly to the nearby active objective so it skips transport pairing & macro distribution
				(_sideAssigned select _bestObjIdx) pushBackUnique _grp;
				_grp setVariable ["DNBT_CurrentZoneIndex", 0, true];
				_grp setVariable ["DNBT_SquadState", 999, true];
				_assigned = true;
			};
		};

		if (!_assigned) then
		{
			_remainingForces pushBack _grp;
		};
	} forEach _inputForces;
}
else
{
	_remainingForces = +_inputForces;
};

_remainingForces
params ["_AAPoints", "_forcesPool", "_commanderIndex", "_debug"];

//AA points format: [_AAScore, _alt, _square];

private _AAPoints = _AAPoints select _commanderIndex;

private _allTakenPos = missionNamespace getVariable ["DNBT_AAMissions", []];
private _takenPos = _allTakenPos select _commanderIndex; 
private _AACount = count _AAPoints;
private _countTaken = count _takenPos;

if (_countTaken < _AACount) then
{
	private _AAPool = [];
	{
		private _typeIndex = _x getVariable "DNBT_TypeIndex";
		
		//if VAA AA vehicle
		if (_typeIndex == 11) then
		{
			private _squadState = _x getVariable "DNBT_SquadState";

			if (_squadState == -1) then 
			{
				_AAPool pushBack _x;
			};
		};
	} 
	forEach _forcesPool;

	private _needAA = _AACount - _countTaken;
	private _gotAA = _needAA min (count _AAPool);

	//trim AA pool for only necessary vehicles
	_AAPool = _AAPool select [0, _gotAA];

	{
		private _AAGroup = _x;

		{
			private _currPos = ((_x select 2) select 0);

			if ((_takenPos find _currPos) == -1) exitWith
			{
				_takenPos pushBack _currPos;

				// Delete AA group from forces pool
				private _findIndex = _forcesPool find _AAGroup;
				if (_findIndex != -1) then { _forcesPool deleteAt _findIndex; };

				// ==================== FINAL DEPLOYMENT WAYPOINT ====================

				//get best pos in grid for final waypoint
				private _bestLocalPos = [(_x select 2), 120, 11, true] call DNBT_fnc_getDeployPos;

				//draw marker if debug
				if (_debug == 1) then
				{
					private _marker = _AAGroup getVariable "DNBT_GroupMarker";
					_marker setMarkerAlpha 1;
					_marker setMarkerPos _bestLocalPos;
				};

				// Final waypoint: Move to assigned deployment square
				private _wpMove = _AAGroup addWaypoint [_bestLocalPos, 0];
				_wpMove setWaypointType "MOVE";
				_wpMove setWaypointStatements 
				[
					"true",
					"(group this) setVariable ['DNBT_SquadState', 1, true];"
				];
			}
		}
		forEach _AAPoints;
	} 
	forEach _AAPool;
};

_allTakenPos set [_commanderIndex, _takenPos];
missionNamespace setVariable ["DNBT_AAMissions", _allTakenPos, true];

_forcesPool;
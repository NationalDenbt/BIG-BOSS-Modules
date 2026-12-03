params ["_transportPool", "_objectiveStates", "_objInfo", "_commanderPos", "_commanderIndex", "_knownEnemyGroups", "_squadInfo"];

/*
_transportPool format: [type index, group size, transport group]
_objectiveStates format: [ PHASE, PHASE CHANGED?, FORMATION, FORMATION CHANGED?, ASSIGNED FRIENDLY POWER, AVAILABLE FRIENDLY POWER, KNOWN ENEMY POWER, MOMENTUM, IDLE TURNS ]
*/

{
	//check vehicle is helicopter and available.
	private _currHeli = _x select 2;
	if (isNull _currHeli) then {
		continue;
	};

	private _leader = leader _currHeli;
	private _veh = vehicle _leader; 

	private _isOperational = !isNull _leader &&
		{ alive _leader } &&
		{ !isNull _veh } &&
		{ _veh != _leader } &&
		{ alive _veh } &&
		{ canMove _veh } &&
		{ damage _veh < 0.9 };

	private _assetAvailable = _currHeli getVariable ["DNBT_AssetAvailable", false];
	private _isHeli = (((_x select 0) == 0) || ((_x select 0) == 2));
	
	if (_isOperational && _assetAvailable && _isHeli) then
	{
		private _heliData = _currHeli getVariable "DNBT_HeliData";
		private _allowCAS = _heliData select 2;
		private _allowAT = _heliData select 3;
		private _allowRecon = _heliData select 4;

		//INF, IAT, IRC, IAS, LTV, VAT, VRC
		private _CASTargets = [0, 1, 3, 4, 5, 9, 10];
		//APC, IFV, TNK, LTV, VAT, VRC
		private _ATTargets = [5, 6, 7, 8, 9, 10];
		//IAA, VAA
		private _dangerTargets = [2, 11];

		//check CAS/AT missions first
		if ((_allowCAS) or (_allowAT)) then
		{
			private _possibleTargets = [];

			private _targetSet = [];
			if (_allowCAS) then {_targetSet append _CASTargets;};
			if (_allowAT) then {_targetSet append _ATTargets;};

			//find and score all possible targets
			{
				private _momentumAdjust = ((_objectiveStates select _forEachIndex) select 7);
				private _objTargets = [];

				{
					private _groupType = _x getVariable "DNBT_TypeIndex"; 
					if (_groupType in _targetSet) then
					{
						private _threat = ((_squadInfo select 0) select _groupType) - _momentumAdjust;
						_objTargets pushBack [_threat, _x];
					}
					else
					{
						if (_groupType in _dangerTargets) exitwith { _objTargets = []; };
					};
				}
				forEach _x;

				_possibleTargets append _objTargets;
				
			} forEach _knownEnemyGroups;

			//sort target list to find best target and assign
			if (count _possibleTargets > 0) then
			{
				//set heli state (false, heli can be reassgined during recon)
				_currHeli setVariable ["DNBT_AssetAvailable", false, true];
				_assetAvailable = false;

				_possibleTargets sort false;
				private _designatedTarget = (_possibleTargets select 0) select 1;

				//assign attack waypoints
				[_currHeli, _designatedTarget, _commanderPos, _commanderIndex, 2000] call DNBT_fnc_attackHeliWaypoints;

				//remove designated target from known groups array
				{
					private _targetIndex = _x find _designatedTarget;
					if (_targetIndex > -1) exitWith {(_knownEnemyGroups select _forEachIndex) deleteAt _targetIndex};
				} 
				forEach _knownEnemyGroups;
			};
		};

		//check recon missions
		if (_assetAvailable and _allowRecon) then
		{
			[_currHeli, _commanderPos, _commanderIndex, _objInfo, 300, 600] call DNBT_fnc_reconHeliWaypoints;
		}
		else
		{
			if _assetAvailable then
			{
				private _rtbData = _currHeli getVariable "DNBT_RTBHeli";
				private _rtbPos = _rtbData select 0;
				
				private _alreadyAtRTB = (_currHeli getVariable ["DNBT_HeliAtRTB", false]) && { (_veh distance2D _rtbPos) < 100 };

				if (isEngineOn _veh) then
				{
					while { count (waypoints _currHeli) > 0 } do { deleteWaypoint ((waypoints _currHeli) select 0); };

					private _heliRTB = _currHeli addWaypoint [_rtbPos, 0];
					_heliRTB setWaypointType "MOVE";
					_heliRTB setWaypointStatements 
					[
						"true",
						"private _veh = vehicle this;
						_veh setDamage 0;
						_veh setFuel 1;
						_veh setVehicleAmmo 1;
						_veh land 'LAND';
						(group this) setVariable ['DNBT_AssetAvailable', true, true];"
					];
				};
			}
		}
	};
} forEach _transportPool;

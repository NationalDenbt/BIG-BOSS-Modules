params ["_heliGroup", "_commanderPos", "_commanderIndex", "_objInfo", "_approachOffset", "_loiterRadius"];

// _objInfo format: [ SIDE, CHANGED, POS, MARKER ]
if (_objInfo isEqualTo []) exitWith {};

private _vehicle = vehicle (leader _heliGroup);
driver _vehicle allowFleeing 0;

// Mark recon active BEFORE clearing waypoints so an existing scanning loop isn't interrupted
_heliGroup setVariable ["DNBT_ReconActive", true];

// Clear existing waypoints for heli group
while { count (waypoints _heliGroup) > 0 } do { deleteWaypoint ((waypoints _heliGroup) select 0); };

private _reconObj = selectRandom _objInfo;
private _reconPos = _reconObj select 2;
private _objSide = _reconObj select 0;
private _side = side _heliGroup;

// Find control of obj
private _objControl = "ENEMY";
if (_objSide == _side) then
{
    _objControl = "FRIENDLY";
}
else
{
    if (_objSide == civilian) then
    {
        _objControl = "NEUTRAL";
    };
};

private _newApproachOffset = _approachOffset;

switch (_objControl) do
{
    case "FRIENDLY": { _newApproachOffset = _loiterRadius; };
    case "NEUTRAL":  { _newApproachOffset = _approachOffset + _loiterRadius; };
    case "ENEMY":    { _newApproachOffset = (_approachOffset * 2) + _loiterRadius; };
};



// ==================== GET LOITER OFFSET ====================

private _enemyIndex = if (_commanderIndex == 0) then { 1 } else { 0 };
private _enemyCommanderPos = _commanderPos select _enemyIndex;
private _friendlyPos = _commanderPos select _commanderIndex;

// 1. Approach vector from friendly lines to the target
private _approachVec = _enemyCommanderPos vectorFromTo _friendlyPos;

// 2. Calculate standoff loiter position and escape position
private _waypointPos = _reconPos vectorAdd (_approachVec vectorMultiply _newApproachOffset);
private _escapePos = _waypointPos vectorAdd (_approachVec vectorMultiply _approachOffset);

// Store latest escape position so the persistent loop always uses the current vector
_heliGroup setVariable ["DNBT_ReconEscapePos", _escapePos];



// ==================== LOITER WAYPOINT ====================

private _heliWPRecon = _heliGroup addWaypoint [_waypointPos, 200];
_heliWPRecon setWaypointType "LOITER";
_heliWPRecon setWaypointBehaviour "STEALTH";
_heliWPRecon setWaypointLoiterRadius _loiterRadius;
_heliWPRecon setWaypointLoiterType (selectRandom ["CIRCLE", "CIRCLE_L"]);



// ==================== ACTIVE RECON SCANNING & REVEAL LOOP ====================

private _existingLoop = _heliGroup getVariable ["DNBT_ReconLoopHandle", scriptNull];
if (!isNull _existingLoop && { !scriptDone _existingLoop }) exitWith {};

private _loopHandle = [_heliGroup, _commanderIndex] spawn {
	params ["_heliGroup", "_commanderIndex"];
	
	private _vehicle = vehicle (leader _heliGroup);
	private _isSpotted = false;

	while {
		!(isNull _heliGroup) &&
		{ alive _vehicle } &&
		{ !_isSpotted } &&
		{ _heliGroup getVariable ["DNBT_ReconActive", false] } &&
		{ _heliGroup getVariable ["DNBT_AssetAvailable", false] }
	} do 
	{
		private _scanRadius = 2000 ^ 2;
		private _heliPos = getPos _vehicle;
		private _enemyGroups = (missionNamespace getVariable ["DNBT_EnemyGroups", [[],[]]]) select _commanderIndex;
		
		{
			if (!isNull _x && { alive (leader _x) } && { _heliPos distanceSqr (getPosWorld leader _x) < _scanRadius }) then 
			{
				_heliGroup reveal [leader _x, 0.2];

				if (!isNull vehicle leader _x) then
				{
					_heliGroup reveal [vehicle leader _x, 0.2];
				};

				if ((_x knowsAbout _vehicle) >= 0.3) then
				{
					_isSpotted = true;
				};
			};
		} forEach _enemyGroups;
	
		if (_isSpotted) then
		{
			_heliGroup setVariable ["DNBT_ReconActive", false];

			while { count (waypoints _heliGroup) > 0 } do { deleteWaypoint ((waypoints _heliGroup) select 0); };

			// Lock state during combat escape
			_heliGroup setVariable ["DNBT_AssetAvailable", false, true];

			driver _vehicle disableAI "TARGET";
			driver _vehicle disableAI "AUTOTARGET";
			driver _vehicle disableAI "AUTOCOMBAT";
			
			private _escapePos = _heliGroup getVariable ["DNBT_ReconEscapePos", getPos _vehicle];
			private _escapeWP = _heliGroup addWaypoint [_escapePos, 200];
			_escapeWP setWaypointType "MOVE";
			_escapeWP setWaypointBehaviour "CARELESS";
			_escapeWP setWaypointSpeed "FULL";
			_escapeWP setWaypointStatements 
			[
				"true",
				"private _vehicle = vehicle this;
				driver _vehicle enableAI 'TARGET';
				driver _vehicle enableAI 'AUTOTARGET';
				driver _vehicle enableAI 'AUTOCOMBAT';"
			];

			private _rtbPos = (_vehicle getVariable ["DNBT_RTBHeli", [getPos _vehicle, objNull]]) select 0;
			private _heliRTB = _heliGroup addWaypoint [_rtbPos, 0];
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
		
		sleep 3;
	};

	if (!isNull _heliGroup) then {
		_heliGroup setVariable ["DNBT_ReconActive", false];
		_heliGroup setVariable ["DNBT_ReconLoopHandle", scriptNull];
	};
};

_heliGroup setVariable ["DNBT_ReconLoopHandle", _loopHandle];
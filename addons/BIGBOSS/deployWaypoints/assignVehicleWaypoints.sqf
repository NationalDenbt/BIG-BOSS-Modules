params ["_vehicleGroup", "_deploySquare", "_commanderPos", "_unloadPoints", "_objPos"];

// Standalone combat vehicles
//clear waypoints
while {count (waypoints _vehicleGroup) > 0} do { deleteWaypoint ((waypoints _vehicleGroup) select 0); };

// route through intermediate waypoints if not in combat zone already            
private _groupState = _vehicleGroup getVariable "DNBT_SquadState";
if ( _groupState == -1 ) then
{
    //mark vehicle as in transit
    _vehicleGroup setVariable ["DNBT_SquadState", -2, true];

    private _chosenRoute = [(_deploySquare select 0), _unloadPoints, _objPos, false] call DNBT_fnc_getClosestUnloadPoint;

    if !(_chosenRoute isEqualTo []) then 
    {
        private _finalPos = _chosenRoute select 0;
        private _intermediatePos = _chosenRoute select 1;
        private _vehicle = vehicle (leader _vehicleGroup);
    
        //wp to move to intermediate point if included and vehicle is further from unload point than intermediate point
        if ((count _intermediatePos > 0) && { (_vehicle distance2D _commanderPos) <= ((_intermediatePos distance2D _commanderPos) + 200) }) then
        {
            private _wpMoveInt = _vehicleGroup addWaypoint [_intermediatePos, 0];
            _wpMoveInt setWaypointType "MOVE";
            _wpMoveInt setWaypointCompletionRadius 200;
        };
        
        //wp to move to unload point if included
        if (!(_finalPos isEqualTo (_deploySquare select 0))) then
        {
            private _wpMoveFinal = _vehicleGroup addWaypoint [_finalPos, 0];
            _wpMoveFinal setWaypointType "MOVE";
            _wpMoveFinal setWaypointCompletionRadius 200;
        };
    };
};

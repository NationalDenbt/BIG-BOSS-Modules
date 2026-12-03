params ["_squadInfo", "_forcesPool"];

// Pools to hold infantry and transport references
private _infPool = [];
private _transportPool = [];

private _virtualCombinedGroups = [];
private _processedCombined = [];

private _infCount = { _x == 0 } count (_squadInfo select 2);
private _transCount = { _x == 2 } count (_squadInfo select 2); 
private _firstTransIndex = (_squadInfo select 2) findIf { _x == 2 };

private _DNBT_fnc_hasOperationalTransport = {
    params ["_tGrp"];
    if (isNull _tGrp || { ({ alive _x } count (units _tGrp)) == 0 }) exitWith { false };
    private _vehs = [_tGrp, true] call BIS_fnc_groupVehicles;
    ({ alive _x && { canMove _x } && { (damage _x) <= 0.25 } } count _vehs) > 0
};



// ==================== STAGE 1: GATHER ELIGIBLE & EXISTING COMBINED GROUPS ====================

{
    private _vehicleType = _x getVariable ["DNBT_VehicleType", 0];    
    private _squadSize = _x getVariable ["DNBT_GroupSize", 0];
    private _typeIndex = _x getVariable ["DNBT_TypeIndex", 0];
    private _isAlreadyCombined = _x getVariable ["DNBT_InCombinedSquad", false];
    
    if (_isAlreadyCombined) then 
    {
        if !(_x in _processedCombined) then 
        {
            private _pairedGroup = _x getVariable ["DNBT_PairedGroup", objNull];
            private _infRef = if (_vehicleType == 0) then { _x } else { _pairedGroup };
            private _transRef = if (_vehicleType == 2) then { _x } else { _pairedGroup };

            // Verify both partners are alive, in the current forces pool, and the transport vehicle is operational
            if (
                !isNull _pairedGroup &&
                { _pairedGroup in _forcesPool } &&
                { ({ alive _x } count (units _infRef)) > 0 } &&
                { [_transRef] call _DNBT_fnc_hasOperationalTransport }
            ) then 
            {
                private _infTypeIdx = _infRef getVariable ["DNBT_TypeIndex", 0];
                private _transTypeIdx = _transRef getVariable ["DNBT_TypeIndex", _firstTransIndex];
                private _virtualRowIndex = _infRef getVariable [
                    "DNBT_CombinedRowIndex",
                    (count (_squadInfo select 0)) + ((_transTypeIdx - _firstTransIndex) * _infCount) + _infTypeIdx
                ];

                private _combinedGroupName = (groupId _infRef) + "_" + (groupId _transRef);
                private _combinedMarkerName = "m" + _combinedGroupName;

                _virtualCombinedGroups pushBack [_virtualRowIndex, _infRef, _transRef, _combinedMarkerName];
                _processedCombined pushBackUnique _infRef;
                _processedCombined pushBackUnique _transRef;
            } 
            else 
            {
                // Partner or vehicle lost/damaged: break combination so survivor deploys normally
                _x setVariable ["DNBT_InCombinedSquad", false, true];
                _x setVariable ["DNBT_PairedGroup", objNull, true];
                if (!isNull _pairedGroup) then {
                    _pairedGroup setVariable ["DNBT_InCombinedSquad", false, true];
                    _pairedGroup setVariable ["DNBT_PairedGroup", objNull, true];
                };
                _isAlreadyCombined = false;
            };
        };
    };

    if (!_isAlreadyCombined) then 
    {
        // infantry (skip squads currently assigned a Transport Pool vehicle)
        if (_vehicleType == 0 && { isNull (_x getVariable ["DNBT_AssignedTransport", objNull]) }) then
        {
            _infPool pushBack [_squadSize, _x, _typeIndex];
        };
        // transport (only queue operational vehicles with cargo capacity)
        if (_vehicleType == 2 && { _squadSize > 0 } && { [_x] call _DNBT_fnc_hasOperationalTransport }) then
        {
            _transportPool pushBack [_squadSize, _x, _typeIndex];
        };
    };
}
forEach _forcesPool;

// sort pools
_infPool sort false;
_transportPool sort true;



// ==================== STAGE 2: EXECUTE NEW COMBINATION PAIRINGS ====================

{
    private _infGroup = _x;
    
    // Check if there are any transports left to pair with
    if ((count _transportPool) > 0) then 
    {
        // Grab the last (largest available) transport from the sorted array
        private _lastTransIdx = (count _transportPool) - 1;
        private _currTransport = _transportPool select _lastTransIdx;
        
        // If infantry fits in the vehicle
        if ((_infGroup select 0) <= (_currTransport select 0)) then
        {
            // Remove the matched transport from the pool so it isn't reused
            _transportPool deleteAt _lastTransIdx;

            private _infTypeIdx = _infGroup select 2;
            private _transTypeIdx = _currTransport select 2;

            private _virtualRowIndex = (count (_squadInfo select 0)) + ((_transTypeIdx - _firstTransIndex) * _infCount) + _infTypeIdx;

            // get inf and transport objects
            private _infRef = _infGroup select 1;
            private _transRef = _currTransport select 1;

            private _combinedGroupName = (groupId _infRef) + "_" + (groupId _transRef);
            private _combinedMarkerName = "m" + _combinedGroupName;

            // Push candidate pairing (committed in assignDeployWaypoints if selected by distributeSquads)
            _virtualCombinedGroups pushBack [_virtualRowIndex, _infRef, _transRef, _combinedMarkerName];
            _infRef setVariable ["DNBT_CombinedRowIndex", _virtualRowIndex, true];
            _transRef setVariable ["DNBT_CombinedRowIndex", _virtualRowIndex, true];
        };
    };
} forEach _infPool;

_virtualCombinedGroups;
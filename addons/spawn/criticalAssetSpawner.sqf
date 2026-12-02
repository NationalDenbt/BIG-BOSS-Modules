private _logic = _this select 0;

if (!isServer) exitWith {};

// Safe side evaluation matching reinforcements.sqf
private _sideVar = _logic getVariable "_side";
private _side = if (!isNil "_sideVar" && {typeName _sideVar == "STRING"} && {_sideVar != ""}) then {
    call compile _sideVar
} else {
    west
};

private _targetCount = _logic getVariable ["_targetCount", 3];
private _SpawnPos    = [getPosATL _logic];
private _SpawnRadius = _logic getVariable ["_SpawnRadius", 100];
private _maxSpot     = _logic getVariable ["_maxSpot", true];
private _ExtraArgs   = _logic getVariable ["_ExtraArgs", ""];

// Wait until compiler pools are attached with timeout protection
private _timeout = time + 15;
waitUntil { 
    sleep 0.5; 
    !isNil { _logic getVariable "_CompilerPools" } || { time > _timeout }
};

private _compilerPools = _logic getVariable ["_CompilerPools", []];

if (_compilerPools isEqualTo []) exitWith {
    diag_log "DNBT Critical Asset Spawner Error: No compiler pools found! Ensure the module is synchronized with an Asset Compiler.";
};

// Flatten all compiled pools into a single master list of group templates
private _allAvailableGroups = [];
{
    private _poolContainer = _x;
    if (!isNil "_poolContainer" && {typeName _poolContainer == "ARRAY"} && {count _poolContainer > 0}) then {
        private _mainPool = _poolContainer select 0;
        if (!isNil "_mainPool" && {typeName _mainPool == "ARRAY"}) then {
            {
                _allAvailableGroups pushBack _x;
            } forEach _mainPool;
        };
    };
} forEach _compilerPools;

if (_allAvailableGroups isEqualTo []) exitWith {
    diag_log "DNBT Critical Asset Spawner Error: Asset pools are empty!";
};

private _trackedGroups = [];

// Helper to check if a group is operational (requires all vehicles in multi-vehicle groups to be dead/immobilized/abandoned before failing)
private _fn_isGroupOperational = {
    params ["_grp"];
    if (isNull _grp) exitWith { false };
    if (!alive (leader _grp)) exitWith { false };
    if ({alive _x} count (units _grp) == 0) exitWith { false };

    // Fetch all vehicles linked to this group
    private _groupVehicles = [_grp, true] call BIS_fnc_groupVehicles;
    if ((_grp getVariable ["DNBT_IsVehicleAsset", false]) || { !isNil "_groupVehicles" && { count _groupVehicles > 0 } }) then {
        // Count how many vehicles are still operational (alive, low damage, can move)
        private _operationalVehiclesCount = { alive _x && {damage _x < 0.9} && {canMove _x} } count _groupVehicles;
        
        // If the count is 0, ALL vehicles in the group are destroyed, immobilized, or abandoned
        if (_operationalVehiclesCount == 0) exitWith { false };
    };

    true
};

// Initial spawn loop up to target count
while { count _trackedGroups < _targetCount && !(_allAvailableGroups isEqualTo []) } do {
    private _template = selectRandom _allAvailableGroups;
    private _newGrp = [_SpawnPos, _SpawnRadius, _side, _template, _maxSpot, _ExtraArgs] call SpawnRGroup;
    if (!isNil "_newGrp" && { !isNull _newGrp }) then {
        if (count ([_newGrp, true] call BIS_fnc_groupVehicles) > 0) then {
            _newGrp setVariable ["DNBT_IsVehicleAsset", true];
        };
        _trackedGroups pushBack _newGrp;
    };
    sleep 0.5;
};

// Monitoring and replacement loop
while {true} do {
    sleep 15;

    // Filter active, operational groups
    private _activeGroups = [];
    {
        if ([_x] call _fn_isGroupOperational) then {
            _activeGroups pushBack _x;
        };
    } forEach _trackedGroups;

    _trackedGroups = _activeGroups;

    // Calculate deficit and spawn replacements if needed
    private _deficit = _targetCount - count _trackedGroups;
    if (_deficit > 0 && !(_allAvailableGroups isEqualTo [])) then {
        for "_i" from 1 to _deficit do {
            private _template = selectRandom _allAvailableGroups;
            private _newGrp = [_SpawnPos, _SpawnRadius, _side, _template, _maxSpot, _ExtraArgs] call SpawnRGroup;
            if (!isNil "_newGrp" && { !isNull _newGrp }) then {
                if (count ([_newGrp, true] call BIS_fnc_groupVehicles) > 0) then {
                    _newGrp setVariable ["DNBT_IsVehicleAsset", true];
                };
                _trackedGroups pushBack _newGrp;
            };
            sleep 0.5;
        };
    };
};
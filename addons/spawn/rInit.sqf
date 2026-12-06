DNBT_fnc_findClearVehiclePos = {
    params ["_centerPos", "_radius", "_vehClass"];

    // Pick a random point inside the radius, then nudge it to a collision-free spot
    private _cand = _centerPos getPos [random _radius, random 360];
    private _pos = _cand findEmptyPosition [0, 30, _vehClass];

    // Fallback: search the full radius from center, or offset randomly so it never stacks at exact center
    if (_pos isEqualTo []) then {
        _pos = _centerPos findEmptyPosition [0, _radius max 50, _vehClass];
    };
    if (_pos isEqualTo []) then {
        _pos = _centerPos getPos [15 + random 25, random 360];
    };

    _pos
};

DNBT_fnc_waitForCompilers = {
    params ["_moduleLogic", ["_timeout", 30]];

    // Discover all upstream DNBT_AssetCompiler_Module objects (including chained compilers)
    private _expectedCompilers = [];
    private _toVisit = [_moduleLogic];
    private _visited = [_moduleLogic];

    while { !(_toVisit isEqualTo []) } do {
        private _curr = _toVisit deleteAt 0;
        {
            if !(_x in _visited) then {
                _visited pushBack _x;
                if (typeOf _x == "DNBT_AssetCompiler_Module") then {
                    // Only wait at mission start for compilers not gated by an Eden trigger
                    private _hasTrigger = ((synchronizedObjects _x) findIf { _x isKindOf "EmptyDetector" }) != -1;
                    if (!_hasTrigger) then {
                        _expectedCompilers pushBackUnique _x;
                    };
                    _toVisit pushBack _x;
                };
            };
        } forEach (synchronizedObjects _curr);
    };

    if (_expectedCompilers isEqualTo []) exitWith {
        sleep 0.1;
    };

    private _deadline = time + _timeout;
    waitUntil {
        private _done = _moduleLogic getVariable ["_CompletedCompilers", []];
        ({ !(_x in _done) } count _expectedCompilers == 0) || { time > _deadline }
    };
};

SpawnRGroup = {
    // Expects _Pool to be exactly ONE group signature structure array
    params ["_SpawnPos", "_SpawnRadius", "_side", "_Pool", "_maxSpot", "_ExtraArgs"];

    if (isNil "_Pool" || { _Pool isEqualTo [] }) exitWith { systemChat "SpawnRGroup Error: Provided group data is empty or undefined!"; };
    if (isNil "_side") exitWith { systemChat "SpawnRGroup Error: Side is undefined!"; };
    if (isNil "_SpawnPos" || { _SpawnPos isEqualTo [] }) exitWith { systemChat "SpawnRGroup Error: Spawn positions missing!"; };

    if (_SpawnRadius < 1) then {_SpawnRadius = 1};

    private _selectedPos = selectRandom _SpawnPos;
    private _grp = grpNull;

    private _SelGroup = [];
    private _heliData = [];
    private _assignedType = "Default";

    // Unbox metadata if it contains a group type string tag
    if (count _Pool > 1 && { typeName (_Pool select 1) isEqualTo "STRING" }) then 
    {
        _SelGroup = _Pool select 0;
        _assignedType = _Pool select 1;

        // Unpack extra data for helicopters
        if (_assignedType in ["TPH", "STH"] && {count _Pool > 6}) then 
        {
            _heliData = _Pool select [2, 5];
        };
    } 
    else 
    {
        _SelGroup = _Pool;
    };

    if (count _SelGroup > 0 && { not ((typeName (_SelGroup select 0)) isEqualTo "ARRAY") }) then {
        {_SelGroup set [_foreachindex,[_x,[],[],[]]]} foreach _SelGroup;
    };

    _selectedPos = ([_selectedPos, 0, _SpawnRadius, 10, 0, 20, 0, [], [_selectedPos, _selectedPos]] call BIS_fnc_findSafePos);
    _grp = createGroup _side;

    {
        private _class = if (typeName (_x select 0) isEqualTo "ARRAY") then { (_x select 0) select 0 } else { _x select 0 };
        private _gear = if (typeName (_x select 0) isEqualTo "ARRAY") then { (_x select 0) select 1 } else { _x select 1 };

        if (_class isKindOf "Man") then {
            private _unit = _grp createUnit [_class, _selectedPos, [], 0, "NONE"];
            if (!(_gear isEqualTo [])) then { _unit setUnitLoadout _gear; };
        } else {
            private _crewGear = _x select 1;
            private _vehPos = [_selectedPos, _SpawnRadius, _class] call DNBT_fnc_findClearVehiclePos;
            private _vharr = [_vehPos, 0, _class, _grp] call BIS_fnc_spawnVehicle;
            private _vehObj = _vharr select 0; 
            private _crewUnits = _vharr select 1;
            
            { [_x] joinSilent _grp; } forEach _crewUnits;

            if (count _x > 4) then {
                private _vehCustom = _x select 4;
                [_vehObj, _vehCustom select 0, _vehCustom select 1] call BIS_fnc_initVehicle;
            };
            
            if (!((_x select 3) isEqualTo [])) then {
                { _vehObj setPylonLoadOut [(_forEachIndex + 1), _x]; } forEach (_x select 3);
            };
            
            { (_crewUnits select _forEachIndex) setUnitLoadout _x; } forEach _crewGear;
        };
    } forEach _SelGroup;
        
    if !(isNull _grp) then {
        _grp deleteGroupWhenEmpty true;
        _grp setVariable ["DNBT_GroupType", _assignedType, true];

        // Apply maximized spotting changes if checkbox is active
        if (_maxSpot) then {
            {
                _x setSkill ["spotDistance", 1.0];
                _x setSkill ["spotTime", 1.0];
            } forEach (units _grp);
        };

        // Apply helicopter auxiliary variables if it's a helicopter group type
        if (_assignedType in ["TPH", "STH"]) then {

            private _rtbPos = [_selectedPos select 0, _selectedPos select 1, 0];
            private _rtbPad = "Land_HelipadEmpty_F" createVehicle _rtbPos;
            _grp setVariable ["DNBT_RTBHeli", [_rtbPos, _rtbPad], true];
            _grp setVariable ["DNBT_HeliData", _heliData, true];
            _grp setVariable ["DNBT_AssetAvailable", true, true];

            // Collect unique vehicles and stamp once
            private _grpVehicles = [];
            {
                if (vehicle _x != _x) then { _grpVehicles pushBackUnique (vehicle _x); };
            } forEach (units _grp);

            {
                _x setVariable ["DNBT_RTBHeli", [_rtbPos, _rtbPad], true];
                _x setVariable ["DNBT_HeliData", _heliData, true];
            } forEach _grpVehicles;

            // Event handler to promote other crew if pilot is killed
            {
                _x addEventHandler ["Killed", {
                    params ["_unit"];
                    private _grp = group _unit;
                    private _aliveCrew = (units _grp) select { alive _x && { _x != _unit } };
                    if (_aliveCrew isEqualTo []) exitWith {};

                    private _newPilot = _aliveCrew select 0;
                    _grp selectLeader _newPilot;

                    // Find the helicopter via current seat or vehicle assignment
                    private _veh = objectParent _unit;
                    if (isNull _veh) then { _veh = assignedVehicle _unit; };
                    if (isNull _veh) then { _veh = objectParent _newPilot; };
                    if (isNull _veh) then { _veh = assignedVehicle _newPilot; };

                    if (!isNull _veh && { alive _veh } && { canMove _veh } && { !alive (driver _veh) || { isNull (driver _veh) } }) then {
                        unassignVehicle _newPilot;
                        moveOut _newPilot;
                        _newPilot assignAsDriver _veh;
                        _newPilot moveInDriver _veh;
                    };
                }];
            } forEach (units _grp);
        }
        else
        {
            if (_assignedType in ["TPL", "STL"]) then {
                private _rtbPos = [_selectedPos select 0, _selectedPos select 1, 0];
                _grp setVariable ["DNBT_RTBLand", _rtbPos, true];
            };
        };

        if (!isNil "_ExtraArgs" && { !isNull (leader _grp) }) then {
            if (_ExtraArgs isEqualType "" && { _ExtraArgs != "" }) then {
                (leader _grp) call compile _ExtraArgs;
            } else {
                if (_ExtraArgs isEqualType {}) then {
                    (leader _grp) call _ExtraArgs;
                };
            };
        };
    };

    _grp;
};

DNBT_fnc_triggerObjectiveSpawns = {
    params ["_objLogic"];
    if (isNull _objLogic) exitWith {};

    private _isActive = _objLogic getVariable ["DNBT_obj_active", false];
    private _ctrlSide = _objLogic getVariable ["DNBT_obj_control", civilian];
    private _handlers = _objLogic getVariable ["DNBT_ObjSpawnHandlers", []];

    {
        private _spawnLogic = _x select 0;
        private _targetSide = _x select 1;
        private _spawnCode  = _x select 2;
        private _spawnArgs  = _x select 3;
        private _fired      = _x select 4;

        if (!isNull _spawnLogic) then {
            if (!_isActive) then {
                // Objective is inactive: re-arm so it can fire if reactivated later
                if (_fired) then {
                    _x set [4, false];
                };
            } else {
                // Objective is active: fire synchronously once if unlocked, held by _targetSide, and pools are ready
                if (!_fired && { _ctrlSide == _targetSide }) then {
                    private _pools = _spawnLogic getVariable ["_CompilerPools", []];
                    if !(_pools isEqualTo []) then {
                        _x set [4, true];
                        ([_pools] + _spawnArgs) call _spawnCode;
                    };
                };
            };
        };
    } forEach _handlers;
};
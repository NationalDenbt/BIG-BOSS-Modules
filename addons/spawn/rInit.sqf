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

    // Directly process the single group array passed into the function
    if ((typeName _Pool) isEqualTo "ARRAY") then {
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

        if not ((typeName (_SelGroup select 0)) isEqualTo "ARRAY") then {
            {_SelGroup set [_foreachindex,[_x,[],[],[]]]} foreach _SelGroup;
        };

        _selectedPos = ([_selectedPos, 0, _SpawnRadius, 10, 0, 20, 0, [], [_selectedPos]] call BIS_fnc_findSafePos);
        _grp = createGroup _side;

        {
            private _class = if (typeName (_x select 0) isEqualTo "ARRAY") then { (_x select 0) select 0 } else { _x select 0 };
            private _gear = if (typeName (_x select 0) isEqualTo "ARRAY") then { (_x select 0) select 1 } else { _x select 1 };

            if (_class isKindOf "Man") then {
                private _unit = _grp createUnit [_class, _selectedPos, [], 0, "NONE"];
                if (!(_gear isEqualTo [])) then { _unit setUnitLoadout _gear; };
            } else {
                private _crewGear = _x select 1;
                private _vharr = [_selectedPos, 0, _class, _grp] call BIS_fnc_spawnVehicle;
                private _vehObj = _vharr select 0; 
                private _crewUnits = _vharr select 1;
                
                { [_x] joinSilent _grp; } forEach _crewUnits;
                
                if (!((_x select 3) isEqualTo [])) then {
                    { _vehObj setPylonLoadOut [(_forEachIndex + 1), _x]; } forEach (_x select 3);
                };
                
                { (_crewUnits select _forEachIndex) setUnitLoadout _x; } forEach _crewGear;
            };
        } forEach _SelGroup;

    } else {
        _grp = [([_selectedPos,0,_SpawnRadius,10] call BIS_fnc_findSafePos),_side,_Pool] call BIS_fnc_spawnGroup;
    }; 
        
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

            _grp setVariable ["DNBT_HeliData", _heliData, true];
            
            // Stamp the underlying vehicle object(s) as well for easy script queries
            {
                private _veh = vehicle _x;

                _veh setVariable ["DNBT_HeliData", _heliData, true];
            }
            forEach (units _grp);
        };

        if not (isNil "_ExtraArgs") then 
        {
            if (_ExtraArgs != "") then { (leader _grp) call compile _ExtraArgs; };
        };
    };

    _grp;
};
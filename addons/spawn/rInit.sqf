SpawnRGroup = {
    // Expects _Pool to be exactly ONE group signature structure array
    params ["_SpawnPos", "_SpawnRadius", "_side", "_Pool", "_maxSpot", "_ExtraArgs"];

    if (isNil "_Pool" || { _Pool isEqualTo [] }) exitWith { systemChat "SpawnRGroup Error: Provided group data is empty or undefined!"; };
    if (isNil "_side") exitWith { systemChat "SpawnRGroup Error: Side is undefined!"; };
    if (isNil "_SpawnPos" || { _SpawnPos isEqualTo [] }) exitWith { systemChat "SpawnRGroup Error: Spawn positions missing!"; };

    private _selectedPos = selectRandom _SpawnPos;
    private _grp = grpNull;

    private _SelGroup = [];
    private _assignedType = "Default";

    // Directly process the single group array passed into the function
    if ((typeName _Pool) isEqualTo "ARRAY") then {
        // Unbox metadata if it contains a group type string tag
        if (count _Pool > 1 && { typeName (_Pool select 1) isEqualTo "STRING" }) then {
            _SelGroup = _Pool select 0;
            _assignedType = _Pool select 1;
        } else {
            _SelGroup = _Pool;
        };

        if not ((typeName (_SelGroup select 0)) isEqualTo "ARRAY") then {
            {_SelGroup set [_foreachindex,[_x,[],[],[]]]} foreach _SelGroup;
        };

        _grp = createGroup _side;
        _selectedPos = ([_selectedPos,0,_SpawnRadius,10] call BIS_fnc_findSafePos);
        
        private _dummyClass = switch (_side) do {
            case west: { "B_Survivor_F" };
            case east: { "O_Survivor_F" };
            case resistance: { "I_Survivor_F" };
            default { "C_man_1" };
        };
        private _dummy = _grp createUnit [_dummyClass, _selectedPos, [], 0, "NONE"];
        
        {
            private _class = "";
            private _gear = [];
            
            if (typeName (_x select 0) isEqualTo "ARRAY") then {
                _class = (_x select 0) select 0;
                _gear = (_x select 0) select 1;
            } else {
                _class = _x select 0;
                _gear = _x select 1;
            };

            if (_class isKindOf "Man") then {
                private _tempGrp = createGroup [civilian, true];
                private _unit = _tempGrp createUnit [_class, ([_selectedPos,0,30,1] call BIS_fnc_findSafePos), [], 0, "NONE"];
                
                [_unit] joinSilent _grp;
                deleteGroup _tempGrp;
                
                if not (_gear isEqualTo []) then { _unit setUnitLoadout _gear; };

            } else {
                private _crewGear = _x select 1;
                
                private _tempGrp = createGroup [civilian, true];
                private _vharr = [([_selectedPos,0,75,10] call BIS_fnc_findSafePos), 0, _class, _tempGrp] call BIS_fnc_spawnVehicle;
                private _vehObj = _vharr select 0; 
                private _crewUnits = _vharr select 1;
                
                {
                    [_x] joinSilent _grp;
                } forEach _crewUnits;
                (group _vehObj) deleteGroupWhenEmpty true;
                
                if not ((_x select 3) isEqualTo []) then {
                    {
                        _vehObj setPylonLoadOut [(_forEachIndex + 1), _x];
                    } forEach (_x select 3);
                };
                
                {
                    (_crewUnits select _foreachindex) setUnitLoadout _x;
                } foreach _crewGear;
            };
        } foreach _SelGroup;

        deleteVehicle _dummy;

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

        if not (isNil "_ExtraArgs") then {
            if (_ExtraArgs != "") then { (leader _grp) call compile _ExtraArgs; };
        };
    };

    _grp;
};
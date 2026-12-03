params ["_veh"];

    private _driver = driver _veh;
    if (isNull _driver || { !alive _driver }) exitWith {};

    _driver setVariable ["DNBT_DrivenVeh", _veh];

    _driver addEventHandler ["Killed", {
        params ["_unit"];
        private _veh = _unit getVariable ["DNBT_DrivenVeh", objectParent _unit];
        if (isNull _veh) exitWith {};

        // Re-allow combat unloading on the vehicle now that the driver is dead
        _veh setUnloadInCombat [true, true];

        private _crewGrp = group _unit;
        private _infGroups = [];

        // Unlink combined-arms infantry group if paired
        if (_crewGrp getVariable ["DNBT_InCombinedSquad", false]) then {
            private _pairedInf = _crewGrp getVariable ["DNBT_PairedGroup", objNull];
            _crewGrp setVariable ["DNBT_InCombinedSquad", false, true];
            _crewGrp setVariable ["DNBT_PairedGroup", objNull, true];
            if (!isNull _pairedInf) then {
                _infGroups pushBackUnique _pairedInf;
            };
        };

        // Unlink transport-pool infantry group if assigned
        private _assignedInfReq = _crewGrp getVariable ["DNBT_AssignedInfGroup", []];
        if !(_assignedInfReq isEqualTo []) then {
            private _poolInf = _assignedInfReq param [3, objNull];
            _crewGrp setVariable ["DNBT_AssignedInfGroup", [], true];
            if (!isNull _poolInf) then {
                _infGroups pushBackUnique _poolInf;
            };
        };

        // Force all embarked non-crew units to bail immediately
        {
            if (alive _x && { !(_x in (units _crewGrp)) }) then {
                _infGroups pushBackUnique (group _x);
                unassignVehicle _x;
                [_x] orderGetIn false;
                doGetOut _x;
                //moveOut _x;
            };
        } forEach (crew _veh);

        // Restore infantry groups to active foot state and clear boarding/dismount waypoints
        {
            if (!isNull _x) then {
                _x leaveVehicle _veh;
                _x setVariable ["DNBT_AssignedTransport", objNull, true];
                _x setVariable ["DNBT_InCombinedSquad", false, true];
                _x setVariable ["DNBT_PairedGroup", objNull, true];
                _x setBehaviourStrong "AWARE";

                for "_w" from ((count (waypoints _x)) - 1) to 0 step -1 do {
                    if ((waypointType [_x, _w]) in ["GETIN", "GETOUT"]) then {
                        deleteWaypoint [_x, _w];
                    };
                };

                _x setVariable ["DNBT_SquadState", -1, true];
            };
        } forEach _infGroups;
    }];
params ["_deployArray", "_squadInfo", "_objCombinedGroups", "_unloadPoints", "_objPos", "_side", "_phase", "_commanderPos", "_instantLoading", "_debug"];

private _needTransport = [];

// ==================== PASS 1: INFANTRY DEPLOYMENT & TRANSPORT MOUNTING ====================

{
    private _group = _x select 0;

    private _typeIndex = _group getVariable ["DNBT_TypeIndex", 0];
    private _vehCategory = (_squadInfo select 2) select _typeIndex; // 0 = Infantry, 1 = Vehicle, 2 = Transport
    private _deploySquare = _x select 1;

    if (_vehCategory == 0) then
    {
        // clear existing waypoints
        while {count (waypoints _group) > 0} do { deleteWaypoint ((waypoints _group) select 0); };

        if ((_group getVariable ["DNBT_SquadState", -1]) == -3) then
        {
            // Break combat and move on foot to deploy square without calling transport
            { _group forgetTarget _x; } forEach (_group targets [true, 0]);
            _group setBehaviourStrong "AWARE";
            _group setSpeedMode "NORMAL";
        }
        else
        {
            //check combined groups for transport and apply transport waypoints
            private _structIndex = _objCombinedGroups findIf { (_x select 1) == _group };
            private _transportGroup = if (_structIndex != -1) then {
                (_objCombinedGroups select _structIndex) select 2
            } else {
                if (_group getVariable ["DNBT_InCombinedSquad", false]) then {
                    _group getVariable ["DNBT_PairedGroup", objNull]
                } else {
                    objNull
                }
            };

            if (!isNull _transportGroup && { ({ alive _x } count (units _transportGroup)) > 0 }) then
            {
                // Commit bidirectional combined pairing now that both groups are deploying together
                _group setVariable ["DNBT_InCombinedSquad", true, true];
                _group setVariable ["DNBT_PairedGroup", _transportGroup, true];
                _transportGroup setVariable ["DNBT_InCombinedSquad", true, true];
                _transportGroup setVariable ["DNBT_PairedGroup", _group, true];

                // Apply load/unload waypoints directly
                [_transportGroup, _group, _deployArray, _unloadPoints, _commanderPos, _objPos, _instantLoading] call DNBT_fnc_assignTransportWaypoints;           
            }
            else
            {
                // Clear stale pairing if distributeSquads split an existing combined squad
                if (_group getVariable ["DNBT_InCombinedSquad", false]) then {
                    private _oldPair = _group getVariable ["DNBT_PairedGroup", objNull];
                    _group setVariable ["DNBT_InCombinedSquad", false, true];
                    _group setVariable ["DNBT_PairedGroup", objNull, true];
                    if (!isNull _oldPair) then {
                        _oldPair setVariable ["DNBT_InCombinedSquad", false, true];
                        _oldPair setVariable ["DNBT_PairedGroup", objNull, true];
                    };
                };

                // Transport pool request / reroute array
                private _groupSize = _group getVariable "DNBT_GroupSize";
                private _dist = (position leader _group) distance2D (_deploySquare select 0);
                private _existingTrans = _group getVariable ["DNBT_AssignedTransport", objNull];

                if (!isNull _existingTrans) then
                {
                    private _tVeh = vehicle (leader _existingTrans);
                    private _alreadyEmbarkedInPool = !isNull _tVeh && { ({ (vehicle _x) == _tVeh } count (units _group)) > 0 };

                    if (_alreadyEmbarkedInPool || { _dist > 1000 }) then
                    {
                        private _existingReqIdx = _needTransport findIf { (_x select 3) == _group };
                        if (_existingReqIdx != -1) then {
                            _needTransport set [_existingReqIdx, [_groupSize, _dist, (_deploySquare select 0), _group]];
                        } else {
                            _needTransport pushBack [_groupSize, _dist, (_deploySquare select 0), _group];
                        };
                    }
                    else
                    {
                        // Squad has not boarded yet and new objective is within 1km: unlink so updateTransportPool recalls it
                        _group setVariable ["DNBT_AssignedTransport", objNull, true];
                        _existingTrans setVariable ["DNBT_AssignedInfGroup", [], true];
                        _existingTrans setVariable ["DNBT_PickupWaitTurns", 0, true];
                        while { count (waypoints _existingTrans) > 0 } do {
                            deleteWaypoint ((waypoints _existingTrans) select 0);
                        };
                    };
                }
                else
                {
                    if (_dist > 1000) then
                    {
                        private _existingReqIdx = _needTransport findIf { (_x select 3) == _group };
                        if (_existingReqIdx != -1) then {
                            _needTransport set [_existingReqIdx, [_groupSize, _dist, (_deploySquare select 0), _group]];
                        } else {
                            _needTransport pushBack [_groupSize, _dist, (_deploySquare select 0), _group];
                        };
                    };
                };
            };
        };

        // ==================== FINAL DEPLOYMENT WAYPOINT ====================

        //get best pos in grid for final waypoint
        private _bestLocalPos = [_deploySquare, 120, _typeIndex, false] call DNBT_fnc_getDeployPos;

        //draw marker if debug
        if (_debug == 1) then
        {
            private _marker = _group getVariable "DNBT_GroupMarker";
            _marker setMarkerAlpha 1;
            _marker setMarkerPos _bestLocalPos;
        };

        // Final deployment waypoint
        private _wpMove = _group addWaypoint [_bestLocalPos, 0];

        //seek and destroy if in ATTACK phase
        if (_phase == "ATTACK") then
        {
            _wpMove setWaypointType "SAD";
        } 
        else
        {
            _wpMove setWaypointType "MOVE";
        };

        _wpMove setWaypointStatements 
        [
            "true",
            "(group this) setVariable ['DNBT_SquadState', 1, true];"
        ];
    };
} forEach _deployArray; 



// ==================== PASS 2: VEHICLE & TRANSPORT MANEUVERS ====================

{
    private _group = _x select 0;

    private _typeIndex = _group getVariable ["DNBT_TypeIndex", 0];
    private _vehCategory = (_squadInfo select 2) select _typeIndex;

    //if vehicle or transport
    if (_vehCategory == 1 || _vehCategory == 2) then
    {   
        private _deploySquare = _x select 1;

        // Check if transport was paired in Pass 1 or is already in a combined squad
        private _isCombinedTrans = ((_objCombinedGroups findIf { (_x select 2) == _group }) != -1) || {
            (_group getVariable ["DNBT_InCombinedSquad", false]) && { !isNull (_group getVariable ["DNBT_PairedGroup", objNull]) }
        };

        if (!_isCombinedTrans) then
        {
            if (_group getVariable ["DNBT_InCombinedSquad", false]) then {
                private _oldPair = _group getVariable ["DNBT_PairedGroup", objNull];
                _group setVariable ["DNBT_InCombinedSquad", false, true];
                _group setVariable ["DNBT_PairedGroup", objNull, true];
                if (!isNull _oldPair) then {
                    _oldPair setVariable ["DNBT_InCombinedSquad", false, true];
                    _oldPair setVariable ["DNBT_PairedGroup", objNull, true];
                };
            };

            [_group, _deploySquare, _commanderPos, _unloadPoints, _objPos] call DNBT_fnc_assignVehicleWaypoints;
        };

        
        // ==================== FINAL DEPLOYMENT WAYPOINT ====================

        //get best pos in grid for final waypoint
        private _bestLocalPos = [_deploySquare, 120, _typeIndex, true] call DNBT_fnc_getDeployPos;

        //draw marker if debug
        if (_debug == 1) then
        {
            private _marker = _group getVariable "DNBT_GroupMarker";
            _marker setMarkerAlpha 1;
            _marker setMarkerPos _bestLocalPos;
        };

        // Final waypoint: Move to assigned deployment square
        private _wpMove = _group addWaypoint [_bestLocalPos, 0];
        _wpMove setWaypointType "MOVE";
        _wpMove setWaypointStatements 
        [
            "true",
            "(group this) setVariable ['DNBT_SquadState', 1, true];"
        ];

        private _dbgVeh = vehicle (leader _group);
    };
} forEach _deployArray;

_needTransport;
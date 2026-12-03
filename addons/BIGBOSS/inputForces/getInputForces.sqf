params ["_registeredGroups", "_commanderIndex", "_side", "_squadInfo", "_turnNumber"];



// ==================== GET ALL UNREGISTERED SQUADS ====================

// remove null groups from registered forces
_registeredGroups = _registeredGroups select _commanderIndex;
_registeredGroups = _registeredGroups select {!isNull _x};

private _sideGroups = groups _side;
private _newGroups = _sideGroups - _registeredGroups;
private _availableGroups = [];
private _transportPoolGroups = [];
private _supportPoolGroups = [];

{
    if (({ alive _x } count (units _x)) > 0) then
    {
        private _typeIndex = -1;
        private _groupType = _x getVariable ["DNBT_GroupType", "Empty"];

        switch (_groupType) do
        {
            case "INF": {_typeIndex = 0};
            case "IAT": {_typeIndex = 1};
            case "IAA": {_typeIndex = 2};
            case "IRC": {_typeIndex = 3};
            case "IAS": {_typeIndex = 4};
            case "LTV": {_typeIndex = 5};
            case "APC": {_typeIndex = 6};
            case "IFV": {_typeIndex = 7};
            case "TNK": {_typeIndex = 8};
            case "VAT": {_typeIndex = 9};
            case "VRC": {_typeIndex = 10};
            case "VAA": {_typeIndex = 11};
            default {_typeIndex = -1};
        };

        //always add new groups to _registeredGroups for tracking
        _registeredGroups pushBackUnique _x; 

        //delete all groups when empty
        _x deleteGroupWhenEmpty true;

        if (_typeIndex >= 0) then
        {   
            //pushback group to output array if vaild
            _availableGroups pushBack _x;

            // ==================== APPLY CUSTOM VARIABLES ====================

            //set group type index as custom variable
            _x setVariable ["DNBT_TypeIndex", _typeIndex, true];

            // Get the base power for asset type and apply variable
            private _squadBasePower = (_squadInfo select 0) select _typeIndex;
            _x setVariable ["DNBT_SquadPower", _squadBasePower, true];

            // Get vehicle type for type index from squadinfo and apply variable
            private _groupVehicleType = (_squadInfo select 2) select _typeIndex;
            _x setVariable ["DNBT_VehicleType", _groupVehicleType, true];

            //apply state to group (-2 = in transit, -1 = available, 0 = active in combat zone, 1+ = idle in combat zone for x turns)
            _x setVariable ["DNBT_SquadState", -1, true];
            
            //apply combined squad variable to group
            _x setVariable ["DNBT_InCombinedSquad", false, true];
            
            //apply current zone variable for zone deployment blacklisting
            _x setVariable ["DNBT_CurrentZoneIndex", -1, true];


            
            // ==================== DRAW SQUAD MARKER ====================
            
            private _markerUID = missionNamespace getVariable ["DNBT_MarkerUID", 0];
            missionNamespace setVariable ["DNBT_MarkerUID", _markerUID + 1];

            private _groupMarkerName = format ["m_%1_%2_%3", _side, groupId _x, _markerUID];
            private _groupPos = getPos (leader _x);
            private _groupMarker = createMarker [_groupMarkerName, _groupPos];

            private _sideIndex = 0;
            switch _side do
            {
                case west: {_sideIndex = 0};
                case east: {_sideIndex = 1};
                case resistance: {_sideIndex = 2};
            };

            _groupMarker setMarkerType (((_squadInfo select 1) select _sideIndex) select _typeIndex);
            _groupMarker setMarkerAlpha 0;

            //apply marker variable to group
            _x setVariable ["DNBT_GroupMarker", _groupMarker, true];

            // Event handler to delete marker when all units in the group die/leave
            _x addEventHandler ["Empty", {
                params ["_group"];
                
                private _marker = _group getVariable ["DNBT_GroupMarker", ""];
                deleteMarker _marker;
            }];

            // ==================== GET GROUP SIZE / TRANSPORT CAPACITY ====================

            private _groupSize = 0;

            //if infanty
            if (((_squadInfo select 2) select _typeIndex) == 0) then
            {
                _groupSize = {alive _x} count (units _x);
            }
            else
            {
                // if transport
                if (((_squadInfo select 2) select _typeIndex) == 2) then
                {
                    private _checkedVehicles = []; // Track vehicles to avoid counting the same one twice
                    
                    {
                        private _veh = objectParent _x; // gets the vehicle the unit is sitting in
                        _veh allowCrewInImmobile true;
                        
                        // If they are in a valid vehicle that hasn't been counted yet
                        if (!isNull _veh && {!(_veh in _checkedVehicles) && (_veh isKindOf "AllVehicles")}) then 
                        {
                            _checkedVehicles pushBack _veh;
                            _groupSize = _groupSize + (_veh emptyPositions "cargo");
                        };
                    } forEach (units _x);
                }
                else
                {
                    //standalone vehicle
                    private _veh = vehicle leader _x; // gets the vehicle the unit is sitting in
                    _veh allowCrewInImmobile true;
                };

                // Attach driver bailout EH for transport-capable combat vehicles (LTV, APC, IFV)
                if (_typeIndex in [5, 6, 7]) then
                {
                    private _grpVehicles = [];
                    {
                        private _veh = objectParent _x;
                        if (!isNull _veh && { !(_veh in _grpVehicles) } && { _veh isKindOf "AllVehicles" }) then {
                            _grpVehicles pushBack _veh;
                            [_veh] call DNBT_fnc_cargoBailEH;
                        };
                    } forEach (units _x);
                };
            };
            //save to custom variable
            _x setVariable ["DNBT_GroupSize", _groupSize, true];



            // ==================== RECON GROUP CHEAT ====================

            private _typeIndex = _x getVariable ["DNBT_TypeIndex", 0];

            if (_typeIndex == 3 || _typeIndex == 10) then
            {                
                [_x, _commanderIndex] spawn 
                {
                    params ["_group", "_commanderIndex"];
                    
                    while { !isNull _group && { {alive _x} count (units _group) > 0 } } do 
                    {
                        private _enemyGroups = missionNamespace getVariable ["DNBT_EnemyGroups", [[],[]]];
                        _enemyGroups = _enemyGroups select _commanderIndex;

                        private _scanRadius = 2000 ^ 2;
                        private _groupPos = getPos leader _group;
                        
                        // Find all enemy units near the loiter zone
                        {
                            // If the enemy is within range and alive
                            if ((_groupPos distanceSqr (getPosWorld leader _x) < _scanRadius)) then 
                            {
                                // Force the group and crew to instantly spot/know the enemy unit
                                //{
                                //    _group reveal [_x, 0.2];
                                //} 
                                //forEach units _x;

                                _group reveal [leader _x, 0.2];

                                if (!isNull vehicle leader _x) then
                                {
                                    _group reveal [vehicle leader _x, 0.2];
                                };
                            };
                        }
                        forEach _enemyGroups;

                        //random to desync checks
                        sleep (5 + random 5);
                    };
                };
            };
        }
        else
        {
            // ==================== GET NEW TRANSPORT POOL GROUPS ====================

            switch (_groupType) do
            {
                case "TPH": {_typeIndex = 0};
                case "TPL": {_typeIndex = 1};
                case "STH": {_typeIndex = 2};
                case "STL": {_typeIndex = 3};
                default {_typeIndex = -1};
            };

            if (_typeIndex >= 0) then
            {
                //get transport capacity
                private _groupSize = 0;

                private _checkedVehicles = []; // Track vehicles to avoid counting the same one twice           
                {
                    private _veh = objectParent _x; // gets the vehicle the unit is sitting in
                    _veh allowCrewInImmobile true;
                    
                    // If they are in a valid vehicle that hasn't been counted yet
                    if (!isNull _veh && {!(_veh in _checkedVehicles) && (_veh isKindOf "AllVehicles")}) then 
                    {
                        _checkedVehicles pushBack _veh;
                        _groupSize = _groupSize + (_veh emptyPositions "cargo");
                    };
                } forEach (units _x);

                //save to custom variable
                _x setVariable ["DNBT_GroupSize", _groupSize, true];

                //transport state variable (true - available)
                _x setVariable ["DNBT_AssetAvailable", true, true];

                // ==================== HELI DESTRUCTION CLEANUP ====================
                // If this is a helicopter transport type (0 = TPH, 2 = STH), add destruction EH
                if (_typeIndex == 0 || _typeIndex == 2) then
                {
                    
                    {
                        _x addEventHandler ["Killed", {
                            params ["_veh"];
                            private _pads = _veh getVariable ["DNBT_CurrentHeliPads", []];
                            {
                                deleteVehicle _x;
                            } 
                            forEach _pads;

                            _pads = _veh getVariable "DNBT_RTBHeli";
                            deleteVehicle (_pads select 1);
                        }];
                    } forEach _checkedVehicles;           
                }
                else
                {
                    // ==================== PREVENT COMBAT STOP / FREEZE FOR LAND TRANSPORTS ====================
                    //private _transGrp = _x;
                    //private _hasWeapons = false;

                    {
                        _x setUnloadInCombat [false, false];
                        _x allowCrewInImmobile [true, true];

                        driver _x disableAI "TARGET";
                        driver _x disableAI "AUTOCOMBAT";
                        driver _x disableAI "COVER";
                        driver _x disableAI "SUPPRESSION";
                        //driver _x disableAI "FSM";

                        driver _x setBehaviour "CARELESS";
                        driver _x allowFleeing 0;        

                        // Attach driver bailout EH for land transport pool vehicles (TPL, STL)
                        [_x] call DNBT_fnc_cargoBailEH;    
                    } forEach _checkedVehicles;
                };

                // ==================================================================

                _transportPoolGroups pushBack [_typeIndex, _groupSize, _x];
            }
            else
            {
                // ==================== GET NEW SUPPORT GROUPS ====================

                switch (_groupType) do
                {
                    case "VSP": {_typeIndex = 0};
                    default {_typeIndex = -1};
                };

                if (_typeIndex >= 0) then
                {
                    //init with empty support mission
                    _x setVariable ["DNBT_SupportMission", []];
                    _supportPoolGroups pushBack _x;
                };
            };
        };

        switch (_groupType) do
        {
            case "TPH";
            case "STH":
                {
                    private _veh = vehicle (leader _x);
                    _veh allowCrewInImmobile true;
                };
        };
    };
}
foreach _newGroups;

//set base power of initial spawned forces for respawn calculations
if (_turnNumber == 0) then
{
    private _allBasePower = missionNamespace getVariable ["DNBT_SideBasePower", []];
    private _sideBasePower = 0;
    {
        private _groupPower = _x getVariable "DNBT_SquadPower";
        _sideBasePower = _sideBasePower + _groupPower;
    } forEach _availableGroups;

    _allBasePower pushBack [_side, _sideBasePower];
    missionNamespace setVariable ["DNBT_SideBasePower", _allBasePower, true];
};

private _return = [_registeredGroups, _availableGroups, _transportPoolGroups, _supportPoolGroups];
_return;
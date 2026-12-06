private _logic = _this select 0;
private _activated = _this param [2, true];

if (!isServer || !_activated) exitWith {};

private _SyncedAssets = [];
private _PoolModules = [];
private _SyncedCompilers = [];
private _PlayerSpawnModules = [];

private _isRandomPool = _logic getVariable ["_randomPool", false];
private _numGroups = _logic getVariable ["_numGroups", 1];

// Separate synchronized objects immediately so AI assets are frozen at mission init
{
    switch (typeOf _x) do {
        case "DNBT_SpawnForces_Module";
        case "DNBT_RespawnForces_Module";
        case "DNBT_CriticalAssetSpawner_Module": { _PoolModules pushBackUnique _x; };
        case "DNBT_PlayerSpawnHandler": { _PlayerSpawnModules pushBackUnique _x; };
        case "DNBT_AssetCompiler_Module": { _SyncedCompilers pushBackUnique _x; };
        default 
        { 
            _SyncedAssets pushBack _x; 
            
            // Check if the asset or any member in its group is a player
            private _isPlayerAsset = isPlayer _x || { { isPlayer _x } count (units (group _x)) > 0 };

            if (!_isPlayerAsset) then {
                _x enableSimulationGlobal false; 
                _x allowDamage false;
            };
        };
    };
} forEach (synchronizedObjects _logic);

{
    private _compiler = _x;
    {
        switch (typeOf _x) do {
            case "DNBT_SpawnForces_Module";
            case "DNBT_RespawnForces_Module";
            case "DNBT_CriticalAssetSpawner_Module": { _PoolModules pushBackUnique _x; };
            case "DNBT_PlayerSpawnHandler": { _PlayerSpawnModules pushBackUnique _x; };
        };
    } forEach (synchronizedObjects _compiler);
} forEach _SyncedCompilers;

// Wait until mission start so 3den Garage init lines and DLC vehicle init EHs have executed
[_logic, _SyncedAssets, _PoolModules, _PlayerSpawnModules, _isRandomPool, _numGroups] spawn {
    params ["_logic", "_SyncedAssets", "_PoolModules", "_PlayerSpawnModules", "_isRandomPool", "_numGroups"];

    waitUntil { time > 0 };
    sleep 0.02;

    private _MainPool = [];
    private _SyncedGroups = [];
    private _SyncedEmpties = [];

    // Player spawn handler specific data
    private _PlayerLoadout = [];
    private _PlayerVehicleData = []; 
    private _PlayerGroupPool = [];
    private _PlayerGroupType = "Default";
    private _OtherGroupsPool = [];
    private _playerIsLeader = false;

    {
        if not ((crew _x) isEqualTo []) then {
            _SyncedGroups pushBackUnique (group _x);
        } else {
            _SyncedEmpties pushBackUnique _x;
        };
    } forEach _SyncedAssets;

    {
        private _currentGrp = _x;
        private _GUnits = [];
        private _Vehicles = [];
        private _containsPlayer = false;
        private _PlayerVehicles = [];

        // Check if the player is leader of this group
        private _origLeader = leader _currentGrp;

        private _grpType = "Default";
        {
            private _checkType = _x getVariable ["DNBT_GroupType", ""];
            if (_checkType == "" && { vehicle _x != _x }) then {
                _checkType = (vehicle _x) getVariable ["DNBT_GroupType", ""];
            };
            if (_checkType != "") exitWith { _grpType = _checkType; };
        } forEach (units _currentGrp);

        {
            if (isPlayer _x) then {
                _containsPlayer = true;
                _PlayerLoadout = getUnitLoadout _x;
                _playerIsLeader = (_origLeader == _x);
                
                if ((vehicle _x) != _x) then {
                    private _pVeh = vehicle _x;
                    _PlayerVehicles pushBackUnique _pVeh;
                    
                    private _pylons = getPylonMagazines _pVeh;
                    private _playerRole = assignedVehicleRole _x;
                    private _vehCustom = [_pVeh] call BIS_fnc_getVehicleCustomization;
                    
                    _PlayerVehicleData pushBack [typeOf _pVeh, _pylons, _playerRole, _vehCustom];
                };
            } else {
                if ((vehicle _x) == _x) then {
                    _GUnits pushBack [(typeOf _x), getUnitLoadout _x];
                } else {
                    _Vehicles pushBackUnique (vehicle _x);
                };
            };
        } forEach (units _currentGrp);

        {
            if ((_x in _PlayerVehicles) || { ((crew _x) findIf { isPlayer _x }) != -1 }) then {
                _containsPlayer = true;
                _PlayerVehicles pushBackUnique _x;

                // Record non-player AI co-crew as infantry so they board _newVeh without spawning a duplicate vehicle
                {
                    if (!isPlayer _x) then {
                        _GUnits pushBack [(typeOf _x), getUnitLoadout _x];
                    };
                } forEach (crew _x);
            } else {
                private _crewGear = [];
                private _crewClasses = [];
                private _pylons = [];

                {
                    _crewGear pushBack (getUnitLoadout _x);
                    _crewClasses pushBack (typeOf _x);
                } forEach (crew _x);

                _pylons = getPylonMagazines _x;
                private _vehCustom = [_x] call BIS_fnc_getVehicleCustomization;

                _GUnits pushBack [(typeOf _x), _crewGear, _crewClasses, _pylons, _vehCustom];
            };
        } forEach _Vehicles;

        if (_containsPlayer) then 
        {
            if (_grpType in ["TPH", "STH"] && { count _PlayerVehicles > 0 }) then 
            {
                private _pVeh = _PlayerVehicles select 0;
                private _heliData = _pVeh getVariable ["DNBT_HeliData", []];

                // Preserve TPH/STH tag and heli metadata for BIGBOSS and respawns
                _PlayerGroupPool = [_GUnits, _grpType];
                if !(_heliData isEqualTo []) then {
                    _PlayerGroupPool append _heliData;
                };

                // Save _heliData into _PlayerVehicleData so respawned helicopters retain it
                if !(_PlayerVehicleData isEqualTo []) then {
                    (_PlayerVehicleData select 0) set [4, _heliData];
                };

                // Initialize mission-start heli variables for the editor-placed aircraft
                private _rtbPos = [getPosATL _pVeh select 0, getPosATL _pVeh select 1, 0];
                private _rtbPad = "Land_HelipadEmpty_F" createVehicle _rtbPos;

                _currentGrp setVariable ["DNBT_GroupType", _grpType, true];
                _currentGrp setVariable ["DNBT_RTBHeli", [_rtbPos, _rtbPad], true];
                _currentGrp setVariable ["DNBT_HeliData", _heliData, true];
                _currentGrp setVariable ["DNBT_AssetAvailable", true, true];

                _pVeh setVariable ["DNBT_RTBHeli", [_rtbPos, _rtbPad], true];
                _pVeh setVariable ["DNBT_HeliData", _heliData, true];
            }
            else
            {
                _PlayerGroupPool = [_GUnits, "PLAYER"];
            };
        } 
        else
        {
            // Get extra info for heli groups
            private _groupComp = [_GUnits, _grpType];

            if (_grpType in ["TPH", "STH"] && {count _Vehicles > 0}) then 
            {
                private _veh = _Vehicles select 0;

                private _heliData = _veh getVariable "DNBT_HeliData";
                _groupComp append _heliData;
            };

            _MainPool pushBack _groupComp;
            _OtherGroupsPool pushBack _groupComp;

            // Clean up non-player groups only
            { deleteVehicle _x; } forEach (units _currentGrp);
            { deleteVehicle _x; } forEach _Vehicles;
            deleteGroup _currentGrp;
        };

    } forEach _SyncedGroups;

    {
        private _pylons = getPylonMagazines _x;
        private _vehCustom = [_x] call BIS_fnc_getVehicleCustomization;
        
        private _checkType = _x getVariable ["DNBT_GroupType", "Default"];
        
        private _emptyComp = if (_checkType in ["TPH", "STH"]) then {
            private _heliSize   = _x getVariable ["DNBT_HeliSize", 10];
            private _allowCAS   = _x getVariable ["DNBT_AllowCAS", false];
            private _allowAT    = _x getVariable ["DNBT_AllowAT", false];
            private _allowRecon = _x getVariable ["DNBT_AllowRecon", false];
            
            [[[(typeOf _x), [], [], _pylons, _vehCustom]], _checkType, _heliSize, _allowCAS, _allowAT, _allowRecon]
        } else {
            [[[(typeOf _x), [], [], _pylons, _vehCustom]], _checkType]
        };
        
        _MainPool pushBack _emptyComp;
        _OtherGroupsPool pushBack _emptyComp;
        
        deleteVehicle _x;
        
    } forEach _SyncedEmpties;

    {
        private _existingPools = _x getVariable ["_CompilerPools", []];
        _existingPools pushBack [_MainPool, _isRandomPool, _numGroups];
        _x setVariable ["_CompilerPools", _existingPools];
        //_x setVariable ["_Pool", str _MainPool];

        private _completedCompilers = _x getVariable ["_CompletedCompilers", []];
        _completedCompilers pushBackUnique _logic;
        _x setVariable ["_CompletedCompilers", _completedCompilers];
    } forEach _PoolModules;

    {
        _x setVariable ["DNBT_PlayerLoadout", _PlayerLoadout];
        _x setVariable ["DNBT_PlayerVehicleData", _PlayerVehicleData];
        _x setVariable ["DNBT_PlayerGroupPool", _PlayerGroupPool];
        _x setVariable ["DNBT_OtherGroupsPool", _OtherGroupsPool];
        _x setVariable ["DNBT_PlayerIsLeader", _playerIsLeader];
        _x setVariable ["_PlayerHandlerData", [_PlayerLoadout, _PlayerVehicleData, _PlayerGroupPool, _OtherGroupsPool, _playerIsLeader]];

        private _completedCompilers = _x getVariable ["_CompletedCompilers", []];
        _completedCompilers pushBackUnique _logic;
        _x setVariable ["_CompletedCompilers", _completedCompilers];
    } forEach _PlayerSpawnModules;
};
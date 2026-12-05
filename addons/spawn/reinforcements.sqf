private _logic = _this select 0;
private _activated = _this param [2, true];

if (!isServer || !_activated) exitWith {};

private _sideVar = _logic getVariable ["_side", "west"];
private _side = if (_sideVar isEqualType "") then { call compile _sideVar } else { _sideVar };
private _rStrgt = _logic getVariable ["_rStrgt", 1];
private _SpawnPos = [getPos _logic];
private _SpawnRadius = _logic getVariable ["_SpawnRadius", 300];
private _ExtraArgs = _logic getVariable ["_ExtraArgs", ""];
private _maxSpot = _logic getVariable ["_maxSpot", true];

// Get threshold for respawn module
private _threshold = -1;
private _customBasePower = -1;

if ((typeOf _logic) == "DNBT_RespawnForces_Module") then
{
    _threshold = _logic getVariable "_threshold";
    _customBasePower = _logic getVariable ["_customBasePower", -1];
};

// Read the mode checkbox integer choice
private _spawnAllPoolsMode = _logic getVariable ["_spawnAllPools", true];

// Detect Objective modules synchronized directly to this spawn module
private _syncedObjectives = (synchronizedObjects _logic) select {
    typeOf _x == "DNBT_ModuleObjective"
};

// Helper function to execute spawning based on current setting
private _fn_spawnPoolGroups = {
    params ["_poolContainer", "_SpawnPos", "_SpawnRadius", "_side", "_maxSpot", "_ExtraArgs"];

    private _targetPool = _poolContainer select 0;
    private _isRandomPool = _poolContainer select 1;
    private _numGroups = _poolContainer select 2;

    for "_i" from 1 to _numGroups do
    {
        if (_isRandomPool) then 
        {
            // Choose _numGroups random groups
            if !(_targetPool isEqualTo []) then 
            {
                private _pickedGroup = selectRandom _targetPool;
                [_SpawnPos, _SpawnRadius, _side, _pickedGroup, _maxSpot, _ExtraArgs] call SpawnRGroup;
            };
        }
        else
        {
            // Spawn entire pool _numGroups times
            {
                [_SpawnPos, _SpawnRadius, _side, _x, _maxSpot, _ExtraArgs] call SpawnRGroup;
            } 
            forEach _targetPool;
        };
    };
};

// Main processing loop: determine target pools based on _spawnAllPoolsMode
private _fn_processSpawns = {
    params ["_compilerPools", "_spawnAllPoolsMode", "_SpawnPos", "_SpawnRadius", "_side", "_maxSpot", "_ExtraArgs", "_rStrgt", "_fn_spawnPoolGroups"];

    if (_compilerPools isEqualTo []) exitWith {};

    if (_spawnAllPoolsMode) then 
    {
        // Deploy from EVERY synchronized pool
        for "_i" from 1 to _rStrgt do
        {
            {
                [_x, _SpawnPos, _SpawnRadius, _side, _maxSpot, _ExtraArgs] call _fn_spawnPoolGroups;
            } forEach _compilerPools;
        };
    } 
    else 
    {
        // Select ONE pool at random and deploy from it
        for "_i" from 1 to _rStrgt do
        {
            private _selectedPool = selectRandom _compilerPools;
            [_selectedPool, _SpawnPos, _SpawnRadius, _side, _maxSpot, _ExtraArgs] call _fn_spawnPoolGroups;
        };
    };
};

// ========================================================================
// BRANCH A: STANDARD SPAWN FORCES MODULE (threshold is default -1)
// ========================================================================
if (_threshold < 0) exitWith 
{
    [_logic, _syncedObjectives, _spawnAllPoolsMode, _SpawnPos, _SpawnRadius, _side, _maxSpot, _ExtraArgs, _rStrgt, _fn_spawnPoolGroups, _fn_processSpawns] spawn {
        params ["_logic", "_syncedObjectives", "_spawnAllPoolsMode", "_SpawnPos", "_SpawnRadius", "_side", "_maxSpot", "_ExtraArgs", "_rStrgt", "_fn_spawnPoolGroups", "_fn_processSpawns"];

        [_logic] call DNBT_fnc_waitForCompilers;

        if (_syncedObjectives isEqualTo []) then 
        {
            private _compilerPools = _logic getVariable ["_CompilerPools", []];
            [_compilerPools, _spawnAllPoolsMode, _SpawnPos, _SpawnRadius, _side, _maxSpot, _ExtraArgs, _rStrgt, _fn_spawnPoolGroups] call _fn_processSpawns;
        } 
        else 
        {
            // Synchronized to objective(s): register event callback on each objective
            private _spawnArgs = [_spawnAllPoolsMode, _SpawnPos, _SpawnRadius, _side, _maxSpot, _ExtraArgs, _rStrgt, _fn_spawnPoolGroups];

            {
                private _objLogic = _x;
                private _handlers = _objLogic getVariable ["DNBT_ObjSpawnHandlers", []];
                _handlers pushBack [_logic, _side, _fn_processSpawns, _spawnArgs, false];
                _objLogic setVariable ["DNBT_ObjSpawnHandlers", _handlers];

                // Fire immediately if this objective already initialized active & held by _side
                [_objLogic] call DNBT_fnc_triggerObjectiveSpawns;
            } forEach _syncedObjectives;
        };
    };
};

// ========================================================================
// BRANCH B: RESPAWN FORCES MODULE (threshold >= 0)
// ========================================================================
[_logic, _side, _threshold, _customBasePower, _spawnAllPoolsMode, _SpawnPos, _SpawnRadius, _maxSpot, _ExtraArgs, _rStrgt, _fn_spawnPoolGroups, _fn_processSpawns] spawn {
    params ["_logic", "_side", "_threshold", "_customBasePower", "_spawnAllPoolsMode", "_SpawnPos", "_SpawnRadius", "_maxSpot", "_ExtraArgs", "_rStrgt", "_fn_spawnPoolGroups", "_fn_processSpawns"];

    [_logic] call DNBT_fnc_waitForCompilers;

    private _thresholdPower = 0;
    private _sideIndex = -1;

    // Wait for total power to be initialized by the framework map/main script
    waitUntil { !isNil { missionNamespace getVariable "DNBT_SideBasePower" } };

    sleep 1;
    private _allBasePower = missionNamespace getVariable ["DNBT_SideBasePower", []];

    diag_log format ["DNBT_SideBasePower: %1", _allBasePower];
    _sideIndex = _allBasePower findIf { 
        private _pSide = _x select 0;
        (_pSide == _side) || { (str _pSide) == (str _side) }
    };

    if (_customBasePower < 0) then
    {  
        if (_sideIndex != -1) then {
            private _sideData = _allBasePower select _sideIndex;
            _thresholdPower = (_sideData select 1) * _threshold;
        };
    }
    else
    {
        _thresholdPower = _customBasePower * _threshold;
    };

    // Safely execute monitoring thread loop if power parameters are valid
    if (_thresholdPower >= 0 && _sideIndex != -1) then
    {
        while { !isNull _logic } do
        {
            sleep 30;

            private _sideCurrentPowerArray = missionNamespace getVariable ["DNBT_SideCurrentPower", []];
            
            diag_log format ["DNBT_SideCurrentPower: %1", _sideCurrentPowerArray];

            if (count _sideCurrentPowerArray > _sideIndex) then {
                private _currentSideData = _sideCurrentPowerArray select _sideIndex;
                private _sideCurrentPowerVal = _currentSideData select 1;

                // Only trigger if power metrics have successfully computed real data (>= 0)
                if (_sideCurrentPowerVal >= 0 && { _sideCurrentPowerVal <= _thresholdPower }) then
                {
                    private _compilerPools = _logic getVariable ["_CompilerPools", []];
                    [_compilerPools, _spawnAllPoolsMode, _SpawnPos, _SpawnRadius, _side, _maxSpot, _ExtraArgs, _rStrgt, _fn_spawnPoolGroups] call _fn_processSpawns;

                    // Wait one full AOR turn (or default 120s) so newly spawned forces register in DNBT_SideCurrentPower before re-checking
                    sleep (missionNamespace getVariable ["DNBT_TurnTime", 120]);
                };
            };
        };
    };
};
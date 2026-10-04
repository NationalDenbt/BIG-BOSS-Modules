//[Side, Strength (in number of groups per spawn from 1 to 10), Spawning Positions (as array of positions), Spawning Radius (In meters, recommended 100 to 700 depending on Strength. Minimum 10m.), Available Forces (number of groups), Faction, Threshold (from 0 to 1), Array of leaders for that side (example : [LeaderHQ,LeaderHQB,LeaderHQC]), Source object, Rejoining position]  spawn NR6_fnc_Reinforcements; 

//Ex: [east,1,[(getpos RO1),(getpos RO2),(getpos RO3)],100,50,"LOP_TKA",1,[LeaderHQC,LeaderHQD]]  spawn NR6_fnc_Reinforcements; 
//Ex (using custom faction): [west,1,[(getpos RB1),(getpos RB2)],100,30,"custom",1,[LeaderHQ,LeaderHQB],[['Hum_al_serg','Hum_al_corp','Hum_al_sold','Hum_al_sold','Hum_al_sold','Hum_al_corp','Hum_al_sold','Hum_al_snip','Hum_al_soldAT'],['Hum_al_serg','Hum_al_soldAT','Hum_al_soldAT','Hum_al_sold'],['C_mako1_al_F'],['MEOP_veh_kodiakArm_alliance']]] spawn NR6_fnc_Reinforcements;  

private _logic = _this select 0;

// Dynamic function verification fallback injection check
if (isNil "SpawnRGroup") then 
{
    call DNBT_fnc_reinfi;
};

private _side = call compile (_logic getvariable "_side");
private _rStrgt = _logic getvariable ["_rStrgt", 1];
private _SpawnPos =  [getpos _logic];
private _SpawnRadius = _logic getVariable ["_SpawnRadius", 300];
private _ExtraArgs = _logic getVariable ["_ExtraArgs", ""];
private _maxSpot = _logic getVariable ["_maxSpot", true];

//get threshold for respawn module
private _threshold = -1;
private _customBasePower = -1;

if ((typeOf _logic) == "DNBT_RespawnForces_Module") then
{
    _threshold = _logic getVariable ["_threshold", true];
    _customBasePower = _logic getVariable ["_customBasePower", -1];
};

// Read the mode checkbox integer choice
private _spawnAllPoolsMode = _logic getVariable ["_spawnAllPools", true];

private _compilerPools = _logic getVariable ["_CompilerPools", []];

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
            //choose _numGroups random groups
            if !(_targetPool isEqualTo []) then 
            {
                private _pickedGroup = selectRandom _targetPool;
                [_SpawnPos, _SpawnRadius, _side, _pickedGroup, _maxSpot, _ExtraArgs] call SpawnRGroup;
            };
        }
        else
        {
            //spawn entire pool _numGroups times
            {
                [_SpawnPos, _SpawnRadius, _side, _x, _maxSpot, _ExtraArgs] call SpawnRGroup;
            } 
            forEach _targetPool;
        }
    };
};

// Main processing loop: determine target pools based on _spawnAllPoolsMode
private _fn_processSpawns = {
    params ["_compilerPools", "_spawnAllPoolsMode", "_SpawnPos", "_SpawnRadius", "_side", "_maxSpot", "_ExtraArgs", "_rStrgt"];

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
    [_compilerPools, _spawnAllPoolsMode, _SpawnPos, _SpawnRadius, _side, _maxSpot, _ExtraArgs, _rStrgt] call _fn_processSpawns;
};

// ========================================================================
// BRANCH B: RESPAWN FORCES MODULE (threshold >= 0)
// ========================================================================
private _thresholdPower = 0;
private _sideIndex = -1;

if (_customBasePower < 0) then
{
    // Wait for total power to be initialized by the framework map/main script
    waitUntil { !isNil { missionNamespace getVariable "DNBT_SideBasePower" } };

    sleep 1;
    private _allBasePower = missionNamespace getVariable ["DNBT_SideBasePower", []];

    diag_log format ["DNBT_SideBasePower: %1", _allBasePower];
    _sideIndex = _allBasePower findIf { 
        private _pSide = _x select 0;
        (_pSide == _side) || { (str _pSide) == (str _side) }
    };
    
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
if (_thresholdPower > 0 && _sideIndex != -1) then
{
    while {true} do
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
                [_compilerPools, _spawnAllPoolsMode, _SpawnPos, _SpawnRadius, _side, _maxSpot, _ExtraArgs, _rStrgt] call _fn_processSpawns;
            };
        };
    };
};
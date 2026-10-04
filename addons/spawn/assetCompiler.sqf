private _logic = _this select 0;

private _SyncedAssets = [];
private _PoolModules = [];
private _SyncedCompilers = [];
private _MainPool = [];
private _SyncedGroups = [];
private _SyncedEmpties = [];
private _civVeh = [];
private _civMen = [];
private _civFact = [];

// Check if this Asset Compiler is set to Random Pool mode (default false)
private _isRandomPool = _logic getVariable ["_randomPool", false];
private _numGroups = _logic getVariable ["_numGroups", 1];

// Separate synchronized objects into asset compilers, spawn modules, and raw unit assets
{
    switch (typeOf _x) do {
        case "DNBT_SpawnForces_Module";
        case "DNBT_RespawnForces_Module": { _PoolModules pushBackUnique _x; };
        case "DNBT_AssetCompiler_Module": { _SyncedCompilers pushBackUnique _x; };
        default { 
            _SyncedAssets pushBack _x; 
            _x enableSimulationGlobal false; 
            _x allowDamage false;
        };
    };
} forEach (synchronizedObjects _logic);

// If other Asset Compilers are synchronized directly, make sure they are connected to all associated pool modules
{
    private _compiler = _x;
    {
        switch (typeOf _x) do {
            case "DNBT_SpawnForces_Module";
            case "DNBT_RespawnForces_Module": { _PoolModules pushBackUnique _x; };
        };
    } forEach (synchronizedObjects _compiler);
} forEach _SyncedCompilers;

{
    if not ((crew _x) isEqualTo []) then {
        _SyncedGroups pushBackUnique (group _x);
    } else {
        _SyncedEmpties pushBackUnique _x;
    };
} forEach _SyncedAssets;

{
    private _GUnits = [];
    private _Vehicles = [];

    // Detect if the user set a custom group type variable on any unit in this group
    private _grpType = "Default";
    {
        private _checkType = _x getVariable ["DNBT_GroupType", ""];
        if (_checkType != "") exitWith { _grpType = _checkType; };
    } forEach (units _x);

    {
        if ((vehicle _x) == _x) then {
            _civMen pushBack (typeOf _x); 
            _civFact pushBackUnique (faction _x); 
            _GUnits pushBack [(typeOf _x), getUnitLoadout _x];
        } else {
            _Vehicles pushBackUnique (vehicle _x);
        };
    } forEach (units _x);

    {
        private _crewGear = [];
        private _crewClasses = [];
        private _pylons = [];
        { _crewGear pushBack (getUnitLoadout _x); } forEach (crew _x);
        { _crewClasses pushBack (typeOf _x); } forEach (crew _x);
        _pylons = getPylonMagazines _x;

        _civFact pushBackUnique (faction _x);
        _civVeh pushBack (typeOf _x);
        _GUnits pushBack [(typeOf _x), _crewGear, _crewClasses, _pylons];

    } forEach _Vehicles;

    _MainPool pushBack [_GUnits, _grpType];

    { deleteVehicle _x; } forEach (units _x);
    { deleteVehicle _x; } forEach _Vehicles;
    deleteGroup _x;

} forEach _SyncedGroups;

{
    _pylons = getPylonMagazines _x;

    _civFact pushBackUnique (faction _x);
    _civVeh pushBack (typeOf _x);
    
    private _checkType = _x getVariable ["DNBT_GroupType", "Default"];
    _MainPool pushBack [[[(typeOf _x), [], [], _pylons]], _checkType];
    deleteVehicle _x;
    
} forEach _SyncedEmpties;

// Register pool structure [_MainPool, _isRandomPool, _numGroups] onto connected spawn modules
{
    private _existingPools = _x getVariable ["_CompilerPools", []];
    _existingPools pushBack [_MainPool, _isRandomPool, _numGroups];
    _x setVariable ["_CompilerPools", _existingPools];

    // Fallback single-pool variable assignment for backward compatibility
    _x setVariable ["_Pool", str _MainPool];

    /*
    if ((typeOf _x) == "NR6_AirReinfA_Module") then {
        _ModPool = [];
        {
            { _ModPool pushBack _x; } forEach _x;
        } forEach _MainPool;

        _x setVariable ["_Pool", str _ModPool];
    };
    */
    
} forEach _PoolModules;
private 
    [
    "_logic","_SyncedAssets","_PoolModules","_MainPool","_SyncedGroups","_SyncedEmpties","_ArrVar","_GUnits","_Vehicles","_crewGear","_crewClasses","_pylons","_civVeh","_civMen","_civFact"
    ];

_logic = _this select 0;

_SyncedAssets = [];
_PoolModules = [];
_MainPool = [];
_SyncedGroups = [];
_SyncedEmpties = [];
_civVeh = [];
_civMen = [];
_civFact = [];

{
    switch (typeOf _x) do {

        case "DNBT_SpawnForces_Module": {_PoolModules pushBack _x};
        case "DNBT_RespawnForces_Module": {_PoolModules pushBack _x};
        //case "DNBT_Reiforcements_Module": {_PoolModules pushBack _x};
        //case "DNBT_AirReinfA_Module": {_PoolModules pushBack _x};
        //case "DNBT_Site_Module": {_PoolModules pushBack _x};
        //case "DNBT_ALICE2_Module": {_PoolModules pushBack _x};
        default {_SyncedAssets pushBack _x; _x enableSimulationGlobal false; _x allowDamage false;};

        };

} foreach (synchronizedObjects _logic);

_ArrVar = _logic getvariable ["_ArrVar",""];

{

    if not ((crew _x) isEqualTo []) then {_SyncedGroups pushBackUnique (group _x)} else {_SyncedEmpties pushBackUnique _x};

} foreach _SyncedAssets;

{
    _GUnits = [];
    _Vehicles = [];

    // Detect if the user set a custom group type variable on any unit in this group
    private _grpType = "Default";
    {
        private _checkType = _x getVariable ["DNBT_GroupType", ""];
        if (_checkType != "") exitWith { _grpType = _checkType; };
    } 
    forEach (units _x);

    {
        if ((vehicle _x) == _x) then {_civMen pushBack (typeOf _x); _civFact pushBackUnique (faction _x); _GUnits pushBack [(typeOf _x),getUnitLoadout _x];} else {_Vehicles pushBackUnique (vehicle _x)};

    } foreach (units _x);

    {
        _crewGear = [];
        _crewClasses = [];
        _pylons = [];
        {_crewGear pushBack (getUnitLoadout _x)} foreach (crew _x);
        {_crewClasses pushBack (typeOf _x)} foreach (crew _x);
        _pylons = getPylonMagazines _x;

        _civFact pushBackUnique (faction _x);
        _civVeh pushBack (typeOf _x);
        _GUnits pushBack [(typeOf _x),_crewGear,_crewClasses,_pylons];

    } foreach _Vehicles;

    // append the group type metadata as a special entry at the end of the group array
    _MainPool pushBack [_GUnits, _grpType];

    {deleteVehicle _x} foreach (units _x);
    {deleteVehicle _x} foreach _Vehicles;
    deleteGroup _x;

} foreach _SyncedGroups;

{
    _pylons = [];
    _pylons = getPylonMagazines _x;

    _civFact pushBackUnique (faction _x);
    _civVeh pushBack (typeOf _x);
    
    // for individual empty vehicles, check if it had a type tag, otherwise default
    private _checkType = _x getVariable ["DNBT_GroupType", "Default"];
    _MainPool pushBack [[[(typeOf _x),[],[],_pylons]], _checkType];
    deleteVehicle _x;
    
} foreach _SyncedEmpties;


{
    _x setVariable ["_Pool",str _MainPool];

    if ((typeOf _x) == "NR6_AirReinfA_Module") then {

        _ModPool = [];

        {
            {_ModPool pushBack _x} foreach _x
        } foreach _MainPool;

        _x setVariable ["_Pool",str _ModPool];

    };
    /*
    if ((typeOf _x) == "NR6_ALICE2_Module") then {

        _x setVariable ["townsFaction",str _civFact];
        _x setVariable ["manClasses",str _civMen];
        _x setVariable ["vehClasses",str _civVeh];

    };
    */
} foreach _PoolModules;

if not (_ArrVar isEqualTo "") then {call compile (_ArrVar + " = " + (str _MainPool))};
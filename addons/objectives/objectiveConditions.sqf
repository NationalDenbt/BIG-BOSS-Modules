params ["_trg", "_list"];

private _logic = _trg getVariable ["DNBT_objModule", objNull];
if (isNull _logic) exitWith { false };
if !(_logic getVariable ["DNBT_obj_active", false]) exitWith { false };

private _currentOwner = _logic getVariable ["DNBT_obj_control", civilian];

private _westCount = { side _x == west && alive _x } count _list;
private _eastCount = { side _x == east && alive _x } count _list;
private _indCount  = { side _x == independent && alive _x } count _list;

private _presentSides = [];
if (_westCount > 0) then { _presentSides pushBack west; };
if (_eastCount > 0) then { _presentSides pushBack east; };
if (_indCount > 0)  then { _presentSides pushBack independent; };

(count _presentSides == 1) && { (_presentSides select 0) != _currentOwner }
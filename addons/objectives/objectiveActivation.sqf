params ["_trg", "_list"];

private _logic = _trg getVariable ["DNBT_objModule", objNull];
if (isNull _logic) exitWith {};
if !(_logic getVariable ["DNBT_obj_active", false]) exitWith {};
if (_logic getVariable ["DNBT_isCapturing", false]) exitWith {};

private _pos = _trg getVariable ["DNBT_objPos", [0,0,0]];
private _flagMap = _logic getVariable ["DNBT_CommanderFlags", []];
private _validSides = _flagMap apply { _x select 0 };

private _presentUnits = _list select { alive _x && { (side _x) in _validSides } };
private _presentSides = [];

{
    _presentSides pushBackUnique (side _x);
} forEach _presentUnits;

private _flagPole = _logic getVariable ["DNBT_obj_flagpole", objNull];

if (count _presentSides == 1) then {
    private _capturingSide = _presentSides select 0;
    private _currentOwner = _logic getVariable ["DNBT_obj_control", civilian];

    if (_capturingSide != _currentOwner) then {

        _logic setVariable ["DNBT_isCapturing", true, true];

        private _globalSettings = missionNamespace getVariable ["DNBT_Objective_GlobalSettings", []];
        private _captureTime = if (count _globalSettings > 8) then { _globalSettings select 8 } else { 60 };

        [_trg, _logic, _flagPole, _flagMap, _capturingSide, _pos, _captureTime] spawn {
            params ["_trgObj", "_logicObj", "_pole", "_map", "_cappingSide", "_objectivePos", "_captureDuration"];

            private _elapsed = 0;
            private _interrupted = false;

            if (!isNull _pole) then {
                _pole animateSource ["Flag_source", 0];
            };

            while { _elapsed < _captureDuration } do {
                sleep 1;
                _elapsed = _elapsed + 1;

                // Abort immediately if objective was deactivated by a frontline shift
                if !(_logicObj getVariable ["DNBT_obj_active", false]) exitWith {
                    _interrupted = true;
                };

                private _checkList = list _trgObj;
                private _checkSides = [];

                {
                    if (alive _x && { (side _x) in (_map apply { _x select 0 }) }) then {
                        _checkSides pushBackUnique (side _x);
                    };
                } forEach _checkList;

                if (count _checkSides != 1 || { (_checkSides select 0) != _cappingSide }) exitWith {
                    _interrupted = true;
                };
            };

            if (!_interrupted) then {
                // CAPTURE SUCCESS: Update owner and reset hold turn counter
                _logicObj setVariable ["DNBT_obj_control", _cappingSide, true];
                _logicObj setVariable ["DNBT_obj_holdTurns", 0, true];
                _logicObj setVariable ["DNBT_obj_securedSide", civilian, true];
                _logicObj setVariable ["DNBT_obj_lastTurnOwner", civilian, true];

                private _mrk = _logicObj getVariable ["DNBT_obj_marker", ""];
                if (_mrk != "") then {
                    _mrk setMarkerColor ([_cappingSide, true] call BIS_fnc_sideColor);
                };

                if (!isNull _pole) then {
                    private _flagTexture = "";
                    {
                        if ((_x select 0) == _cappingSide) exitWith { _flagTexture = _x select 1; };
                    } forEach _map;

                    if (_flagTexture != "" && _cappingSide != civilian) then {
                        _pole setFlagTexture _flagTexture;
                    } else {
                        _pole setFlagTexture "";
                    };

                    sleep 0.5;
                    _pole animateSource ["Flag_source", 1];
                };

                private _objs = missionNamespace getVariable ["DNBT_ObjectivePoints", []];
                private _idx = _objs findIf { (_x select 1) distance2D _objectivePos < 1 };
                if (_idx != -1) then {
                    (_objs select _idx) set [0, _cappingSide];
                    missionNamespace setVariable ["DNBT_ObjectivePoints", _objs, true];
                };

                systemChat format ["[AOR] Objective at grid %1 captured by %2!", mapGridPosition _objectivePos, _cappingSide];
            } else {
                if (!isNull _pole) then {
                    _pole animateSource ["Flag_source", 1, true];
                };
            };

            _logicObj setVariable ["DNBT_isCapturing", false, true];
        };
    };
};
params ["_globalSettings", "_commanderSides"];

private _graph = missionNamespace getVariable ["DNBT_ObjectiveGraph", []];
if (_graph isEqualTo []) exitWith { false };

private _coreRadius     = _globalSettings select 0;
private _engageRadius   = (_coreRadius * 4) max 400;
private _debug          = _globalSettings select 7;
private _requiredTurns  = _globalSettings select 9;
private _activationMode = _globalSettings select 10; // "ANY" or "ALL"

private _c1Side = _commanderSides select 0;
private _c2Side = _commanderSides select 1;

// Build list of sides restricted to Defend Only
private _cmdInfo = missionNamespace getVariable ["DNBT_CommanderInfo", [[], []]];
private _defendOnlySides = [];
if ((_cmdInfo select 0) param [3, false]) then { _defendOnlySides pushBack _c1Side; };
if ((_cmdInfo select 1) param [3, false]) then { _defendOnlySides pushBack _c2Side; };

private _frontlineChanged  = false;
private _nodesToDeactivate = [];
private _nodesToActivate   = [];

// Helper: checks cached graph state to see if a node is held/secured by a specific side
private _DNBT_fnc_isNodeHeldBySide = {
    params ["_nodeIdx", "_targetSide", "_graphArr", "_reqTurns"];
    private _node      = _graphArr select _nodeIdx;
    private _currOwner = _node select 2;
    private _turns     = _node select 11;
    private _securedBy = _node select 12;

    (_currOwner == _targetSide) && { (_securedBy == _targetSide) || (_turns >= _reqTurns) }
};

// Helper: returns all node indices reachable from _anchorIndices without crossing _blockingSide
private _DNBT_fnc_getReachableNodes = {
    params ["_anchorIndices", "_blockingSide", "_graphArr"];
    private _visited = [];
    private _queue   = [];

    {
        if (((_graphArr select _x) select 2) != _blockingSide) then {
            _visited pushBackUnique _x;
            _queue pushBack _x;
        };
    } forEach _anchorIndices;

    while { count _queue > 0 } do {
        private _curr = _queue deleteAt 0;
        {
            if (!(_x in _visited) && { ((_graphArr select _x) select 2) != _blockingSide }) then {
                _visited pushBackUnique _x;
                _queue pushBack _x;
            };
        } forEach ((_graphArr select _curr) select 5);
    };

    _visited
};

// Helper: immediately flips an encircled/cut-off node to _capturingSide and deactivates it
private _DNBT_fnc_captureCutOffNode = {
    params ["_node", "_capturingSide", "_debugMode"];
    private _logic    = _node select 1;
    private _flagMap  = _logic getVariable ["DNBT_CommanderFlags", []];
    private _flagPole = _logic getVariable ["DNBT_obj_flagpole", objNull];
    private _mrk      = _logic getVariable ["DNBT_obj_marker", ""];

    _logic setVariable ["DNBT_obj_control", _capturingSide, true];
    _logic setVariable ["DNBT_obj_holdTurns", 0];
    _logic setVariable ["DNBT_obj_securedSide", _capturingSide];
    _logic setVariable ["DNBT_obj_lastTurnOwner", civilian];
    _logic setVariable ["DNBT_obj_awaitingAssault", false, true];
    _logic setVariable ["DNBT_isCapturing", false, true];

    _node set [2, _capturingSide];
    _node set [11, 0];
    _node set [12, _capturingSide];

    if (!isNull _flagPole) then {
        private _flagTexture = "";
        {
            if ((_x select 0) == _capturingSide) exitWith { _flagTexture = _x select 1; };
        } forEach _flagMap;

        _flagPole setFlagTexture _flagTexture;
        _flagPole animateSource ["Flag_source", 1, true];
    };

    if (_mrk != "") then {
        _mrk setMarkerColor ([_capturingSide, true] call BIS_fnc_sideColor);
        if (_debugMode in [1, 2, 4]) then {
            _mrk setMarkerAlpha 0.35;
            _mrk setMarkerBrush "Border";
        };
    };
};

// ==================== 1. UPDATE HOLD COUNTERS ON ACTIVE OBJECTIVES ====================

{
    if (_x select 10) then {
        private _logic         = _x select 1;
        private _prevTurnOwner = _x select 2;
        private _objPos        = _x select 3;
        private _currOwner     = _logic getVariable ["DNBT_obj_control", civilian];
        private _holdTurns     = _logic getVariable ["DNBT_obj_holdTurns", 0];

        if (_currOwner in [_c1Side, _c2Side]) then {
            // Defend-only commanders can hold/retake active objectives, but never accumulate deep-capture hold turns
            if (_currOwner in _defendOnlySides) then {
                _logic setVariable ["DNBT_obj_awaitingAssault", false, true];
                _holdTurns = 0;
            } else {
                if (_currOwner == _prevTurnOwner) then {
                    private _awaitingAssault = _logic getVariable ["DNBT_obj_awaitingAssault", false];

                    if (_awaitingAssault) then {
                        private _attackerSide = if (_currOwner == _c1Side) then { _c2Side } else { _c1Side };
                        private _nearbyEntities = _objPos nearEntities [["Man", "LandVehicle"], _engageRadius];
                        private _attackerArrived = (_nearbyEntities findIf {
                            alive _x &&
                            { side (group _x) == _attackerSide }
                        }) != -1;

                        if (_attackerArrived) then {
                            _awaitingAssault = false;
                            _logic setVariable ["DNBT_obj_awaitingAssault", false, true];
                        };
                    };

                    if (!_awaitingAssault) then {
                        _holdTurns = _holdTurns + 1;
                    } else {
                        _holdTurns = 0;
                    };
                } else {
                    _logic setVariable ["DNBT_obj_awaitingAssault", false, true];
                    _holdTurns = 1;
                };
            };
        } else {
            _logic setVariable ["DNBT_obj_awaitingAssault", false, true];
            _holdTurns = 0;
        };

        _logic setVariable ["DNBT_obj_holdTurns", _holdTurns];
        _x set [2, _currOwner];
        _x set [11, _holdTurns];
    };
} forEach _graph;

// ==================== 1B. COLLAPSE CUT-OFF / ENCIRCLED NODES ====================

private _c1Anchors = [];
private _c2Anchors = [];
{
    if (_x select 8) then { _c1Anchors pushBack (_x select 0); };
    if (_x select 9) then { _c2Anchors pushBack (_x select 0); };
} forEach _graph;

private _reachableByC1 = [_c1Anchors, _c2Side, _graph] call _DNBT_fnc_getReachableNodes;
private _reachableByC2 = [_c2Anchors, _c1Side, _graph] call _DNBT_fnc_getReachableNodes;
private _cutOffAdvancingNodes = [];

{
    private _idx       = _x select 0;
    private _currOwner = _x select 2;
    private _wasActive = _x select 10;

    // Cut off from Commander 2's anchors by Commander 1
    if (!(_idx in _reachableByC2) && { (_currOwner == _c2Side) || { _currOwner == civilian && (_idx in _reachableByC1) } }) then {
        [_x, _c1Side, _debug] call _DNBT_fnc_captureCutOffNode;
        _frontlineChanged = true;
        if (_wasActive) then {
            _nodesToDeactivate pushBackUnique _idx;
            if !(_c1Side in _defendOnlySides) then {
                _cutOffAdvancingNodes pushBack [_idx, _c1Side];
            };
        };
    } else {
        // Cut off from Commander 1's anchors by Commander 2
        if (!(_idx in _reachableByC1) && { (_currOwner == _c1Side) || { _currOwner == civilian && (_idx in _reachableByC2) } }) then {
            [_x, _c2Side, _debug] call _DNBT_fnc_captureCutOffNode;
            _frontlineChanged = true;
            if (_wasActive) then {
                _nodesToDeactivate pushBackUnique _idx;
                if !(_c2Side in _defendOnlySides) then {
                    _cutOffAdvancingNodes pushBack [_idx, _c2Side];
                };
            };
        };
    };
} forEach _graph;

// ==================== 2. EVALUATE FRONTLINE ADVANCEMENT ====================

// 2A. Advance frontline past active nodes captured via encirclement in Section 1B
private _visitedCutOff = [];
while { count _cutOffAdvancingNodes > 0 } do {
    private _entry         = _cutOffAdvancingNodes deleteAt 0;
    private _currIdx       = _entry select 0;
    private _capturingSide = _entry select 1;
    _visitedCutOff pushBackUnique _currIdx;

    private _currNode         = _graph select _currIdx;
    private _forwardNeighbors = if (_capturingSide == _c1Side) then { _currNode select 6 } else { _currNode select 7 };

    {
        private _targetIdx  = _x;
        private _targetNode = _graph select _targetIdx;

        // Skip nodes that are already active so existing hold timers aren't reset
        if (!(_targetNode select 10) && { !(_targetIdx in _visitedCutOff) }) then {
            private _prereqNeighbors = if (_capturingSide == _c1Side) then { _targetNode select 7 } else { _targetNode select 6 };

            private _canUnlock = if (_activationMode == "ALL") then {
                ({ !([_x, _capturingSide, _graph, _requiredTurns] call _DNBT_fnc_isNodeHeldBySide) } count _prereqNeighbors) == 0
            } else {
                true
            };

            if (_canUnlock) then {
                private _targetForward = if (_capturingSide == _c1Side) then { _targetNode select 6 } else { _targetNode select 7 };

                // Only leapfrog past an encircled node if at least one forward node is already active or unlockable
                private _hasViableStepBeyond = (_targetForward findIf {
                    private _fwdIdx  = _x;
                    private _fwdNode = _graph select _fwdIdx;
                    (_fwdNode select 10) || {
                        !(_fwdIdx in _visitedCutOff) && {
                            private _fwdPrereqs = if (_capturingSide == _c1Side) then { _fwdNode select 7 } else { _fwdNode select 6 };
                            (_activationMode != "ALL") || {
                                ({ !([_x, _capturingSide, _graph, _requiredTurns] call _DNBT_fnc_isNodeHeldBySide) } count _fwdPrereqs) == 0
                            }
                        }
                    }
                }) != -1;

                if (((_targetNode select 12) == _capturingSide) && { _hasViableStepBeyond }) then {
                    _cutOffAdvancingNodes pushBack [_targetIdx, _capturingSide];
                } else {
                    _nodesToActivate pushBackUnique _targetIdx;
                };
            };
        };
    } forEach _forwardNeighbors;
};

// 2B. Standard hold-turn frontline advancement
{
    private _idx       = _x select 0;
    private _logic     = _x select 1;
    private _currOwner = _x select 2;
    private _isActive  = _x select 10;
    private _holdTurns = _x select 11;

    if (_isActive && { !(_idx in _nodesToDeactivate) } && { !(_currOwner in _defendOnlySides) } && { _holdTurns >= _requiredTurns } && { _currOwner in [_c1Side, _c2Side] }) then {
        _logic setVariable ["DNBT_obj_securedSide", _currOwner];
        _x set [12, _currOwner];

        private _forwardNeighbors = if (_currOwner == _c1Side) then { _x select 6 } else { _x select 7 };

        if !(_forwardNeighbors isEqualTo []) then {
            _nodesToDeactivate pushBackUnique _idx;

            {
                private _targetIdx  = _x;
                private _targetNode = _graph select _targetIdx;

                if !(_targetNode select 10) then {
                    private _prereqNeighbors = if (_currOwner == _c1Side) then { _targetNode select 7 } else { _targetNode select 6 };

                    private _canUnlock = if (_activationMode == "ALL") then {
                        ({ !([_x, _currOwner, _graph, _requiredTurns] call _DNBT_fnc_isNodeHeldBySide) } count _prereqNeighbors) == 0
                    } else {
                        true
                    };

                    if (_canUnlock) then {
                        _nodesToActivate pushBackUnique _targetIdx;
                    };
                };
            } forEach _forwardNeighbors;
        };
    };
} forEach _graph;

// Remove any node from deactivation if another path simultaneously activated it
_nodesToDeactivate = _nodesToDeactivate - _nodesToActivate;

// ==================== 3. APPLY STATE TRANSITIONS & REBUILD ACTIVE LIST ====================

if (!(_nodesToDeactivate isEqualTo []) || !(_nodesToActivate isEqualTo [])) then {
    _frontlineChanged = true;

    {
        private _node  = _graph select _x;
        private _logic = _node select 1;
        private _trg   = _logic getVariable ["DNBT_obj_trigger", objNull];
        private _mrk   = _logic getVariable ["DNBT_obj_marker", ""];

        _logic setVariable ["DNBT_obj_active", false, true];
        _logic setVariable ["DNBT_obj_awaitingAssault", false, true];
        _logic setVariable ["DNBT_isCapturing", false, true];

        _node set [10, false];

        if (!isNull _trg) then { _trg enableSimulation false; };
        if (_mrk != "" && { _debug in [1, 2, 4] }) then {
            _mrk setMarkerAlpha 0.35;
            _mrk setMarkerBrush "Border";
        };
    } forEach _nodesToDeactivate;

    {
        private _node         = _graph select _x;
        private _logic        = _node select 1;
        private _trg          = _logic getVariable ["DNBT_obj_trigger", objNull];
        private _mrk          = _logic getVariable ["DNBT_obj_marker", ""];
        private _currOwner    = _logic getVariable ["DNBT_obj_control", civilian];
        private _needsAssault = (_currOwner in [_c1Side, _c2Side]) && { !(_currOwner in _defendOnlySides) };

        _logic setVariable ["DNBT_obj_active", true, true];
        _logic setVariable ["DNBT_obj_holdTurns", 0];
        _logic setVariable ["DNBT_obj_securedSide", civilian];
        _logic setVariable ["DNBT_obj_awaitingAssault", _needsAssault, true];

        _node set [10, true];
        _node set [11, 0];
        _node set [12, civilian];

        if (!isNil "DNBT_fnc_triggerObjectiveSpawns") then {
            [_logic] call DNBT_fnc_triggerObjectiveSpawns;
        };

        if (!isNull _trg) then { _trg enableSimulation true; };
        if (_mrk != "" && { _debug in [1, 2, 4] }) then {
            _mrk setMarkerAlpha 1;
            _mrk setMarkerBrush "Solid";
        };
    } forEach _nodesToActivate;
};

// Rebuild DNBT_ObjectivePoints from cached graph state
private _activeObjectivePoints = [];
{
    if (_x select 10) then {
        _activeObjectivePoints pushBack [_x select 2, _x select 3, _x select 4, _x select 0];
    };
} forEach _graph;

missionNamespace setVariable ["DNBT_ObjectivePoints", _activeObjectivePoints, true];

_frontlineChanged
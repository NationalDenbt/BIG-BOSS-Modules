if (!isServer) exitWith {};

[] spawn {
    private _allPlaced = entities "DNBT_ModuleObjective";
    if (_allPlaced isEqualTo []) exitWith {
        missionNamespace setVariable ["DNBT_ObjectiveGraph", [], true];
        missionNamespace setVariable ["DNBT_ObjectivePoints", [], true];
    };

    waitUntil {
        sleep 0.1;
        !isNil { missionNamespace getVariable "DNBT_Objective_GlobalSettings" } &&
        { count (missionNamespace getVariable ["DNBT_ObjectiveModules", []]) >= count _allPlaced }
    };

    private _modules = missionNamespace getVariable ["DNBT_ObjectiveModules", []];
    private _nodeCount = count _modules;
    private _globalSettings = missionNamespace getVariable "DNBT_Objective_GlobalSettings";
    private _debug = _globalSettings select 7;

    private _c1Module = (entities "DNBT_ModuleCommander1") select 0;
    private _c2Module = (entities "DNBT_ModuleCommander2") select 0;
    private _c1Side = call compile (_c1Module getVariable ["_side", "west"]);
    private _c2Side = call compile (_c2Module getVariable ["_side", "east"]);

    // Helper: builds symmetric adjacency list and anchor indices for a given module array
    private _fnc_buildAdjacencyAndAnchors = {
        params ["_modList", "_cmd1", "_cmd2"];
        private _count = count _modList;
        private _adjacency = [];
        for "_i" from 0 to (_count - 1) do { _adjacency pushBack []; };

        private _anchors1 = [];
        private _anchors2 = [];

        {
            private _idx = _forEachIndex;
            private _logic = _x;

            if (_logic getVariable ["DNBT_obj_isC1Anchor", false]) then { _anchors1 pushBackUnique _idx; };
            if (_logic getVariable ["DNBT_obj_isC2Anchor", false]) then { _anchors2 pushBackUnique _idx; };

            {
                if (typeOf _x == "DNBT_ModuleObjective") then {
                    private _nIdx = _modList find _x;
                    if (_nIdx != -1 && _nIdx != _idx) then {
                        (_adjacency select _idx) pushBackUnique _nIdx;
                        (_adjacency select _nIdx) pushBackUnique _idx;
                    };
                };
            } forEach (synchronizedObjects _logic);
        } forEach _modList;

        // Fallback: if user did not sync anchors to commanders, pick closest node to each commander
        if (_anchors1 isEqualTo [] && { _count > 0 }) then {
            private _bestIdx = 0;
            private _bestDist = 1e12;
            {
                private _d = (getPosATL _x) distance2D (getPosATL _cmd1);
                if (_d < _bestDist) then { _bestDist = _d; _bestIdx = _forEachIndex; };
            } forEach _modList;
            _anchors1 pushBack _bestIdx;
        };

        if (_anchors2 isEqualTo [] && { _count > 0 }) then {
            private _bestIdx = 0;
            private _bestDist = 1e12;
            {
                private _d = (getPosATL _x) distance2D (getPosATL _cmd2);
                if (_d < _bestDist) then { _bestDist = _d; _bestIdx = _forEachIndex; };
            } forEach _modList;
            _anchors2 pushBack _bestIdx;
        };

        [_adjacency, _anchors1, _anchors2]
    };

    // Helper: BFS hop distances from anchor nodes
    private _fnc_bfsDistances = {
        params ["_starts", "_adjacency", "_total"];
        private _dists = [];
        for "_i" from 0 to (_total - 1) do { _dists pushBack 9999; };

        private _queue = [];
        {
            _dists set [_x, 0];
            _queue pushBack _x;
        } forEach _starts;

        while { count _queue > 0 } do {
            private _curr = _queue deleteAt 0;
            private _currD = _dists select _curr;
            {
                if ((_dists select _x) > (_currD + 1)) then {
                    _dists set [_x, _currD + 1];
                    _queue pushBack _x;
                };
            } forEach (_adjacency select _curr);
        };
        _dists
    };

    // ==================== 1. INITIAL ADJACENCY & REACHABILITY PRUNING ====================

    private _initGraphData = [_modules, _c1Module, _c2Module] call _fnc_buildAdjacencyAndAnchors;
    private _adj = _initGraphData select 0;
    private _c1Anchors = _initGraphData select 1;
    private _c2Anchors = _initGraphData select 2;

    private _distC1 = [_c1Anchors, _adj, _nodeCount] call _fnc_bfsDistances;
    private _distC2 = [_c2Anchors, _adj, _nodeCount] call _fnc_bfsDistances;

    // Delete any objective node that lacks a valid path to BOTH Commander 1 and Commander 2
    private _validModules = [];
    {
        private _d1 = _distC1 select _forEachIndex;
        private _d2 = _distC2 select _forEachIndex;

        if (_d1 < 9999 && { _d2 < 9999 }) then {
            _validModules pushBack _x;
        } else {
            private _pole = _x getVariable ["DNBT_obj_flagpole", objNull];
            private _trg  = _x getVariable ["DNBT_obj_trigger", objNull];
            private _mrk  = _x getVariable ["DNBT_obj_marker", ""];
            private _pos  = _x getVariable ["DNBT_obj_pos", [0, 0, 0]];

            if (!isNull _pole) then { deleteVehicle _pole; };
            if (!isNull _trg) then { deleteVehicle _trg; };
            if (_mrk != "") then { deleteMarker _mrk; };

            diag_log format ["[DNBT Objective] Deleted disconnected objective at %1 (no path to both commanders).", _pos];
            deleteVehicle _x;
        };
    } forEach _modules;

    // If all objectives were disconnected and deleted, exit cleanly with empty graph
    if (_validModules isEqualTo []) exitWith {
        missionNamespace setVariable ["DNBT_ObjectiveModules", [], true];
        missionNamespace setVariable ["DNBT_ObjectiveGraph", [], true];
        missionNamespace setVariable ["DNBT_ObjectivePoints", [], true];
    };

    // Re-index adjacency and distances if any disconnected nodes were pruned
    if (count _validModules != _nodeCount) then {
        _modules = _validModules;
        _nodeCount = count _modules;
        missionNamespace setVariable ["DNBT_ObjectiveModules", _modules, true];

        private _cleanGraphData = [_modules, _c1Module, _c2Module] call _fnc_buildAdjacencyAndAnchors;
        _adj = _cleanGraphData select 0;
        _c1Anchors = _cleanGraphData select 1;
        _c2Anchors = _cleanGraphData select 2;

        _distC1 = [_c1Anchors, _adj, _nodeCount] call _fnc_bfsDistances;
        _distC2 = [_c2Anchors, _adj, _nodeCount] call _fnc_bfsDistances;
    };

    // Snapshot initial editor-assigned sides before graph resolution modifies ownership
    private _initialSides = _modules apply { _x getVariable ["DNBT_obj_initialSide", civilian] };

    // ==================== 2. TOPOLOGICAL POTENTIAL & NEIGHBOR DIRECTION ====================

    // Topological potential: negative near Commander 1, positive near Commander 2
    private _potential = [];
    for "_i" from 0 to (_nodeCount - 1) do {
        _potential pushBack ((_distC1 select _i) - (_distC2 select _i));
    };

    // Partition neighbors into C2-ward (downstream for C1) and C1-ward (downstream for C2)
    private _c2WardNeighbors = [];
    private _c1WardNeighbors = [];

    for "_i" from 0 to (_nodeCount - 1) do {
        private _pCurr = _potential select _i;
        private _toC2 = [];
        private _toC1 = [];

        {
            private _pNext = _potential select _x;
            if (_pNext > _pCurr) then {
                _toC2 pushBack _x;
            } else {
                if (_pNext < _pCurr) then {
                    _toC1 pushBack _x;
                } else {
                    private _dCurr = ((_modules select _i) getVariable "DNBT_obj_pos") distance2D (getPosATL _c2Module);
                    private _dNext = ((_modules select _x) getVariable "DNBT_obj_pos") distance2D (getPosATL _c2Module);
                    if (_dNext < _dCurr) then { _toC2 pushBack _x; } else { _toC1 pushBack _x; };
                };
            };
        } forEach (_adj select _i);

        _c2WardNeighbors pushBack _toC2;
        _c1WardNeighbors pushBack _toC1;
    };

    // ==================== 2B. SANITIZE IMPOSSIBLE INITIAL OWNERSHIP ====================

    // Returns all node indices owned by _targetSide that have a continuous owned path to _anchors
    private _fnc_getReachableOwned = {
        params ["_anchors", "_targetSide", "_sidesArr", "_adjacency"];
        private _visited = [];
        private _queue = [];

        {
            if ((_sidesArr select _x) == _targetSide) then {
                _visited pushBackUnique _x;
                _queue pushBack _x;
            };
        } forEach _anchors;

        while { count _queue > 0 } do {
            private _curr = _queue deleteAt 0;
            {
                if (!(_x in _visited) && { (_sidesArr select _x) == _targetSide }) then {
                    _visited pushBack _x;
                    _queue pushBack _x;
                };
            } forEach (_adjacency select _curr);
        };

        _visited
    };

    // Returns the nearest commander side using hop distance, tie-breaking with 2D distance
    private _fnc_getNearestCommander = {
        params ["_nodeIdx"];
        private _d1 = _distC1 select _nodeIdx;
        private _d2 = _distC2 select _nodeIdx;

        if (_d1 < _d2) exitWith { _c1Side };
        if (_d2 < _d1) exitWith { _c2Side };

        private _nodePos = (_modules select _nodeIdx) getVariable "DNBT_obj_pos";
        private _euclid1 = _nodePos distance2D (getPosATL _c1Module);
        private _euclid2 = _nodePos distance2D (getPosATL _c2Module);

        if (_euclid1 <= _euclid2) then { _c1Side } else { _c2Side }
    };

    private _sanitized = true;
    private _maxPasses = (_nodeCount * 2) + 2;
    private _pass = 0;

    while { _sanitized && { _pass < _maxPasses } } do {
        _sanitized = false;
        _pass = _pass + 1;

        private _reachableC1 = [_c1Anchors, _c1Side, _initialSides, _adj] call _fnc_getReachableOwned;
        private _reachableC2 = [_c2Anchors, _c2Side, _initialSides, _adj] call _fnc_getReachableOwned;

        for "_i" from 0 to (_nodeCount - 1) do {
            private _currSide = _initialSides select _i;

            // Check for isolated / encircled Commander 1 territory
            if (_currSide == _c1Side && { !(_i in _reachableC1) }) exitWith {
                private _nearest = [_i] call _fnc_getNearestCommander;
                if (_nearest != _c1Side) then {
                    _initialSides set [_i, _nearest];
                    (_modules select _i) setVariable ["DNBT_obj_initialSide", _nearest, true];
                    diag_log format ["[DNBT Objective] Corrected isolated objective %1 from %2 to nearest commander %3.", _i, _currSide, _nearest];
                } else {
                    // Nearest commander is C1, meaning a neutral gap exists behind node _i
                    private _upstream = _c1WardNeighbors select _i;
                    private _bridged = false;
                    {
                        if ((_initialSides select _x) == civilian) then {
                            _initialSides set [_x, _c1Side];
                            (_modules select _x) setVariable ["DNBT_obj_initialSide", _c1Side, true];
                            diag_log format ["[DNBT Objective] Filled neutral gap objective %1 with %2 to connect objective %3.", _x, _c1Side, _i];
                            _bridged = true;
                        };
                    } forEach _upstream;

                    if (!_bridged) then {
                        _initialSides set [_i, _c2Side];
                        (_modules select _i) setVariable ["DNBT_obj_initialSide", _c2Side, true];
                        diag_log format ["[DNBT Objective] Reassigned encircled objective %1 from %2 to %3.", _i, _currSide, _c2Side];
                    };
                };
                _sanitized = true;
            };

            // Check for isolated / encircled Commander 2 territory
            if (_currSide == _c2Side && { !(_i in _reachableC2) }) exitWith {
                private _nearest = [_i] call _fnc_getNearestCommander;
                if (_nearest != _c2Side) then {
                    _initialSides set [_i, _nearest];
                    (_modules select _i) setVariable ["DNBT_obj_initialSide", _nearest, true];
                    diag_log format ["[DNBT Objective] Corrected isolated objective %1 from %2 to nearest commander %3.", _i, _currSide, _nearest];
                } else {
                    // Nearest commander is C2, meaning a neutral gap exists behind node _i
                    private _upstream = _c2WardNeighbors select _i;
                    private _bridged = false;
                    {
                        if ((_initialSides select _x) == civilian) then {
                            _initialSides set [_x, _c2Side];
                            (_modules select _x) setVariable ["DNBT_obj_initialSide", _c2Side, true];
                            diag_log format ["[DNBT Objective] Filled neutral gap objective %1 with %2 to connect objective %3.", _x, _c2Side, _i];
                            _bridged = true;
                        };
                    } forEach _upstream;

                    if (!_bridged) then {
                        _initialSides set [_i, _c1Side];
                        (_modules select _i) setVariable ["DNBT_obj_initialSide", _c1Side, true];
                        diag_log format ["[DNBT Objective] Reassigned encircled objective %1 from %2 to %3.", _i, _currSide, _c1Side];
                    };
                };
                _sanitized = true;
            };
        };
    };

    // ==================== 3. ENUMERATE PATHS & DETERMINE FRONTLINE SPLIT ====================

    private _allPaths = [];
    private _fnc_findPaths = {
        params ["_curr", "_path", "_targets", "_nextMap", "_pathsOut"];
        if (_curr in _targets) exitWith {
            _pathsOut pushBack (+_path);
        };
        {
            if !(_x in _path) then {
                private _branch = +_path;
                _branch pushBack _x;
                [_x, _branch, _targets, _nextMap, _pathsOut] call _fnc_findPaths;
            };
        } forEach (_nextMap select _curr);
    };

    {
        [_x, [_x], _c2Anchors, _c2WardNeighbors, _allPaths] call _fnc_findPaths;
    } forEach _c1Anchors;

    // Fallback if graph is disconnected between C1 and C2
    if (_allPaths isEqualTo []) then {
        private _fallbackPath = [];
        for "_i" from 0 to (_nodeCount - 1) do { _fallbackPath pushBack _i; };
        _allPaths pushBack _fallbackPath;
    };

    private _initialActiveIndices = [];
    private _c1SideCandidates = [];
    private _c2SideCandidates = [];

    {
        private _path = _x;
        private _pLen = count _path;

        // Furthest objective along path held by Commander 1 (highest path slot)
        // Furthest objective along path held by Commander 2 (lowest path slot)
        private _furthestC1 = -1;
        private _furthestC2 = _pLen;

        {
            private _nodeInitSide = _initialSides select _x;
            if (_nodeInitSide == _c1Side) then {
                _furthestC1 = _forEachIndex;
            };
            if (_nodeInitSide == _c2Side && _furthestC2 == _pLen) then {
                _furthestC2 = _forEachIndex;
            };
        } forEach _path;

        private _midExact = (_furthestC1 + _furthestC2) / 2;
        private _chosenSlot = if ((_midExact % 1) != 0) then {
            selectRandom [floor _midExact, ceil _midExact]
        } else {
            _midExact
        };

        private _activeSlot = _chosenSlot max 0 min (_pLen - 1);
        private _activeNodeIdx = _path select _activeSlot;

        _initialActiveIndices pushBackUnique _activeNodeIdx;

        // Objectives on the C1 side of the active objective belong to Commander 1
        for "_s" from 0 to (_activeSlot - 1) do {
            _c1SideCandidates pushBackUnique (_path select _s);
        };

        // Objectives on the C2 side of the active objective belong to Commander 2
        for "_s" from (_activeSlot + 1) to (_pLen - 1) do {
            _c2SideCandidates pushBackUnique (_path select _s);
        };
    } forEach _allPaths;

    // ==================== 4. POPULATE MASTER GRAPH & SYNC VISUALS ====================

    private _graph = [];
    private _activeObjectivePoints = [];

    for "_i" from 0 to (_nodeCount - 1) do {
        private _logic = _modules select _i;
        private _initSide = _initialSides select _i;
        private _pos = _logic getVariable "DNBT_obj_pos";
        private _dir = _logic getVariable "DNBT_obj_dir";
        private _autoDir = _logic getVariable ["DNBT_obj_autoDir", true];
        private _isActive = _i in _initialActiveIndices;

        // Calculate auto direction along connected upstream (C1-ward) -> downstream (C2-ward) graph nodes
        if (_autoDir) then {
            private _upNodes = _c1WardNeighbors select _i;
            private _downNodes = _c2WardNeighbors select _i;

            private _upPos = _pos;
            if !(_upNodes isEqualTo []) then {
                private _sumX = 0;
                private _sumY = 0;
                {
                    private _nPos = (_modules select _x) getVariable "DNBT_obj_pos";
                    _sumX = _sumX + (_nPos select 0);
                    _sumY = _sumY + (_nPos select 1);
                } forEach _upNodes;
                _upPos = [_sumX / (count _upNodes), _sumY / (count _upNodes), 0];
            } else {
                _upPos = getPosATL _c1Module;
            };

            private _downPos = _pos;
            if !(_downNodes isEqualTo []) then {
                private _sumX = 0;
                private _sumY = 0;
                {
                    private _nPos = (_modules select _x) getVariable "DNBT_obj_pos";
                    _sumX = _sumX + (_nPos select 0);
                    _sumY = _sumY + (_nPos select 1);
                } forEach _downNodes;
                _downPos = [_sumX / (count _downNodes), _sumY / (count _downNodes), 0];
            } else {
                _downPos = getPosATL _c2Module;
            };

            if ((_upPos distance2D _downPos) > 0) then {
                _dir = _upPos getDir _downPos;
            };
        };

        // Determine final starting ownership
        private _finalSide = _initSide;
        if (!_isActive) then {
            private _inC1 = _i in _c1SideCandidates;
            private _inC2 = _i in _c2SideCandidates;

            if (_inC1 && !_inC2) then {
                _finalSide = _c1Side;
            } else {
                if (_inC2 && !_inC1) then {
                    _finalSide = _c2Side;
                } else {
                    if (_initSide in [_c1Side, _c2Side]) then {
                        _finalSide = _initSide;
                    } else {
                        _finalSide = if ((_potential select _i) <= 0) then { _c1Side } else { _c2Side };
                    };
                };
            };
        };

        // Mark non-active owned objectives behind the frontline as already secured
        private _securedSide = civilian;
        if (!_isActive && { _finalSide in [_c1Side, _c2Side] }) then {
            _securedSide = _finalSide;
        };

        _logic setVariable ["DNBT_obj_nodeIndex", _i, true];
        _logic setVariable ["DNBT_obj_control", _finalSide, true];
        _logic setVariable ["DNBT_obj_dir", _dir, true];
        _logic setVariable ["DNBT_obj_active", _isActive, true];
        _logic setVariable ["DNBT_obj_holdTurns", 0, true];
        _logic setVariable ["DNBT_obj_securedSide", _securedSide, true];

        // Update flagpole direction and texture to match resolved starting state
        private _flagMap = _logic getVariable ["DNBT_CommanderFlags", []];
        private _flagPole = _logic getVariable ["DNBT_obj_flagpole", objNull];
        if (!isNull _flagPole) then {
            _flagPole setDir _dir;

            private _flagTexture = "";
            {
                if ((_x select 0) == _finalSide) exitWith { _flagTexture = _x select 1; };
            } forEach _flagMap;

            if (_flagTexture != "" && _finalSide != civilian) then {
                _flagPole setFlagTexture _flagTexture;
            } else {
                _flagPole setFlagTexture "";
            };
        };

        // Enable/disable trigger and update marker color/style
        private _trg = _logic getVariable ["DNBT_obj_trigger", objNull];
        private _mrk = _logic getVariable ["DNBT_obj_marker", ""];

        if (_mrk != "" && {_debug in [1, 2, 4]}) then {
            private _mrkColor = "ColorGrey";
            if (_finalSide != civilian) then { _mrkColor = [_finalSide, true] call BIS_fnc_sideColor; };
            _mrk setMarkerColor _mrkColor;
            _mrk setMarkerAlpha (if (_isActive) then { 1 } else { 0.35 });
            _mrk setMarkerBrush (if (_isActive) then { "Solid" } else { "Border" });
        };

        if (_isActive) then {
            if (!isNull _trg) then { _trg enableSimulation true; };
            _activeObjectivePoints pushBack [_finalSide, _pos, _dir, _i];
        } else {
            if (!isNull _trg) then { _trg enableSimulation false; };
        };

        // Graph Node Schema:
        // [0: index, 1: logic, 2: side, 3: pos, 4: dir, 5: allNeighbors, 6: c2WardNeighbors, 7: c1WardNeighbors, 8: isC1Anchor, 9: isC2Anchor, 10: isActive, 11: holdTurns, 12: securedSide]
        _graph pushBack [
            _i,
            _logic,
            _finalSide,
            _pos,
            _dir,
            _adj select _i,
            _c2WardNeighbors select _i,
            _c1WardNeighbors select _i,
            _i in _c1Anchors,
            _i in _c2Anchors,
            _isActive,
            0,
            _securedSide
        ];
    };

    // Draw debug path lines between connected objectives and commander anchors
    if (_debug in [2, 4]) then {
        private _fnc_drawLinkLine = {
            params ["_mrkName", "_posA", "_posB"];
            private _dist = _posA distance2D _posB;
            if (_dist > 0) then {
                private _mid = [((_posA select 0) + (_posB select 0)) / 2, ((_posA select 1) + (_posB select 1)) / 2, 0];
                private _dir = _posA getDir _posB;

                private _lineMrk = createMarker [_mrkName, _mid];
                _lineMrk setMarkerShape "RECTANGLE";
                _lineMrk setMarkerSize [4, _dist / 2];
                _lineMrk setMarkerDir _dir;
                _lineMrk setMarkerColor "ColorCIV";
                _lineMrk setMarkerBrush "Solid";
                _lineMrk setMarkerAlpha 0.6;
            };
        };

        // Objective-to-objective links
        for "_i" from 0 to (_nodeCount - 1) do {
            private _posA = (_graph select _i) select 3;
            {
                if (_x > _i) then {
                    private _posB = (_graph select _x) select 3;
                    [format ["mrk_obj_link_%1_%2", _i, _x], _posA, _posB] call _fnc_drawLinkLine;
                };
            } forEach (_adj select _i);
        };

        // Commander 1 to anchor objective links
        private _c1Pos = getPosATL _c1Module;
        {
            private _anchorPos = (_graph select _x) select 3;
            [format ["mrk_cmd1_link_%1", _x], _c1Pos, _anchorPos] call _fnc_drawLinkLine;
        } forEach _c1Anchors;

        // Commander 2 to anchor objective links
        private _c2Pos = getPosATL _c2Module;
        {
            private _anchorPos = (_graph select _x) select 3;
            [format ["mrk_cmd2_link_%1", _x], _c2Pos, _anchorPos] call _fnc_drawLinkLine;
        } forEach _c2Anchors;
    };

    missionNamespace setVariable ["DNBT_ObjectiveGraph", _graph, true];
    missionNamespace setVariable ["DNBT_ObjectivePoints", _activeObjectivePoints, true];
};
// Finds the best unload point block using proximity to _deployPos and radial approach angle from _objPos
params ["_deployPos", "_unloadPoints", "_objPos", "_fuzzy"];

if (_unloadPoints isEqualTo []) exitWith { [] };

private _maxSearchDist = 2000;
private _alignWeight = 500; 	// Score bonus (in meters) for a +1.0 aligned approach vector
private _scoreTolerance = 200; // Candidates within this score margin of the best are chosen at random

private _objPos2D = [_objPos select 0, _objPos select 1, 0];
private _deployPos2D = [_deployPos select 0, _deployPos select 1, 0];
private _objToDeployDir = _objPos2D vectorFromTo _deployPos2D;

private _scoredRoutes = [];

{
	private _finalPos = _x select 0;
	private _finalPos2D = [_finalPos select 0, _finalPos select 1, 0];
	private _distToDeploy = _deployPos2D distance2D _finalPos2D;

	if (_distToDeploy <= _maxSearchDist) then {
		private _objToUnloadDir = _objPos2D vectorFromTo _finalPos2D;
		private _alignment = ((_objToDeployDir select 0) * (_objToUnloadDir select 0)) + ((_objToDeployDir select 1) * (_objToUnloadDir select 1));
		private _score = _distToDeploy - (_alignment * _alignWeight);

		_scoredRoutes pushBack [_score, _x];
	};
} forEach _unloadPoints;

private _chosenRoute = [];

if !(_scoredRoutes isEqualTo []) then {
	_scoredRoutes sort true;
	private _bestScore = (_scoredRoutes select 0) select 0;
	private _topCandidates = _scoredRoutes select { ((_x select 0) - _bestScore) <= _scoreTolerance };
	_chosenRoute = (selectRandom _topCandidates) select 1;
};

if (!(_chosenRoute isEqualTo []) && { _fuzzy }) then {
	// Shallow-copy so mutating index 0 does not permanently overwrite _unloadPoints
	_chosenRoute = +_chosenRoute;
	private _basePos = _chosenRoute select 0;
	private _safePos = [_basePos, 0, 50, 5, 0, 0.4, 0, [], [_basePos, _basePos]] call BIS_fnc_findSafePos;
	_chosenRoute set [0, [_safePos select 0, _safePos select 1, 0]];
};

_chosenRoute
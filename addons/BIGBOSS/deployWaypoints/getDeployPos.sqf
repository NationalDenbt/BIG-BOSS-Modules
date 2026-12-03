params ["_deploySquare", "_radius", "_typeIndex", "_vehicle"];

private _pos = _deploySquare select 0;
private _terrain = _deploySquare select 1;
private _road = _deploySquare select 3;
private _hilltop = _deploySquare select 4;

// Init final deployment pos to centre of square
private _waypointPos = _pos;

if (_vehicle) then
{
    if (_road && { !(_terrain == "EMPTY") }) then
    {
        // Find position on road
        private _nearestRoad = [_pos, (_radius + 50)] call BIS_fnc_nearestRoad;
        if !(isNull _nearestRoad) then
        {
            _waypointPos = getPos _nearestRoad;
        }
        else
        {
            _waypointPos = [_pos, 0, _radius, 8, 0, 0.4, 0, [], [_pos, _pos]] call BIS_fnc_findSafePos;
        };
    }
    else
    {
        // If no road, or empty square, find flat empty pos
        _waypointPos = [_pos, 0, _radius, 8, 0, 0.4, 0, [], [_pos, _pos]] call BIS_fnc_findSafePos;
    };
}
// Infantry
else
{
    private _expression = "";

    switch (_terrain) do
    {
        case "STRUCTURE": { _expression = "houses"; }; // Find structure for cover
        case "FOREST";
        case "DENSEFOREST": { _expression = "(forest * (1 - forest))"; }; // Find edge of forest
        default { _expression = "forest + trees + houses"; }; // For other terrain e.g. EMPTY find any cover
    };

    // Make sure no water locations
    _expression = _expression + " - (10 * sea)";

    // Special case: AA teams need high ground with clear sightlines
    if (_typeIndex == 2) then
    {
        _expression = "(hills * meadow) - (10 * sea)";
    };

    // Add weighting for highest point if hilltop
    if (_hilltop) then
    {
        _expression = _expression + " + (3 * hills)";
    };

    private _foundAmbush = false;

    // Special case: AT teams find concealed ambush point with line-of-sight to a nearby road
    if (_typeIndex == 1) then
    {
        private _nearestRoad = [_pos, (_radius + 50)] call BIS_fnc_nearestRoad;

        if !(isNull _nearestRoad) then
        {
            private _roadPos = getPos _nearestRoad;
            private _roadTargetASL = AGLToASL [_roadPos select 0, _roadPos select 1, 1.5];
            // Reinforce forest-edge peak (forest * (1 - forest)) instead of raw +forest so AT stays on the tree line
            private _ambushExpr = format ["(%1) + (2 * houses) + (1.5 * trees) + (2 * (forest * (1 - forest))) + (0.5 * hills)", _expression];

            // 15m sampling precision within 80m of the road
            private _bestPlaces = selectBestPlaces [_roadPos, 80, _ambushExpr, 15, 20];
            private _fallbackPos = [];

            // Prefer concealed off-road positions 20-80m from the road with clear terrain & object LOS
            {
                private _candidatePos = _x select 0;
                if (!(_candidatePos isEqualTo []) && { !isOnRoad _candidatePos } && { !surfaceIsWater _candidatePos }) then
                {
                    if (_fallbackPos isEqualTo []) then { _fallbackPos = _candidatePos; };

                    private _distToRoad = _candidatePos distance2D _roadPos;
                    private _candEyeASL = AGLToASL [_candidatePos select 0, _candidatePos select 1, 1.5];
                    // Step 1.5m toward the road so the AI's own cover tree/wall doesn't self-occlude
                    private _losStartASL = _candEyeASL vectorAdd ((_candEyeASL vectorFromTo _roadTargetASL) vectorMultiply 1.5);

                    if (
                        _distToRoad >= 20 &&
                        { !(terrainIntersectASL [_losStartASL, _roadTargetASL]) } &&
                        { !(lineIntersects [_losStartASL, _roadTargetASL]) }
                    ) exitWith
                    {
                        _waypointPos = _candidatePos;
                        _foundAmbush = true;
                    };
                };
            } forEach _bestPlaces;

            if (!_foundAmbush && { !(_fallbackPos isEqualTo []) }) then
            {
                _waypointPos = _fallbackPos;
                _foundAmbush = true;
            };
        };
    };

    // Standard cover selection if not an AT team or no road was within range
    if (!_foundAmbush) then
    {
        _waypointPos = _pos;
        private _bestPlaces = selectBestPlaces [_pos, _radius, _expression, 20, 5];
        {
            private _candidatePos = _x select 0;
            if (!(_candidatePos isEqualTo []) && { !surfaceIsWater _candidatePos }) exitWith
            {
                _waypointPos = _candidatePos;
            };
        } forEach _bestPlaces;
    };
};

_waypointPos;
params ["_objWeightIndexArray", "_forcesPool", "_allSquadInfo", "_baseCount", "_random", "_greedy", "_blacklist"];



// ==================== ZONE BLACKLIST INDEX ====================
//prevent squads redeploying to other side of objective

private _zoneBlacklistMatrix = 
[
    [],       // Zone 0 (Centre Objective)  -> No restrictions
    [],       // Zone 1 (Centre 1)          -> No restrictions
    [3, 6],   // Zone 2 (Flank L1)          -> Blacklists Flank R1 (3) and Flank R2 (6)
    [2, 5],   // Zone 3 (Flank R1)          -> Blacklists Flank L1 (2) and Flank L2 (5)
    [],       // Zone 4 (Centre 2)          -> No restrictions
    [3, 6],   // Zone 5 (Flank L2)          -> Blacklists Flank R1 (3) and Flank R2 (6)
    [2, 5]    // Zone 6 (Flank R2)          -> Blacklists Flank L1 (2) and Flank L2 (5)
];



// ==================== INIT ====================

private _inputForces = _forcesPool select 0;
private _virtualCombinedGroups = _forcesPool select 1;

private _basePower = _allSquadInfo select 0;
private _fullCount = count _basePower;

private _availablePower = [];
_availablePower resize [_fullCount, 0];

private _forcesCountPool = [];
_forcesCountPool resize [_fullCount, 0];

private _structureArray = [];
_structureArray resize [_fullCount, []];



// ==================== STAGE 1: READ INPUTS ====================

//total power and count of base type groups 
{
    //skip combined squads
    private _combinedSquad = _x getVariable "DNBT_InCombinedSquad";
    private _typeIndex = _x getVariable "DNBT_TypeIndex";

    if (!_combinedSquad) then
    {
        private _groupPower = _x getVariable "DNBT_SquadPower";

        _availablePower set [_typeIndex, ((_availablePower select _typeIndex) + _groupPower)];
        _forcesCountPool set [_typeIndex, ((_forcesCountPool select _typeIndex) + 1)];

        //build first half of structured array for output
        (_structureArray select _typeIndex) pushBack _x;
    };
}
forEach _inputForces;

//add virtual combined groups to arrays

//add virtual combined groups
{
    private _typeIndex = _x select 0;
    _availablePower set [_typeIndex, ((_availablePower select _typeIndex) + (_basePower select _typeIndex))];
    _forcesCountPool set [_typeIndex, ((_forcesCountPool select _typeIndex) + 1)];

    //build second half of structure array
    (_structureArray select _typeIndex) pushBack _x;
}
forEach _virtualCombinedGroups;

//zero if force not available to cancel weighting for unavailable squads, and more evenly distribute available squads
private _forceAvailability = _availablePower apply 
{
    if (_x > 0 ) then { 1; } else { 0; };
};

//assume even split
//TODO - Change distribution here to react to enemy etc (Could even change share per team type :thinking:)
//private _objectiveShare = 1 / (count _objWeightIndexArray);

//normalise terrain weights for each objective
private _normalArray = _objWeightIndexArray apply
{   
    _x = _x vectorMultiply _forceAvailability;

    // Apply random variance to each individual weight in the array to mix up the AI choices
    _x = _x apply 
    {
        private _variance = 1 + (random [0, (_random / 2), _random]);
        if (_x > 0) then {_x + _variance} else {_x};
    };

    private _total = 0;
    {_total = _total + _x} count _x;

    if (_total > 0) then 
    {
        private _multiplier = 1 / _total;
        _x apply { _x * _multiplier};
    } 
    else 
    {
        // Fallback: assign equal weight if total is zero
        _x apply { 1 / _fullCount};
    };
};



// ==================== STAGE 2: DISTRIBUTION PROCESSING ====================

//normalise accross objectives, multiply by available power and divide by power per squad (this also rotates array)
//result is array of distributed force for each objective.
private _deployArray = [];

//greedy = true: use greedy algorithm, false = use proportional algorithm
if (_greedy) then
{



    // ==================== GREEDY ALGORITHM ====================

    for "_i" from 0 to (_fullCount - 1) do
    {
        private _deployRow = [];
        private _scoringRow = [];
        private _totalAvailableSquads = _forcesCountPool select _i;

        // Initialize the deployment row for this unit type with zeros
        for "_j" from 0 to (count (_normalArray) - 1) do
        {
            _deployRow pushBack 0;
            
            // Extract the specific terrain/zone weight for this unit type
            private _zoneWeight = (_normalArray select _j) select _i;
            _scoringRow pushBack [_zoneWeight, _j]; 
        };

        // Sort zones by weight in descending order (highest weight first)
        _scoringRow sort false;

        // Greedily dump your force pool into the highest-weighted zones
        private _squadsLeft = _totalAvailableSquads;
        private _zoneIdxInScoring = 0;
        private _maxZones = count _scoringRow;

        while {_squadsLeft > 0 && _zoneIdxInScoring < _maxZones} do
        {
            private _currentZoneData = _scoringRow select _zoneIdxInScoring;
            private _weight = _currentZoneData select 0;
            private _actualZoneIdx = _currentZoneData select 1;

            // Skip zones with zero weight entirely
            if (_weight > 0) then 
            {
                // Define how many squads a high-weight zone can take at once.
                // For example, allocate up to 3 squads per step, or dump all into the top choice.
                // Here, we allocate 2 squads per pass to give some spread to top tiers, or all remaining if less than 2.
                private _allocationStep = 2 min _squadsLeft; 
                
                _deployRow set [_actualZoneIdx, (_deployRow select _actualZoneIdx) + _allocationStep];
                _squadsLeft = _squadsLeft - _allocationStep;
            };

            // Move to the next highest weighted zone
            _zoneIdxInScoring = _zoneIdxInScoring + 1;

            // Optional Loopback: If we still have squads left after hitting all valid zones, 
            // loop back to the highest weighted zone to stack more forces there.
            if (_zoneIdxInScoring >= _maxZones && _squadsLeft > 0) then {
                _zoneIdxInScoring = 0; 
            };
        };

        _deployArray pushBack _deployRow;      
    };
}
else
{



    // ==================== PROPORTIONAL ALGORITHM ====================

    for "_i" from 0 to (_fullCount - 1) do
    {
        //count all elements in row
        private _rowTotal = 0;
        private _deployTotal = 0;
        private _deployRow = [];
        private _remainderRow = [];
        private _unassigned = [];

        for "_j" from 0 to (count (_normalArray) - 1) do
        {
            _rowTotal = _rowTotal + ((_normalArray select _j) select _i);
        };

        for "_j" from 0 to (count (_normalArray) - 1) do
        {
            private _deployForces = 0;

            //normalise between objectives
            if (_rowTotal > 0) then
            {     
                _deployForces = ((((_normalArray select _j) select _i) * (_availablePower select _i)) / _rowTotal);
            }
            else
            {
                _deployForces = (1 / _fullCount);
            };

            //work out actual number of squads to send
            _deployForces = _deployForces / (_basePower select _i);
            private _remainderForces = _deployForces % 1;
            _deployForces = floor(_deployForces);

            _deployRow pushBack _deployForces;
            _remainderRow pushBack [_remainderForces, _j];

            _deployTotal = _deployTotal + _deployForces;
        };

        //distribute remaining squads
        private _unassigned = (_forcesCountPool select _i) - _deployTotal;
        _remainderRow sort false;

        if (_unassigned > 0) then 
        {
            for "_j" from 0 to (_unassigned - 1) do
            {
                if (_j < count _remainderRow) then {
                    private _chosenObj = (_remainderRow select _j) select 1;
                    _deployRow set [_chosenObj, (_deployRow select _chosenObj) + 1];
                };
            };
        };

        _deployArray pushBack _deployRow;      
    };
};



// ==================== STAGE 3: OUTPUT SERIALIZATION ====================
private _returnArray = [];
private _objectiveCount = count _objWeightIndexArray;

// 1. Initialize clean output buckets for every objective/zone
for "_z" from 0 to (_objectiveCount - 1) do {
    _returnArray pushBack [[], []];
};

// 2. Assign squads to zones while checking blacklists
for "_typeIdx" from 0 to (_fullCount - 1) do 
{
    private _subPool = _structureArray select _typeIdx;

    for "_objIdx" from 0 to (_objectiveCount - 1) do 
    {
        private _countToDeploy = (_deployArray select _typeIdx) select _objIdx;
        
        for "_k" from 1 to _countToDeploy do 
        {
            if (count _subPool > 0) then 
            {
                // Find first compatible squad (combined groups automatically pass)
                private _matchIdx = _subPool findIf 
                {
                    if (typeName _x == "ARRAY") then 
                    {
                        true // Virtual combined groups ignore blacklist & deploy anywhere
                    } 
                    else 
                    {
                        private _prevZone = -1;

                        if (_blacklist) then
                        {
                            _prevZone = _x getVariable ["DNBT_CurrentZoneIndex", -1];
                        };

                        if (_prevZone == -1 || _prevZone < 0 || _prevZone >= count _zoneBlacklistMatrix) then 
                        {
                            true // Unassigned / fresh squads deploy anywhere
                        } 
                        else 
                        {
                            private _forbidden = _zoneBlacklistMatrix select _prevZone;
                            !(_objIdx in _forbidden)
                        };
                    };
                };

                // Assign squad and update its zone variable
                if (_matchIdx != -1) then 
                {
                    private _item = _subPool deleteAt _matchIdx;
                    private _zoneBucket = _returnArray select _objIdx;

                    if (typeName _item == "ARRAY") then 
                    {
                        (_zoneBucket select 1) pushBack _item;
                        
                        private _infRef = _item select 1;
                        private _transRef = _item select 2;

                        // Update infantry group reference
                        if (!isNil "_infRef" && { !isNull _infRef }) then 
                        { 
                            (_zoneBucket select 0) pushBackUnique _infRef; 
                            _infRef setVariable ["DNBT_CurrentZoneIndex", _objIdx];
                        };

                        // Update transport group reference
                        if (!isNil "_transRef" && { !isNull _transRef }) then 
                        { 
                            (_zoneBucket select 0) pushBackUnique _transRef; 
                            _transRef setVariable ["DNBT_CurrentZoneIndex", _objIdx];
                        };
                    } 
                    else 
                    {
                        (_zoneBucket select 0) pushBackUnique _item;
                        
                        // Update standard squad group reference
                        _item setVariable ["DNBT_CurrentZoneIndex", _objIdx];
                    };
                };
            };
        };
    };

    // 3. STRICT BLACKLIST FALLBACK: Route any leftover squads in _subPool to their highest-weighted non-blacklisted zone
    if (count _subPool > 0 && { _objectiveCount > 0 }) then
    {
        private _rankedZones = [];
        for "_z" from 0 to (_objectiveCount - 1) do
        {
            _rankedZones pushBack [(_normalArray select _z) select _typeIdx, _z];
        };
        _rankedZones sort false;

        {
            private _item = _x;
            private _prevZone = if (_blacklist && { !(_item isEqualType []) }) then {
                _item getVariable ["DNBT_CurrentZoneIndex", -1]
            } else {
                -1
            };

            private _forbidden = if (_prevZone >= 0 && { _prevZone < count _zoneBlacklistMatrix }) then {
                _zoneBlacklistMatrix select _prevZone
            } else {
                []
            };

            private _legalIdx = _rankedZones findIf { !((_x select 1) in _forbidden) };

            if (_legalIdx != -1) then
            {
                private _chosenZone = (_rankedZones select _legalIdx) select 1;
                private _zoneBucket = _returnArray select _chosenZone;

                (_zoneBucket select 0) pushBackUnique _item;
                _item setVariable ["DNBT_CurrentZoneIndex", _chosenZone];
            };
        } forEach _subPool;

        _subPool resize 0;
    };
};

_returnArray;
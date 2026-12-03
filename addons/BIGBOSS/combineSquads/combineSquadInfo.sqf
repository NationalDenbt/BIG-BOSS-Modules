params ["_wTerrainArray", "_inputSquadInfo"];

//deep copy squad info
private _squadInfo = +_inputSquadInfo;

// Weights arrays - initialised ONCE at the top level
private _infWeights = [];
private _transportWeights = [];

// Power arrays
private _infPower = [];
private _transportPower = [];

{
	private _typeIndex = _forEachIndex;

	if (_x == 0) then
	{
		// Extract weights for this specific infantry unit
		private _thisUnitWeights = [];
		{
			private _weightsBlock = [];
			{
				_weightsBlock pushBack (_x select _typeIndex);
			} forEach _x;

			_thisUnitWeights pushBack _weightsBlock;
		} forEach _wTerrainArray;

		_infWeights pushBack _thisUnitWeights;

		// Get base power
		_infPower pushBack ((_squadInfo select 0) select _forEachIndex);
	};
	if (_x == 2) then
	{
        // Extract weights for this specific transport unit
		private _thisUnitWeights = [];
		{
			private _weightsBlock = [];
			{
				_weightsBlock pushBack (_x select _typeIndex);
			} forEach _x;

			_thisUnitWeights pushBack _weightsBlock;
		} forEach _wTerrainArray;

		_transportWeights pushBack _thisUnitWeights;

		_transportPower pushBack ((_squadInfo select 0) select _forEachIndex);     
	};
} forEach (_squadInfo select 2);

// Generate all combinations of infantry and transport weights, then append them to the terrain lines
{
    private _categoryBlock = _x;
    private _categoryIndex = _forEachIndex;
    
    {
        private _terrainLine = _x;
        private _lineIndex = _forEachIndex;
        
        // Loop through every extracted infantry unit profile
        {
            private _infUnitData = _x;
            private _infWeightVal = (_infUnitData select _categoryIndex) select _lineIndex;
            
            // Cross-reference it with every transport unit profile
            {
                private _transUnitData = _x;
                private _transWeightVal = (_transUnitData select _categoryIndex) select _lineIndex;
                
                // Combine the two weights
				private _combinedValue = 0;

				// Weight remains zero if zero for either type
				if ((_infWeightVal != 0) && (_transWeightVal != 0)) then
				{
                    // Fixed inner scope bug by removing "private" here
                	_combinedValue = (_infWeightVal * 0.5) + (_transWeightVal * 0.5);
				};
                
                // Append this unique combination to the end of the current terrain line
                _terrainLine pushBack _combinedValue;
                
            } forEach _transportWeights;
        } forEach _infWeights;
        
    } forEach _categoryBlock;
} forEach _wTerrainArray;

// Generate combined squad info
{
    private _infPowerVal = _x;
    {        
        // Combine power ratings
        private _combinedPower = _infPowerVal + _x;
        (_squadInfo select 0) pushBack _combinedPower;
        
        // Marker type
        ((_squadInfo select 1) select 0) pushBack "b_mech_inf";
		((_squadInfo select 1) select 1) pushBack "o_mech_inf";
		((_squadInfo select 1) select 2) pushBack "n_mech_inf";
        
        // Define type identifier for the combined unit (Type 3 for mechanized)
        (_squadInfo select 2) pushBack 3; 
        
    } forEach _transportPower;
} forEach _infPower;

// Calculate counts for tracking metrics
private _combinedNums = [count _infWeights, ((count _infWeights) + (count _transportWeights))];
private _return = [_wTerrainArray, _squadInfo, _combinedNums];
_return;
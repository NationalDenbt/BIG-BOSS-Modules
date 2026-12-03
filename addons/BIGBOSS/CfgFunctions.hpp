class CfgFunctions
{
    class DNBT
    {
        class BIGBOSS
        {
            class initBIGBOSS { file = "\BIGBOSS\initBIGBOSS.sqf"; };
        };

        class Init
        {
            // set terrain weight multipliers for each base force type
            class terrainWeightsMultipliers { file = "\BIGBOSS\init\terrainWeightsMultipliers.sqf"; };
            // set rock-paper scissors weights for responsive deployment
            class threatWeights             { file = "\BIGBOSS\init\threatWeights.sqf"; };
            // set occupied zones for all possible objective formations
            class objectiveFormations       { file = "\BIGBOSS\init\objectiveFormations.sqf"; };
            // set base info for all base squad types
            class typeInfo                  { file = "\BIGBOSS\init\typeInfo.sqf"; };
        };

        class DrawMap
        {
            // all terrain functions
            class buildTerrain          { file = "\BIGBOSS\drawmap\buildTerrain.sqf"; };
            // create bounding box for terrain generation
            class createAORMarker       { file = "\BIGBOSS\drawmap\createAORMarker.sqf"; };
            // Find terrain types of each grid square to draw initial terrain map
            class createMap             { file = "\BIGBOSS\drawmap\createMap.sqf"; };
            // Draw objective zones and build arrays of covered terrain grid squares
            class createObjectiveZones  { file = "\BIGBOSS\drawmap\createObjectiveZones.sqf"; };
        };

        class TerrainProcessing
        {
            // get weight index of objectives and objective zones for macro distribution algorithms
            class getWeightIndex { file = "\BIGBOSS\terrainProcessing\getWeightIndex.sqf"; };
            // get arrays of weights for each grid square for micro distribution algorithms
            class getWeightArray { file = "\BIGBOSS\terrainProcessing\getWeightArray.sqf"; };
        };

        class ThreatWeights
        {
            // get current threat weights based on rock/paper/scissors weighting
            class getThreatWeights        { file = "\BIGBOSS\threatWeights\getThreatWeights.sqf"; };
            // augment objective weighting to dynamically respond to threats
            class modifyObjectiveWeights  { file = "\BIGBOSS\threatWeights\modifyObjectiveWeights.sqf"; };
        };

        class InputForces
        {
            // get new spawned forces from squad type global variables applied by spawn scripts
            class getInputForces        { file = "\BIGBOSS\inputForces\getInputForces.sqf"; };
            // assign newly spawned forces already near an active objective directly to that objective
            class assignProximityGroups { file = "\BIGBOSS\inputForces\assignProximityGroups.sqf"; };
            // update information about already deployed groups
            class updateAssignedGroups  { file = "\BIGBOSS\inputForces\updateAssignedGroups.sqf"; };
            // automatically bail transported crew if driver killed
            class cargoBailEH           { file = "\BIGBOSS\inputForces\cargoBailEH.sqf"; };
        };

        class CombineSquads
        {
            // calculate squad info and terrain weighting for all possible combined squads
            class combineSquadInfo { file = "\BIGBOSS\combineSquads\combineSquadInfo.sqf"; };
            // find transport and infantry pairings from input forces array and combine into new squad types
            class combineSquads    { file = "\BIGBOSS\combineSquads\combineSquads.sqf"; };
        };

        class Distribution
        {
            // macro distribution of squads between objectives and objective zones
            class distributeSquads { file = "\BIGBOSS\distributionAlgorithms\distributeSquads.sqf"; };
            // micro distribution of squads into grid squares areound objective zone
            class deployForces     { file = "\BIGBOSS\distributionAlgorithms\deployForces.sqf"; };
        };

        class DeployWaypoints
        {
            // assign waypoints to registered groups for deployment
            class assignDeployWaypoints    { file = "\BIGBOSS\deployWaypoints\assignDeployWaypoints.sqf"; };
            // transport load and unload for combined squads
            class assignTransportWaypoints { file = "\BIGBOSS\deployWaypoints\assignTransportWaypoints.sqf"; };
            // standalone vehicle and transport routing through intermediate waypoints
            class assignVehicleWaypoints   { file = "\BIGBOSS\deployWaypoints\assignVehicleWaypoints.sqf"; };
            // get best local position for groups
            class getDeployPos             { file = "\BIGBOSS\deployWaypoints\getDeployPos.sqf"; };
        };

        class TransportPool
        {
            // match transport pool vehicles to infantry transport requests
            class assignTransportPool        { file = "\BIGBOSS\transportPool\assignTransportPool.sqf"; };
            // pair infantry with matched transport
            class assignTransport            { file = "\BIGBOSS\transportPool\assignTransport.sqf"; };
            // assign waypoints for land transports
            class transportPoolLandWaypoints { file = "\BIGBOSS\transportPool\transportPoolLandWaypoints.sqf"; };
            // RTB waypoints for land transport vehicles
            class transportPoolRTB           { file = "\BIGBOSS\transportPool\transportPoolRTB.sqf"; };
            // assign waypoints for helicopter transport
            class transportPoolHeliWaypoints { file = "\BIGBOSS\transportPool\transportPoolHeliWaypoints.sqf"; };
            // reroute transports to new deploymenr positions on frontline shift
            class rerouteEmbarkedTransports  { file = "\BIGBOSS\transportPool\rerouteEmbarkedTransports.sqf"; };
            // update status of transport pool and transport requests for each turn
            class updateTransportPool        { file = "\BIGBOSS\transportPool\updateTransportPool.sqf"; };
        };

        class GameState
        {
            // update current state of each objective
            class updateObjectiveState     { file = "\BIGBOSS\gameState\updateObjectiveState.sqf"; };
            // FSM to determine current phase of each objective for each commander
            class updateObjectivePhase     { file = "\BIGBOSS\gameState\updateObjectivePhase.sqf"; };
            // FSM to determing current formation for each objective for each commander
            class selectFormationFSM       { file = "\BIGBOSS\gameState\selectFormationFSM.sqf"; };
            // Calculate next objective to activate after deep capture
            class stepObjectiveFrontline   { file = "\BIGBOSS\gameState\stepObjectiveFrontline.sqf"; };
            // rebuild objectives and terrain weight data on frontline shift
            class rebuildFrontlineData     { file = "\BIGBOSS\gameState\rebuildFrontlineData.sqf"; };
            // update unload points to reflect active objectives
            class getActiveUnloadPoints    { file = "\BIGBOSS\gameState\getActiveUnloadPoints.sqf"; };
        };

        class HeliMissions
        {
            // assign helicopter missions
            class assignHeliMissions   { file = "\BIGBOSS\heliMissions\assignHeliMissions.sqf"; };
            // add waypoints to create helicopter attack mission
            class attackHeliWaypoints  { file = "\BIGBOSS\heliMissions\attackHeliWaypoints.sqf"; };
            // add waypoints to create helicopter recon mission
            class reconHeliWaypoints   { file = "\BIGBOSS\heliMissions\reconHeliWaypoints.sqf"; };
        };

        class SpecialMissions
        {
            // choose group for objective capture mission and assign waypoints
            class specialMissionObjCapture { file = "\BIGBOSS\specialMissions\specialMissionObjCapture.sqf"; };
            // get off objective deployment areas
            class getOffObjZones           { file = "\BIGBOSS\specialMissions\getOffObjZones.sqf"; };
            // find overwatch positions in off objective zone
            class getReconPoints           { file = "\BIGBOSS\specialMissions\getReconPoints.sqf"; };
            // assign IRC squads to off objective recon missions
            class assignReconMission       { file = "\BIGBOSS\specialMissions\assignReconMission.sqf"; };
            // validate running recon missions after frontline shift
            class validateReconMissions    { file = "\BIGBOSS\specialMissions\validateReconMissions.sqf"; };
            // get off objective positons for AA overwatch
            class getAAPoints              { file = "\BIGBOSS\specialMissions\getAAPoints.sqf"; };
            // assign VAA vehicles to AA overwatch tasks
            class assignAAMission          { file = "\BIGBOSS\specialMissions\assignAAMission.sqf"; };
        };

        class SupportMissions
        {
            // get off objective point to build FOB repair/rearm base
            class getFOBPoint          { file = "\BIGBOSS\supportMissions\getFOBPoint.sqf"; };
            // assign support trucks to outstanding support tasks
            class assignSupportMission { file = "\BIGBOSS\supportMissions\assignSupportMission.sqf"; };
            // update status of support pool and support requests for each turn
            class updateSupportPool    { file = "\BIGBOSS\supportMissions\updateSupportPool.sqf"; };
        };

        class HelperFunctions
        {
            // select unload point for transport missions
            class getClosestUnloadPoint  { file = "\BIGBOSS\helperFunctions\getClosestUnloadPoint.sqf"; };
            // check visibility of one point from another
            class checkVisibility        { file = "\BIGBOSS\helperFunctions\checkVisibility.sqf"; };
            // select LZ position for helicopter transport missions
            class findLZPos              { file = "\BIGBOSS\helperFunctions\findLZPos.sqf"; };
            // select dropoff position for ground transport missions
            class findDropoffPos         { file = "\BIGBOSS\helperFunctions\findDropoffPos.sqf"; };
            // find map squares covered by map marker
            class coveredElements        { file = "\BIGBOSS\helperFunctions\coveredElements.sqf"; };
            // waypoints to pair and unpair infantry with transport
            class landTransportWaypoints { file = "\BIGBOSS\helperFunctions\landTransportWaypoints.sqf"; };
            // update debug and status HUD notifications
            class updateDebugHUD         { file = "\BIGBOSS\helperFunctions\updateDebugHUD.sqf"; };
        };
    };
};
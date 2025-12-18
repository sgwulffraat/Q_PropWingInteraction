function I = getOperationalItemsInertia(obj,WeightResults)
% Get the weight estimation results
OperationalItemsData = WeightResults.Parts.OperationalItems ;
AircraftCG = WeightResults.TotalCGHarmonic;



% Crew Provisions
CrewProvisionsWeight = OperationalItemsData.CrewProvisions.Mass; 
CrewProvisionsCG = OperationalItemsData.CrewProvisions.CG;
CrewProvisionsInertia = PointMassInertia(obj,CrewProvisionsWeight,CrewProvisionsCG,AircraftCG); 

% CabinSupplies
CabinSuppliesWeight = OperationalItemsData.CabinSupplies.Mass;
CabinSuppliesCG = OperationalItemsData.CabinSupplies.CG; 
CabinSuppliesInertia = PointMassInertia(obj,CabinSuppliesWeight,CabinSuppliesCG,AircraftCG) ;

% WaterToiletChemicals 
WaterToiletChemicalsWeight = OperationalItemsData.WaterToiletChemicals.Mass;
WaterToiletChemicalsCG = OperationalItemsData.WaterToiletChemicals.CG;
WaterToiletChemicalsInertia = PointMassInertia(obj,WaterToiletChemicalsWeight,WaterToiletChemicalsCG,AircraftCG) ;

% SafetyEquipment 
SafetyEquipmentWeight = OperationalItemsData.SafetyEquipment.Mass;
SafetyEquipmentCG = OperationalItemsData.SafetyEquipment.CG;
SafetyEquipmentInertia = PointMassInertia(obj,SafetyEquipmentWeight,SafetyEquipmentCG,AircraftCG) ;

% ResidualFuel 
ResidualFuelWeight = OperationalItemsData.ResidualFuel.Mass;
ResidualFuelCG = OperationalItemsData.ResidualFuel.CG;
ResidualFuelInertia = PointMassInertia(obj,ResidualFuelWeight,ResidualFuelCG,AircraftCG) ;

% Calculate Totals
I = CrewProvisionsInertia+CabinSuppliesInertia+WaterToiletChemicalsInertia+SafetyEquipmentInertia+ResidualFuelInertia ;
end
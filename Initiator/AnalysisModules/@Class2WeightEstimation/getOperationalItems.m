function Results = getOperationalItems(obj)
%GETOPERATIONALITEMS Calculates operational item weights with Torenbeek's
%Table 8-13

% Hardcoded values
RegionalRangeLimit = 2778;                                                  % Aircraft with a range below 2278 km (1500 nmi) are considered regional transport/short range
MediumRangeLimit = 4630;                                                    % Aircraft with a range between 2278 km (1500 nmi) and 4630 km (2500 nmi) are considered medium range 


pax = obj.Aircraft.Requirements.MaxPax;

% Call Fuselage and determine CG
FuselagePart = obj.Aircraft.findPart('Fuselage');
% Determine fuselage CG
FuselageCG = obj.MethodResults.Parts.(removeSpaces(FuselagePart.Name)).CG;


% Crew provisions
Nfc = 2; % flight crew

Ncc = max(0 , min([obj.Controller.getSetting('NumberOfCrew')-2,ceil(pax/50)]) ); % cabin crew

Results.CrewProvisions.Mass = 93*Nfc + 68*Ncc;
Results.CrewProvisions.CG = FuselageCG;

% Passenger cabin supplies
if obj.Aircraft.Requirements.Range <= RegionalRangeLimit
    supplyMass = 6.35;
else
    supplyMass = 8.62;
end

Results.CabinSupplies.Mass = supplyMass * pax;
Results.CabinSupplies.CG = FuselageCG;

% Portable water and toilet chemicals
if obj.Aircraft.Requirements.Range <= RegionalRangeLimit
    waterMass = 0.68;
elseif obj.Aircraft.Requirements.Range <= MediumRangeLimit
    waterMass = 1.36;
else
    waterMass = 2.95;
end

Results.WaterToiletChemicals.Mass = waterMass * pax;
Results.WaterToiletChemicals.CG = FuselageCG;

% Safety equipment
Results.SafetyEquipment.Mass = 3.4 * pax;
Results.SafetyEquipment.CG = FuselageCG;

% Residual fuel
GeomRes = obj.Controller.getModuleResults('GeometryEstimation');
Results.ResidualFuel.Mass = 0.151*(1000*GeomRes.FuelGeometric.TotalFV)^(2/3);
Results.ResidualFuel.CG = GeomRes.FuelGeometric.TotalCG;

end


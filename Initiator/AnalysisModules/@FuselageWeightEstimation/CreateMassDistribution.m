function [ massDistributionData, massCGres ] = CreateMassDistribution(obj, weightData, weightHandle, fuselagePart, allParts, allShortNames)
% Generate the AllWeightDistributions structure

totalMass = 0;
totalCGM = 0;

massCGres = struct;

%% Wings, engines, etc.
% Operational empty mass items
items = fieldnames(weightData.Parts);

items = items(~strcmp(items, fuselagePart.Name));

for idx = 1:length(items)
    cItemName = items{idx};
    cTotal = GeometryEstimation.sumMassesCG(weightData.Parts.(cItemName));
    if ismember(cItemName, allShortNames)
        cPart = allParts{strcmp(cItemName, allShortNames)};
        xLocation = getAttachmentX(cPart, allParts, allShortNames, cTotal);
    else
        xLocation = cTotal.CG(1);
    end
    
    % distributed loads
    if any(strcmp(cItemName, {'Containers', 'Furnishing'}))
        switch cItemName
            case 'Containers'
                n = 0;
                cgxs = [];
                for cIdx = 1:length(fuselagePart.CargoBays)
                    cBay = fuselagePart.CargoBays{cIdx};
                    if strcmp(cBay.CargoType.Type, 'ULD')
                        n = n + cBay.NumContainers;
                        cgxs = [cgxs cBay.CGs(:,1)'];
                    end
                end
                masses = ones(1,n) * (cTotal.Mass / n);
                xLocations = num2cell(cgxs);
                moments = zeros(1,n);
                massTypes = repmat({'Point'},n,1);
                
            case 'Furnishing'
                totalFloorArea = sum(cellfun(@(c) c.FloorArea, fuselagePart.Cabins));
                furnishingDensity = cTotal.Mass / totalFloorArea;
                n = length(fuselagePart.Cabins);
                masses = zeros(1,n);
                cgxs = zeros(1,n);
                xLocations = cell(1,n);
                distMasses = cell(1,n);
                moments = zeros(1,n);
                massTypes = cell(1,n);
                for cabinIdx = 1:n
                    cabin = fuselagePart.Cabins{cabinIdx};
                    masses(cabinIdx) = cabin.FloorArea*furnishingDensity;
                    cgxs(cabinIdx) = cTotal.CG(1);
                    xLocations{cabinIdx} = cabin.Position(1) + cabin.x';
                    distMasses{cabinIdx} = cabin.w'*furnishingDensity;
                    moments(cabinIdx) = 0;
                    massTypes{cabinIdx} = 'NonLinearDistribution';
                end
        end
        
        for mIdx = 1:length(masses)
            label = [cItemName num2str(mIdx)];
            massDistributionData.(label).Mass = masses(mIdx);
            massDistributionData.(label).XCG = cgxs(mIdx);
            massDistributionData.(label).Position = xLocations{mIdx};
            if strcmp(massTypes{mIdx}, 'NonLinearDistribution')
                massDistributionData.(label).DistributedMass = distMasses{mIdx};
            end
            massDistributionData.(label).Type = massTypes{mIdx};
            massDistributionData.(label).Moment = moments(mIdx);
        end
        totalMass = totalMass + sum(masses);
        totalCGM = totalCGM + sum(cgxs .* masses);
    else
        % All other items
        mass = cTotal.Mass;
        cg = cTotal.CG(1);
        moment = (cg - xLocation)*mass*9.81;
        
        massDistributionData.(cItemName).Mass = mass;
        massDistributionData.(cItemName).Moment = moment;
        massDistributionData.(cItemName).XCG = cg;
        massDistributionData.(cItemName).Position = xLocation;
        massDistributionData.(cItemName).Type = 'Point';
        
        totalMass = totalMass + cTotal.Mass;
        totalCGM = totalCGM + cg * mass;
    end
end

%% --- Fuselage

fuselageName = removeSpaces(fuselagePart.Name);
[fuselageAreaDist, xPos] = WaveDragEstimation.ADnew(fuselagePart);
fuselageTotals = GeometryEstimation.sumMassesCG(weightData.Parts.(fuselageName));
massDistributionData.(fuselageName).Mass = fuselageTotals.Mass;
massDistributionData.(fuselageName).XCG = fuselageTotals.CG(1);
massDistributionData.(fuselageName).Position = xPos;
massDistributionData.(fuselageName).DistributedMass = fuselageAreaDist'*fuselageTotals.Mass/trapz(xPos,fuselageAreaDist);
massDistributionData.(fuselageName).Type = 'NonLinearDistribution';
massDistributionData.(fuselageName).Moment = 0;

totalMass = totalMass + fuselageTotals.Mass;
totalCGM = totalCGM + fuselageTotals.CGM(1);

if calcError(massDistributionData.(fuselageName).Mass, trapz(massDistributionData.(fuselageName).Position, massDistributionData.(fuselageName).DistributedMass),.001)
    warning('Difference in fuselage mass')
end

massCGres.partsmass = totalMass;
massCGres.partsCG = totalCGM/totalMass;


%% --- Cargo
% Calculate total possible cargo mass
maxCargoMass = 0;
nDist = 0;
nPoint = 0;
for cIdx = 1:length(fuselagePart.CargoBays)
    cBay = fuselagePart.CargoBays{cIdx};
    switch cBay.CargoType.Type
        case 'ULD'
            massPerULD = cBay.CargoType.ULDData.MassFull - cBay.CargoType.ULDData.MassEmpty;
            maxCargoMass = maxCargoMass + cBay.NumContainers * massPerULD;
            nPoint = nPoint + cBay.NumContainers;
            
        case 'Bulk'
            packingEff = weightHandle.Controller.getSetting('FreightPackingEfficiency');
            bulkDensity = weightHandle.Controller.getSetting('CargoDensity');
            blukMass = cBay.BulkVolume * packingEff * bulkDensity;
            maxCargoMass = maxCargoMass + blukMass;
            nDist = nDist + 1;
        otherwise
            error('Unkown cargo type.');
    end
end

n = nDist + nPoint;

cargoScaling = obj.Aircraft.Requirements.CargoMass / maxCargoMass;
masses = zeros(1,n);
cgxs = zeros(1,n);
xLocations = cell(1,n);
distMasses = cell(1,n);
moments = zeros(1,n);
massTypes = cell(1,n);
nIdx = 1;
for cIdx = 1:length(fuselagePart.CargoBays)
    cBay = fuselagePart.CargoBays{cIdx};
    switch cBay.CargoType.Type
        case 'ULD'
            massPerULD = cBay.CargoType.ULDData.MassFull - cBay.CargoType.ULDData.MassEmpty;
            idxRange = nIdx:(nIdx-1)+cBay.NumContainers;
            masses(idxRange) = cargoScaling * massPerULD;
            cgxs(idxRange) = cBay.CGs(:,1);
            xLocations(idxRange) = num2cell(cBay.CGs(:,1));
            massTypes(idxRange) = repmat({'Point'},1,cBay.NumContainers);
            nIdx = nIdx + cBay.NumContainers;
        case 'Bulk'
            bulkMass = cargoScaling * cBay.BulkVolume * packingEff * bulkDensity;
            masses(nIdx) = bulkMass;
            xLoc = cBay.Cargofloor(1:end-1,1) + diff(cBay.x')/2;
            width = cBay.Cargofloor(1:end-1,2) + diff(cBay.Cargofloor(:,2))/2;
            area = diff(cumtrapz(cBay.x,cBay.Cargofloor(:,2)))*2;
            cgxs(nIdx) = sum(xLoc .* width)/sum(width);
            xLocations{nIdx} = xLoc;
            distMasses{nIdx} = area * bulkMass/trapz(xLoc,area);
            massTypes{nIdx} = 'NonLinearDistribution';
            nIdx = nIdx + 1;
    end
end

for mIdx = 1:length(masses)
    label = [cItemName num2str(mIdx)];
    massDistributionData.(label).Mass = masses(mIdx);
    massDistributionData.(label).XCG = cgxs(mIdx);
    massDistributionData.(label).Position = xLocations{mIdx};
    if strcmp(massTypes{mIdx}, 'NonLinearDistribution')
        massDistributionData.(label).DistributedMass = distMasses{mIdx};
    end
    massDistributionData.(label).Type = massTypes{mIdx};
    massDistributionData.(label).Moment = moments(mIdx);
end
totalMass = totalMass + sum(masses);
totalCGM = totalCGM + sum(cgxs .* masses);

massCGres.cargoCG = sum(cgxs .* masses)/sum(masses);
massCGres.cargomass = sum(masses);

%% Passengers
totalPaxMass = obj.Aircraft.Requirements.PaxMass;
nSeats = sum(cellfun(@(cabin) cabin.NumPax, fuselagePart.Cabins));

xLocations = zeros(1,nSeats);
fIdx = 1;
for cIdx = 1:length(fuselagePart.Cabins)
    classes = fieldnames(fuselagePart.Cabins{cIdx}.Classes);
    for clsIdx = 1:length(classes)
        eIdx = (fIdx-1) + fuselagePart.Cabins{cIdx}.Classes.(classes{clsIdx}).nPax;
        xLocations(fIdx:eIdx) = fuselagePart.Cabins{cIdx}.Classes.(classes{clsIdx}).SeatCoordinates(:,1) + fuselagePart.NoseLength;
        fIdx = eIdx + 1;
    end
end

for mIdx = 1:length(xLocations)
    label = ['Pax' num2str(mIdx)];
    massDistributionData.(label).Mass = totalPaxMass/nSeats;
    massDistributionData.(label).XCG = xLocations(mIdx);
    massDistributionData.(label).Position = xLocations(mIdx);
    massDistributionData.(label).Type = 'Point';
    massDistributionData.(label).Moment = 0;
end

massCGres.paxmass = totalPaxMass;
massCGres.paxCG = sum(xLocations * totalPaxMass/nSeats)/totalPaxMass;

totalMass = totalMass + totalPaxMass;
totalCGM = totalCGM + sum(xLocations * totalPaxMass/nSeats);


%% Fuel

maxFuelMass = 0;
masses = [];
locations = [];
cgs = [];
moments = [];
for pIdx = 1:length(allParts)
    cPart = allParts{pIdx};
    if isprop(cPart,'FuelTank') && cPart.FuelTank.HasTank
        mass = cPart.FuelTank.Mass;
        maxFuelMass = maxFuelMass + mass;
        masses = [masses mass];
        xLocation = getAttachmentX(cPart, allParts, allShortNames, cPart.FuelTank);
        cg = cPart.FuelTank.CG(1);
        locations = [locations xLocation];
        cgs = [cgs cg];
        moments = [moments (cg - xLocation)*mass*9.81];
    end
end
fuelScalingFactor = weightData.HarmonicMission.FM / maxFuelMass;
masses = fuelScalingFactor * masses;
moments = fuelScalingFactor * moments;

for mIdx = 1:length(masses)
    label = ['Fuel' num2str(mIdx)];
    massDistributionData.(label).Mass = masses(mIdx);
    massDistributionData.(label).XCG = cgs(mIdx);
    massDistributionData.(label).Position = locations(mIdx);
    massDistributionData.(label).Type = 'Point';
    massDistributionData.(label).Moment = moments(mIdx);
end

totalMass = totalMass + sum(masses);
totalCGM = totalCGM + sum(masses .* cgs);

massCGres.fuelmass = sum(masses);
massCGres.fuelCG = sum(masses .* cgs)/sum(masses);

massCGres.totalCG = totalCGM/totalMass;
massCGres.totalmass = totalMass;

if calcError(weightData.HarmonicMission.MTOM, totalMass,.001)
    warning('Difference in MTOM')
end

end

function error = calcError(a,b,margin)
% Calculate error between a and b. A optional margin may be given.
if nargin==2
    error = (a-b)/b;
elseif nargin>2
    error = abs((a-b)/b)>margin;
end
end

function x = getAttachmentX(thePart, allParts, allShortNames, weightTotals)

if ischar(thePart.Location)
    loc = removeSpaces(thePart.Location);
else
    loc = removeSpaces(thePart.Location.Name);
end
connectedPart = allParts{strcmp(loc, allShortNames)};

if isa(connectedPart,'Fuselage')
    if isa(thePart, 'Wing') || isa(thePart, 'Connector')
        x = min(FuselageWeightEstimation.SparsX(thePart));
    else
        x = weightTotals.CG(1);
    end
else
    x = getAttachmentX(connectedPart, allParts, allShortNames, weightTotals);
end

end

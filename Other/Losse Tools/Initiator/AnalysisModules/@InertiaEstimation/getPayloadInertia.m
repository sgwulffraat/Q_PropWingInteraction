% Function to determine the mass moment of inertia caused by the payload
% (D. Decloedt, 2016)
function [IPax,ICargo] = getPayloadInertia(obj,WeightResults)
% Get the Aircraft CG
AircraftCG = WeightResults.TotalCGHarmonic;

%% Passengers
% Set-up variables
n = length(obj.Aircraft.Parts.Fuselage.Cabins);                             % Find the number of cabins
PaxWeight = obj.Controller.getSetting('PaxMass');                           % Get the weight per pax
%NoseLength = obj.Aircraft.Parts.Fuselage.NoseLength;                       % Get the fuselage NoseLength
IClass = zeros(3,3);                                                        % Create empty Inertia matrices
ICabin = zeros(3,3);
IPax = zeros(3,3);

% Inertia calculation loop
for i = 1:n                                                                 % Loop over number of cabins
    CurrentCabin = obj.Aircraft.Parts.Fuselage.Cabins{i};                        
    CabinPosition = CurrentCabin.Position;                                  % Get the cabin position
    Classes = fieldnames(CurrentCabin.Classes);                                    
    for j = 1:length(Classes);                                              % Loop over number of classes in cabin
        CurrentClass = Classes{j};                                          
        SeatCoord = CurrentCabin.Classes.(CurrentClass).SeatCoordinates;    % Get the seat-coordinates in the current class
        for k = 1:length(SeatCoord)                                         % Loop over pax
            PaxCG = SeatCoord(k,:) + CabinPosition;
        	I1 = PointMassInertia(obj,PaxWeight,PaxCG,AircraftCG);          % Calculate Inertia's per pax
          	IClass = IClass + I1;                                           % Add to the Class Inertia
        end
        ICabin = ICabin + IClass;                                           % Add to the Cabin Inertia
    end
    IPax = IPax + ICabin; 
end


%% Cargo
% Set-up variables
CargoMass = obj.Aircraft.Requirements.CargoMass;
m = length(obj.Aircraft.Parts.Fuselage.CargoBays);                          % Find the number of cabins
IBay = zeros(3,3);
ICargo = zeros(3,3);

% Get number of containers
NContainers = 0;
for i= 1:m 
    CargoBay(i) = obj.Aircraft.Parts.Fuselage.CargoBays{i};
    NContainers = NContainers + CargoBay(i).NumContainers;
end

% Get mass per container or in bulk
if NContainers > 0
    MassPerContainer = CargoMass/NContainers;
    ContainerMaxMass = CargoBay(1).CargoType.ULDData.MassFull;
    if ContainerMaxMass > MassPerContainer
        CargoWeight = MassPerContainer;
    else
        error('Required cargo mass in container exceeds container limit')
    end
else
    CargoWeight = CargoMass;
end

% Inertia calculation loop
for i = 1:m                                                                 % Loop over number of cabins
    CurrentCargoBay = CargoBay(i);
    CargoBayPosition = CurrentCargoBay.Position;
    CGs = CurrentCargoBay.CGs;
    for k = 1:size(CGs,1)
        CargoCG = CGs(k,:) + CargoBayPosition;
        I1 = PointMassInertia(obj,CargoWeight,CargoCG,AircraftCG);          % Calculate Inertia's Cargo (Container or bulk)
        IBay = IBay + I1;                                                   % Add to the Class Inertia
	end
    ICargo = ICargo + IBay;                                                 % Add to the Cabin Inertia
end
end
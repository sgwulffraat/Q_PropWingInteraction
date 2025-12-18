function [ Results, Thickness ] = getMass( obj, Thickness, Loadcases )
%GETWEIGHT This function calculates the structural, non-structural
%additional and weight of the fuselage

% Initial declarations and links
FuselagePart = obj.Aircraft.findPart('Fuselage');
Sections = obj.Sections;

Flow = Atmosphere(obj.Controller.Aircraft.Requirements.Altitude);
CruiseMach = obj.Controller.Aircraft.Requirements.CruiseMach;
CruiseAirspeed = CruiseMach*Flow.SpeedOfSound;
DiveSpeed = 1.25*CruiseAirspeed;

MTOM = obj.AircraftWeightData.Total.MTOM;

if strcmp(obj.SkinMaterial.Name,'Carbon-fiber-reinforced polymer')
    SkinMatStrength = obj.SkinMaterial.TensileYieldStrength*0.8*0.65*0.8;
else
    NCycles = obj.Aircraft.Requirements.NumberOfFlights;
    SkinMatStrength = obj.SkinMaterial.getStrength(NCycles);
end

%% Emperical weight estimations

% Front Pressure bulkhead [from Howe]
S_pb = Sections.area(1) * 2;
Mass.PrimaryStructure.PressureBulkheads = 6.5*1.25*S_pb*(obj.Loads.DifferentialPressure.Cruise/10^5)*obj.FrameMaterial.Density*10^-3;

% Nose outer shell [from Howe]
[~,y,~] = FuselagePart.Surface.Nose.getGeometry;
B = 2*max(max(y)); % Width of the nose

Mass.PrimaryStructure.NoseShell = 1.2*B*(2*FuselagePart.Surface.Nose.surfaceArea+S_pb)*2*(obj.Loads.DifferentialPressure.Cruise/1e5)*obj.SkinMaterial.Density/SkinMatStrength*1e8*1e-3;

% Crew floor [from Howe]
[x,y,~] = FuselagePart.Surface.WallThin.getGeometry;
% (Triangular area from first Section to the nose)
Scf = y(2,1)*x(1,1);
Mass.PrimaryStructure.Floors = (7 + 1.2*B)*Scf;

% Nose landing gear attachment bay [from Howe]
% The gear bays are assumed to be equally heavy for all types of gears
% (Howe only uses this for the nose gear)
AllGears = obj.Aircraft.findPart('landinggear');
Logical1 = nan(1,length(AllGears));
for i=1:length(AllGears)
    Logical1(i) = strcmp(AllGears{i}.Location,FuselagePart.Name);
end
LandingGearDoors = sum(Logical1) * 0.003 * MTOM;
 
% Windows [from Howe]
Nwindows = 0;
for i=1:length(FuselagePart.Cabins)
    Nwindows = Nwindows + FuselagePart.Cabins{i}.Windows;
end
Swindows = Nwindows * .24*.37; % Boeing 787 Dreamliner window dimensions
Mass.PrimaryStructure.Windows = 90*obj.Loads.DifferentialPressure.Cruise/1e5*Swindows;

% Passengers doors [from Howe]
Ndoors = 0;
for i=1:length(FuselagePart.Cabins)
    Ndoors = Ndoors + numel(FuselagePart.Cabins{i}.Exits)*2;
end
Sdoors = Ndoors*1.93*1.07; % From Airbus A340-600 cabin door dimensions
W.doors = 60*Sdoors;
Mass.PrimaryStructure.Doors = W.doors;
Mass.PrimaryStructure.Doors = Mass.PrimaryStructure.Doors + ...
    LandingGearDoors;

% Cargo doors [from Howe]
Mass.PrimaryStructure.CargoDoors = 0;
Mass.PrimaryStructure.CargoFloor = 0;

for i = 1:length(FuselagePart.CargoBays)
    CurrentBay = FuselagePart.CargoBays{i};
    if strcmp(CurrentBay.CargoType.ULDType,'Bulk')
        CargoDepth = 2.70;
        CargoHeight = 1.69;
    else % Bulk cargo door
        CargoDepth = CurrentBay.CargoType.ULDData.Depth;
        CargoHeight = CurrentBay.CargoType.ULDData.Height0;
    end
    Ncargodoor = 2; % Each cargo floor has two cargo door
    Scargodoor = Ncargodoor*1.1*CargoHeight*1.1*CargoDepth; % Dimensions from Janes for a Boeing 777-300ER
    if isempty(CurrentBay.FloorArea)
        warning('Not accounting for cargofloor mass of freightbay')
        B = mean(max(CurrentBay.Surface.Y, [], 1));
    else
        B = CurrentBay.FloorArea/(CurrentBay.x(end)-CurrentBay.x(1)); % Average width of the cargofloor
        Mass.PrimaryStructure.Floors = Mass.PrimaryStructure.Floors + ...
            2.6*(1+0.6*B)*CurrentBay.FloorArea*obj.CargoFloorMaterial.Density/1000;
%         Mass.PrimaryStructure.CargoFloor = Mass.PrimaryStructure.CargoFloor + 2.6*(1+0.6*B)*CurrentBay.FloorArea*obj.CargoFloorMaterial.Density/1000;
    end
    Mass.PrimaryStructure.Doors = Mass.PrimaryStructure.Doors + ...
        10*(1+0.75*B)*Scargodoor;
%     Mass.PrimaryStructure.CargoDoors = Mass.PrimaryStructure.CargoDoors + 10*(1+0.75*B)*Scargodoor;
end
    

% Paint [from news article Airbus] [http://www.airbus.com/en/presscentre/
% pressreleases/pressreleases_items/07_04_11_A380_first_paint.html.]
WettedArea = 2*(FuselagePart.Surface.Nose.surfaceArea+FuselagePart.Surface.Center.surfaceArea+FuselagePart.Surface.Aft.surfaceArea);
% Mass.Additional.Paint = 0.3*WettedArea;

% Weather radar (Honeywell Primus 880), max 20 kg
% Mass.Additional.Radar = 20;

%   Wind screen [from Howe]
Sws = 2; %estimated 2 square meter windscreen area (B777 has windscreen 4x0.5m)
Mass.PrimaryStructure.Windows = Mass.PrimaryStructure.Windows + ...
    0.75*Sws*DiveSpeed*(obj.Loads.DifferentialPressure.Cruise/1e5);

% Furnishing based on estimate, 2 pilots, 1 engineer, 3 fold away seats,
% assumed at 50 kg and 25 kg respectively, 200kg in total
% Mass.Additional.CockpitFurniture = 200;

%% Frames
[frame, frameWeights, frameXoptim] = sizeFramesElasticCenter(obj, Loadcases, Thickness);
% Exclude extreme outliers in frame weights
oldmass = sum(frameWeights);
mFw = mean(frameWeights);
MSE = (frameWeights/mFw-1).^2;
RMSE = sqrt(MSE);
frameWeights = frameWeights(RMSE < max(RMSE(RMSE ~= max(RMSE))));

fprintf('Number of frames removed: %d equal to %f kg \n', length(MSE) - length(frameWeights), oldmass - sum(frameWeights))

Mass.PrimaryStructure.Frames = sum(frameWeights);
% frame = sizeFrames(obj);

Thickness.Arc1.Frame = frame.Arc1;
Thickness.Arc2.Frame = frame.Arc2;
Thickness.Arc3.Frame = frame.Arc3;

Results.Frames.xOptim = frameXoptim;

%% Aft shell
% The aft structure is assumed to have a stiffened shell structure similar
% to the side arc of the fuselage but with a minimum gage skin thickness.
t_gage = obj.ModuleInput.MinimumGageThickness;
t = t_gage+frame.Arc2+Thickness.Arc2.Stringer;
Mass.PrimaryStructure.AftShell = 2*FuselagePart.Surface.Aft.surfaceArea*mean(t)*obj.SkinMaterial.Density;

% Aft bulkhead [from Howe]
S_pb_aft = Sections.area(end) * 2;
Mass.PrimaryStructure.PressureBulkheads = Mass.PrimaryStructure.PressureBulkheads + ...
    6.5*1.25*S_pb_aft*(obj.Loads.DifferentialPressure.Cruise/10^5)*obj.FrameMaterial.Density*10^-3;

%% Physics-based weight
% Trapezoid structure (in case of conventional fuselage, walls and ceiling
% have a negligible contribution.

% mid with fron and end for top (t), side (s) and bottom (b)
x = obj.AvgValues(Sections.x0)';
Lengths = x(2:end)-x(1:end-1);

Lw = obj.AvgValues(Sections.h2)' ./cos(obj.AvgValues(Sections.beta)');

w2 = obj.AvgValues(Sections.w2*2)';
w = obj.AvgValues(Sections.w*2)';
% Ceiling
Mass.PrimaryStructure.Ceiling = sum(obj.FacingMaterial.Density*TruncatedPyramidVolume(w2, Thickness.Ceiling.Facings, Lengths))+...
                                sum(obj.CoreMaterial.Density  *TruncatedPyramidVolume(w2, Thickness.Ceiling.Core, Lengths));

% Wall
Mass.PrimaryStructure.Wall = sum(obj.FacingMaterial.Density*TruncatedPyramidVolume(Lw, Thickness.Wall.Facings, Lengths))+...
                             sum(obj.CoreMaterial.Density  *TruncatedPyramidVolume(Lw, Thickness.Wall.Core, Lengths));

% Floor
Mass.PrimaryStructure.Floors = Mass.PrimaryStructure.Floors + ...
    sum(obj.FacingMaterial.Density*TruncatedPyramidVolume(w, Thickness.Floor.Facings, Lengths))+...
    sum(obj.CoreMaterial.Density  *TruncatedPyramidVolume(w, Thickness.Floor.Core, Lengths));
                  
% Skin
SkinThickness     = [Thickness.Arc1.Skin     Thickness.Arc2.Skin     Thickness.Arc3.Skin];
StringerThickness = [Thickness.Arc1.Stringer Thickness.Arc2.Stringer Thickness.Arc3.Stringer];

FrameThickness    = [frame.Arc1    frame.Arc2    frame.Arc3];

UnitSkinArea = zeros(length(Sections.x0)-1,3);
r1CenterSections = obj.AvgValues(Sections.r1)';
r2CenterSections = obj.AvgValues(Sections.r2)';
r3CenterSections = obj.AvgValues(Sections.r3)';

a1CenterSections = obj.AvgValues(Sections.a1)';
a2CenterSections = obj.AvgValues(Sections.a2)';
a3CenterSections = obj.AvgValues(Sections.a3)';

UnitSkinArea(:,1) = 2*r1CenterSections.*a1CenterSections.*diff(Sections.x0)';
UnitSkinArea(:,2) = 2*r2CenterSections.*a2CenterSections.*diff(Sections.x0)';
UnitSkinArea(:,3) = 2*r3CenterSections.*a3CenterSections.*diff(Sections.x0)';

TotalSkinArea = sum(sum(UnitSkinArea));

fprintf('TotalSkinArea: %f: m2 \n', TotalSkinArea);

Mass.PrimaryStructure.Skin      = sum(sum(obj.SkinMaterial.Density *UnitSkinArea.*SkinThickness));
Mass.PrimaryStructure.Stringers = sum(sum(obj.SkinMaterial.Density *UnitSkinArea.*StringerThickness));

%% Total weight and cg
Mass.Additional.Bullshit = 0;
TotalPrimaryStructureMass = sumMass(Mass.PrimaryStructure);
TotalAdditional = sumMass(Mass.Additional);

Results.MassBreakdown = Mass;

Results.Mass = TotalPrimaryStructureMass + TotalAdditional;
Results.CG = FuselagePart.getCG;

end

% Sum all the fields of the partStruct together into totalValue
function totalValue = sumMass(partStruct)
totalValue = 0;

fieldNames = fieldnames(partStruct);
for i=1:length(fieldNames)
    totalValue = totalValue + partStruct.(fieldNames{i});
end
end

function Volumes = TruncatedPyramidVolume(Widths, Depths, Heights)
% Computes the volume of a truncated pyramid with rectangular bases
% Widths, Depths should be vectors of n length, with n >= 2
% Heights is a vector of length n-1
% Volumes is a vector containing n-1 entries
a = Widths(1:end-1);
b = Depths(1:end-1);
c = Widths(2:end);
d = Depths(2:end);

Volumes = Heights./6.*(a.*b+(a+c).*(b+d)+c.*d);

end

function area = fSurfaceArea(X,Y,Z)
%SURFACEAREA Calculates area of a surface defined by X Y Z mesh
% Method of the Geometry class
% Area of a quadrilateral = (1/2)|AC x BD|
% D\---------\C
%   \         \
%   A\---------\B

dim = size(X);

area = 0;

for i = 1:dim(1)-1
    for j = 1:dim(2)-1
        A = [X(i,j); Y(i,j); Z(i,j)];
        B = [X(i,j+1); Y(i,j+1); Z(i,j+1)];
        C = [X(i+1,j+1); Y(i+1,j+1); Z(i+1,j+1)];
        D = [X(i+1,j); Y(i+1,j); Z(i+1,j)];
        
        K = 0.5*(abs(cross(C-A,D-B)));
        
        area = area + norm(K);
    end
end
    
end
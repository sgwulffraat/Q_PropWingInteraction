function [ obj ] = getLateralLoads( obj )
%GETLATERALLOADS Summary of this function goes here
%   Detailed explanation goes here

%% Basic aerodynamic data
ATM = Atmosphere(obj.Aircraft.Requirements.Altitude);
Density = ATM.Density;
SpeedOfSound = ATM.SpeedOfSound;
CruiseMach = obj.Aircraft.Requirements.CruiseMach;
Airspeed  = CruiseMach*SpeedOfSound;
ReferenceArea = obj.Aircraft.Reference.Area;

%% Basic information of fuselage
FuselagePart = obj.Aircraft.findPart('Fuselage');
xPos = obj.AvgValues(obj.Sections.x0)';

%% Check for attached MainWing

MainWings = obj.Aircraft.findPart('MainWing',true);
MainWingPart = MainWings{1};

isBWB = strcmp(obj.Aircraft.Type,'OvalBlendedWingBody');
isMiddleWing = strcmp(obj.Aircraft.ConfigurationParameters.WingLocation,'Middle');
if isMiddleWing && isa(MainWingPart,'BoxWing')
    error('BoxWing is not supported in Mid-Wing configuration');
elseif isa(MainWingPart,'BoxWing')
    isTooThin = [];
else
    isTooThin = MainWingPart.TcRatios(1)*MainWingPart.RootChord<FuselagePart.Cabins{1}.CabinHeight;
end
    
if isBWB || isMiddleWing
    obj.showMessage(['Using fuselage as carry-through structure for ' MainWingPart.Name]);
    hasMainWingAttached = true;
elseif isMiddleWing && isTooThin;
    obj.showMessage('Mid-wing is too thin to carry-through cabin floor and cabin ceiling structure');
    hasMainWingAttached = false;
else
    hasMainWingAttached = false;
end

% If no connection is made to the trapezoid, no lateral loads are
% introduced, thus set to zero. This is written to the object and function
% ends
if ~hasMainWingAttached
    obj.Loads.Lateral.WingWeightBending     = LinemomentToLineload(0,xPos'*0+1,xPos'*0+1,1);
    obj.Loads.Lateral.StructureWeightBending= LinemomentToLineload(0,xPos'*0+1,xPos'*0+1,1);
    obj.Loads.Lateral.MinFuelWeightBending  = LinemomentToLineload(0,xPos'*0+1,xPos'*0+1,1);
    obj.Loads.Lateral.MaxFuelWeightBending  = LinemomentToLineload(0,xPos'*0+1,xPos'*0+1,1);
    obj.Loads.Lateral.AeroBending           = LinemomentToLineload(0,xPos'*0+1,xPos'*0+1,1);
    return
end

%% Basic information about the MainWing

% MainWing root spanwise position
[~,Y,~] = MainWingPart.outerPoints;
WingRootPositionY = Y(1,1);

MainWingSparLocations = MainWingPart.getSparLocations;
MainWingX0 = MainWingPart.Position(1);
XSpars = MainWingX0+MainWingSparLocations(1,:)*MainWingPart.RootChord;
WingRootPositionX = [min(XSpars) max(XSpars)];

%% Loaded fuselage sections

% % Length over which the bending should be distributed
[x,~,~] = FuselagePart.Surface.WallThin.getGeometry;
xfloor = x(1,:);
xceiling = x(end,:);

LoadedFloorSections   = xfloor<max(WingRootPositionX) & xfloor>min(WingRootPositionX);
LoadedCeilingSections = xceiling<max(WingRootPositionX) & xceiling>min(WingRootPositionX);

DepthFloorSections =   diff([xfloor(1)   (xfloor(2:end)+xfloor(1:end-1))/2     xfloor(end)]);
DepthCeilingSections = diff([xceiling(1) (xceiling(2:end)+xceiling(1:end-1))/2 xceiling(end)]);

LoadedFloorSections = LoadedFloorSections.*DepthFloorSections;
LoadedCeilingSections = LoadedCeilingSections.*DepthCeilingSections;

if sum(LoadedCeilingSections)<5
    warning(['Only ' num2str(sum(LoadedCeilingSections)) ' ceiling sections carry wing loading, increase grid of Fuselage']);
end
if sum(LoadedFloorSections)<5
    warning(['Only ' num2str(sum(LoadedFloorSections)) ' floor sections carry wing loading, increase grid of Fuselage']);
end

% Force couple height is equal to the cabin height
ForceCoupleHeight = FuselagePart.CabinHeight;

%% Root bending of wing weight and attachments weight at unit load factor

% Add root bending moment to this variable
StructureWeightBending = 0;

% Root bending due to weight of the MainWing at unit load factor
Mass = obj.AircraftWeightData.Parts.(removeSpaces(MainWingPart.Name)).Mass;
Weight = Mass*ATM.Gravity;
Arm =  obj.AircraftWeightData.Parts.(removeSpaces(MainWingPart.Name)).CG(2) - WingRootPositionY;
tempWeightBendingMoment = Weight*Arm;
StructureWeightBending = StructureWeightBending + tempWeightBendingMoment;

% Root bending of the wing alone (without engines and other attachments)
WingWeightBending = StructureWeightBending;

% Root bending due to weight of the parts connected to the MainWing at unit load factor
AllParts = obj.Aircraft.findPart('allparts');
for i=1:length(AllParts)
    CurrentPart = AllParts{i};
    if isprop(CurrentPart,'Location') && strcmp(CurrentPart.Location,MainWingPart.Name)
        Arm = obj.AircraftWeightData.Parts.(removeSpaces(CurrentPart.Name)).CG(2) - WingRootPositionY;
        Mass = obj.AircraftWeightData.Parts.(removeSpaces(CurrentPart.Name)).Mass;
        Weight = Mass*ATM.Gravity;
        tempWeightBendingMoment = Weight * Arm;
        StructureWeightBending = StructureWeightBending + tempWeightBendingMoment;
    end
end

% Root bending due to weight of the fueltank of the MainWing at unit load factor
% Assumption: minimum fuel weight is no fuel, thus no trapped fuel
Mass = obj.AircraftWeightData.Fuel.(removeSpaces(MainWingPart.Name)).Mass;
Weight = Mass*ATM.Gravity;
Arm = obj.AircraftWeightData.Fuel.(removeSpaces(MainWingPart.Name)).CG(2) - WingRootPositionY;

FuelWeightBending = Weight*Arm;

%% Root bending due to aerodynamic loads at cruise
AeroBending = 0;

% Root bending generated by the aerodynamic loads of the MainWing at 1-G
% Cl = obj.AircraftAeroData.StripForces.(removeSpaces(MainWingPart.Name)).cl;
% Area = obj.AircraftAeroData.StripForces.(removeSpaces(MainWingPart.Name)).area;
% Y = obj.AircraftAeroData.StripForces.(removeSpaces(MainWingPart.Name)).y;

Cl = obj.AircraftAeroData.Cruise.Surfaces.(removeSpaces(MainWingPart.Name)).Cl;
Area = obj.AircraftAeroData.Cruise.Surfaces.(removeSpaces(MainWingPart.Name)).Area;
Y = obj.AircraftAeroData.Cruise.Surfaces.(removeSpaces(MainWingPart.Name)).Y;

tempAeroBendingMomentCoefficient = sum(Cl.*Area.*(Y-WingRootPositionY))/ReferenceArea;
AeroBending = AeroBending + tempAeroBendingMomentCoefficient * 1/2 * Density * Airspeed^2 * ReferenceArea;

% Root bending generated by the aerodynamic loads of the parts connected to the MainWing at 1-G
AllParts = obj.Aircraft.findPart('allparts');
for i=1:length(AllParts)
    CurrentPart = AllParts{i};
    isLifting = any(strcmp(fieldnames(obj.AircraftAeroData.SurfaceData),removeSpaces(CurrentPart.Name)));
    isConnected = isprop(CurrentPart,'Location') && strcmp(CurrentPart.Location,MainWingPart.Name);
    
    % If part is generating lift and it is connected to the main
    if isLifting && isConnected
        % Cl = obj.AircraftAeroData.StripForces.(removeSpaces(CurrentPart.Name)).cl;
        % Area = obj.AircraftAeroData.StripForces.(removeSpaces(CurrentPart.Name)).area;
        % Y =obj.AircraftAeroData.StripForces.(removeSpaces(CurrentPart.Name)).y;
		Cl = obj.AircraftAeroData.Cruise.Surfaces.(removeSpaces(CurrentPart.Name)).Cl;
        Area = obj.AircraftAeroData.Cruise.Surfaces.(removeSpaces(CurrentPart.Name)).Area;
        Y = obj.AircraftAeroData.Cruise.Surfaces.(removeSpaces(CurrentPart.Name)).Y;
        tempAeroBendingMomentCoefficient = sum(Cl.*Area.*(Y-WingRootPositionY))/ReferenceArea;
        tempAeroBendingMoment = AeroBending + tempAeroBendingMomentCoefficient * 1/2 * Density * Airspeed^2 * ReferenceArea;
        
        AeroBending = AeroBending + tempAeroBendingMoment;
    end
end

%% Write loads to object

WingWeightBending       = LinemomentToLineload(WingWeightBending      ,LoadedCeilingSections,LoadedFloorSections,ForceCoupleHeight);
StructureWeightBending  = LinemomentToLineload(StructureWeightBending ,LoadedCeilingSections,LoadedFloorSections,ForceCoupleHeight);
MaxFuelWeightBending    = LinemomentToLineload(FuelWeightBending      ,LoadedCeilingSections,LoadedFloorSections,ForceCoupleHeight);
MinFuelWeightBending    = LinemomentToLineload(FuelWeightBending*obj.ModuleInput.MinimumFuelFraction,LoadedCeilingSections,LoadedFloorSections,ForceCoupleHeight);
AeroBending             = LinemomentToLineload(AeroBending            ,LoadedCeilingSections,LoadedFloorSections,ForceCoupleHeight);

obj.Loads.Lateral.WingWeightBending = WingWeightBending;
obj.Loads.Lateral.StructureWeightBending = StructureWeightBending;
obj.Loads.Lateral.MaxFuelWeightBending = MaxFuelWeightBending;
obj.Loads.Lateral.MinFuelWeightBending = MinFuelWeightBending;
obj.Loads.Lateral.AeroBending       = AeroBending;
end

function outStructure = LinemomentToLineload(inMoment,LoadedCeilingSections,LoadedFloorSections,ForceCoupleHeight)
% This function determines the lineloads by using  the height of the force 
% couple, convert the linemoment to tensile and compressive lineloads
outStructure.Moment = inMoment;

CeilingLineload = inMoment/sum(LoadedCeilingSections)/ForceCoupleHeight;
FloorLineload   = inMoment/sum(LoadedFloorSections)  /ForceCoupleHeight;

outStructure.Lineload.Ceiling = [-CeilingLineload*(LoadedCeilingSections>0)]';
outStructure.Lineload.Wall    = LoadedCeilingSections'*0;
outStructure.Lineload.Floor   = [ FloorLineload  *(LoadedFloorSections  >0)]';
end
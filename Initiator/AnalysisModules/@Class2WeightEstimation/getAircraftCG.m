function [CGground,CGfly,EndCGHarm,MissionCG,CGFuelFit,HarmonicCargoData, CGlimits] = getAircraftCG(obj,OEM,OEM_CG,nr,title)

if strcmpi(obj.Aircraft.Type, 'BlendedWingBody')
    [MAC,LEMAC] = obj.Aircraft.Parts.MainWing.meanAeroChord(true);
else
    [MAC,LEMAC] = obj.Aircraft.Parts.MainWing.meanAeroChord;
end

%% Retrieve and order cargo locations

fuselage = obj.Aircraft.findPart('Fuselage');
CargoBays = fuselage.CargoBays;

CargoPosFore = [];
CargoPosAft = [];
CargoRowMassFwd = [];
CargoRowMassBwd = [];
% Cargodoor is in front when cargobay is in front of CG
% Cargodoor is in back when cargobay is aft of CG
% This means aft cargobays are loaded in order of ULD CG's, while front
% cargobays are loaded in the opposite direction
NoCargoBays = length(CargoBays);
for i = 1:NoCargoBays
    bay = CargoBays{i};
    if strcmpi(bay.CargoType.Type,'Bulk') % For freight or bulk in belly
        xPos = CargoBays{i}.x.';
        MaxCargoPerCont = obj.Aircraft.Requirements.CargoMass / length(CargoBays{i}.x);
    else % Assuming 2 cargo bays around wing carry-through structure (wingbox)
        xPos = CargoBays{i}.CGs(:,1);
        MaxCargoPerCont = CargoBays{i}.CargoType.ULDData.MassFull - CargoBays{i}.CargoType.ULDData.MassEmpty;
    end
    if max(xPos) < OEM_CG(1) % In front of CG
        CargoPosFore = [CargoPosFore; flipud(xPos)];
    else
        CargoPosAft = [CargoPosAft; xPos];
    end
end
% Combine forward loaded cargo from fore and aft bays
TotalCargoPosFwd = [CargoPosFore; CargoPosAft];
% Combine backward loaded cargo from fore and aft bays
TotalCargoPosBwd = [CargoPosAft; CargoPosFore];

CargoZ = CargoBays{1}.CGs(1,3);

%% Retrieve and order seat locations
FuselagePart = obj.Aircraft.findPart('Fuselage');
CabinCount = length(FuselagePart.Cabins);
ClassCount = 0;
SeatCoord = [];
for k = 1:CabinCount;
    Classes = fieldnames(FuselagePart.Cabins{k}.Classes);
    for i = 1:length(Classes);
        CabinPos = FuselagePart.Cabins{k}.Position;
        ClassCount = ClassCount + 1;
        CurrentClass = Classes{i};
        SeatDim = FuselagePart.Cabins{k}.Classes.(CurrentClass).seatingDim;
        Arrangement{ClassCount} = FuselagePart.Cabins{k}.Classes.(CurrentClass).seatingArr;
        % Seat coordinates from fuselage configurator are local coordinates
        % they get translated to the current cabin position and seats are raised to the input seat height
        SeatCoord{ClassCount,1} = FuselagePart.Cabins{k}.Classes.(CurrentClass).SeatCoordinates(:,1)+CabinPos(1); % only x
        SeatCoord{ClassCount,2} = FuselagePart.Cabins{k}.Classes.(CurrentClass).SeatCoordinates(:,2)+CabinPos(2); % only y
        SeatCoord{ClassCount,3} = FuselagePart.Cabins{k}.Classes.(CurrentClass).SeatCoordinates(:,3)+CabinPos(3)+SeatDim(4); % only z

    end
end

% Rowlogic extracts all window, centre and aisle seats
for Idx = 1:ClassCount
    [ClassData(:,1), ClassData(:,2), ClassData(:,3)] = SeatCoord{Idx,:};
    [Order, OrderY, OrderZ] = obj.RowLogic(ClassData,Arrangement{Idx});
    Seats(Idx,:) = Order;
    SeatsY(Idx,:) = OrderY;
    SeatsZ(Idx,:) = OrderZ;
    FirstXClass(Idx,1) = ClassData(1,2);
    clear ClassData Order OrderY OrderZ
end

%  these are odered acoording to the standard loading of windows-centre-aisle, 2 pax per aisle
OrderedSeatsX = []; OrderedSeatsY = []; OrderedSeatsZ = [];
RevOrderedSeatsX = []; RevOrderedSeatsY = []; RevOrderedSeatsZ = [];

for i = 1:size(Seats,2)
    [SeatsX, SortIdx] = sort(cell2mat(Seats(:,i)));
    OrderedSeatsX = [OrderedSeatsX; SeatsX];
    RevOrderedSeatsX = [RevOrderedSeatsX; flipud(SeatsX)];
    temp = cell2mat(SeatsY(:,i));
    OrderedSeatsY = [OrderedSeatsY; temp(SortIdx)];
    RevOrderedSeatsY = [RevOrderedSeatsY; flipud(temp(SortIdx))];
    temp = cell2mat(SeatsZ(:,i));
    OrderedSeatsZ = [OrderedSeatsZ; temp(SortIdx)];
    RevOrderedSeatsZ = [RevOrderedSeatsZ; flipud(temp(SortIdx))];
end

SeatData = {[OrderedSeatsX OrderedSeatsZ OrderedSeatsY], [RevOrderedSeatsX RevOrderedSeatsZ OrderedSeatsY]};


%% Fuel location
GeometryResults = obj.Controller.getModuleResults('GeometryEstimation');
FuelCG = GeometryResults.FuelGeometric.TotalCG;

%% Run loading for different missions
if nargin < 5
    title = 'Center-of-Gravity shift';
end
if nargin < 4
    nr = 81;
end
CGHandle = obj.Controller.getFigure(nr);
set(CGHandle,'Name',title)
clf
xlabel('CG location from MAC LE [x / MAC]')
ylabel('Aircraft mass [t]')
hold on

% Harmonic mission
Pax = obj.Aircraft.Requirements.Pax;
Cargo = obj.Aircraft.Requirements.CargoMass;
FM = obj.Results.HarmonicMission.FM;
PlotColour  = 'r';

[ContMassesFwd,ContMassesBwd,CargoPosFwd,CargoPosBwd] = obj.PlaceCargo(CargoPosFore,CargoPosAft,Cargo,MaxCargoPerCont,OEM_CG,NoCargoBays);
CargoData = {CargoPosFwd CargoPosBwd ContMassesFwd ContMassesBwd CargoZ};
HarmonicCargoData = CargoData;

if Pax == obj.Aircraft.Requirements.MaxPax
    [CGgroundHarm,CGflyHarm,HarmonicHandle,EndCGHarm,CGFuelFitHarm, CGlimitsHarm] = obj.getLoadingCGRange(OEM,OEM_CG,Pax,Cargo,FM,SeatData,CargoData,FuelCG,CGHandle,PlotColour);
else
    [RndSeatData] = obj.RandomSeating(SeatCoord,Arrangement,Pax);
    [CGgroundHarm,CGflyHarm,HarmonicHandle,EndCGHarm,CGFuelFitHarm, CGlimitsHarm] = obj.getLoadingCGRange(OEM,OEM_CG,Pax,Cargo,FM,RndSeatData,CargoData,FuelCG,CGHandle,PlotColour);
end    

obj.Results.ZFM_CG_Harmonic = obj.Results.ZFM_CG;
CGFuelFit.Harmonic = CGFuelFitHarm;

% Ferry mission
Pax = 0;
Cargo = 0;
FM = obj.Results.FerryMission.FM;
PlotColour  = 'b';

[ContMassesFwd,ContMassesBwd,CargoPosFwd,CargoPosBwd] = obj.PlaceCargo(CargoPosFore,CargoPosAft,Cargo,MaxCargoPerCont,OEM_CG,NoCargoBays);
CargoData = {CargoPosFwd CargoPosBwd ContMassesFwd ContMassesBwd CargoZ};


[CGgroundFerry,CGflyFerry,FerryHandle,~,CGFuelFitFerry, CGlimitsFerry] = obj.getLoadingCGRange(OEM,OEM_CG,Pax,Cargo,FM,SeatData,CargoData,FuelCG,CGHandle,PlotColour);
CGFuelFit.Ferry = CGFuelFitFerry;

% Input Missions

PlotColour  = {'--g' '--k' '--m' '--y'};
for m = 1:length(obj.Aircraft.MissionRequirements.Mission)
    if ~strcmpi(obj.Aircraft.MissionRequirements.Mission{m}.Name,obj.Aircraft.MissionRequirements.HarmSameInputMission)
        Pax = obj.Aircraft.MissionRequirements.Mission{m}.Pax;
        Cargo = obj.Aircraft.MissionRequirements.Mission{m}.CargoMass;
        FM = obj.Results.InputMissions{m}.FM;
        if Pax == obj.Aircraft.Requirements.MaxPax
            [ContMassesFwd,ContMassesBwd,CargoPosFwd,CargoPosBwd] = obj.PlaceCargo(CargoPosFore,CargoPosAft,Cargo,MaxCargoPerCont,OEM_CG,NoCargoBays);
            CargoData = {CargoPosFwd CargoPosBwd ContMassesFwd ContMassesBwd CargoZ};
            [CGgroundInput{m},CGflyInput{m},InputHandle{m},~,CGFuelFitIM, CGlimits] = obj.getLoadingCGRange(OEM,OEM_CG,Pax,Cargo,FM,SeatData,CargoData,FuelCG,CGHandle,PlotColour{m}); 
        else
            [RndSeatData] = obj.RandomSeating(SeatCoord,Arrangement,Pax);
            [ContMassesFwd,ContMassesBwd,CargoPosFwd,CargoPosBwd] = obj.PlaceCargo(CargoPosFore,CargoPosAft,Cargo,MaxCargoPerCont,OEM_CG,NoCargoBays);
            CargoData = {CargoPosFwd CargoPosBwd ContMassesFwd ContMassesBwd CargoZ};
            [CGgroundInput{m},CGflyInput{m},InputHandle{m},~,CGFuelFitIM, CGlimits] = obj.getLoadingCGRange(OEM,OEM_CG,Pax,Cargo,FM,RndSeatData,CargoData,FuelCG,CGHandle,PlotColour{m});
        end
        CGFuelFit.InputMissions{m} = CGFuelFitIM;
    end
end

% extracting the overall AC ground and flying CG shift
obj.Controller.getFigure(nr);
if length(obj.Aircraft.MissionRequirements.Mission) > 1 ...
        || ~strcmpi(obj.Aircraft.MissionRequirements.Mission{1}.Name,obj.Aircraft.MissionRequirements.HarmSameInputMission)
    InputHandleIdxs = find(~cellfun(@isempty,InputHandle));
    tempGround = cell2mat(CGgroundInput(:));
    tempFly = cell2mat(CGflyInput(:));
    CGgroundX = [min([CGgroundHarm(:,1); CGgroundFerry(:,1); tempGround(:,1)]) max([CGgroundHarm(:,1); CGgroundFerry(:,1); tempGround(:,1)])];
    CGflyX = [min([CGflyHarm(:,1); CGflyFerry(:,1); tempFly(:,1)]) max([CGflyHarm(:,1); CGflyFerry(:,1); tempFly(:,1)])];
    CGz = max([max(CGgroundHarm(:,3)) max(CGflyHarm(:,3)) max(CGgroundFerry(:,3)) max(CGflyFerry(:,3)) max(tempGround(:,3)) max(tempFly(:,3))]);
    CGGroundLine = plot(([CGgroundX(1) CGgroundX(1)]-LEMAC(1))/MAC,ylim,'g--',([CGgroundX(2) CGgroundX(2)]-LEMAC(1))/MAC,ylim,'g--');
    CGFlyingLine = plot(([CGflyX(1) CGflyX(1)]-LEMAC(1))/MAC,ylim,'m:',([CGflyX(2) CGflyX(2)]-LEMAC(1))/MAC,ylim,'m:');
    legend([HarmonicHandle FerryHandle InputHandle{InputHandleIdxs(1)} CGGroundLine(1) CGFlyingLine(1)],{'Harmonic Mission','Ferry Mission','InputMissions','Ground CG limit','Flying CG limit'})
else
    CGgroundX = [min([CGgroundHarm(:,1); CGgroundFerry(:,1)]) max([CGgroundHarm(:,1); CGgroundFerry(:,1)])];
    CGflyX = [min([CGflyHarm(:,1); CGflyFerry(:,1)]) max([CGflyHarm(:,1); CGflyFerry(:,1)])];
    CGz = max([max(CGgroundHarm(:,3)) max(CGflyHarm(:,3)) max(CGgroundFerry(:,3)) max(CGflyFerry(:,3))]);
    CGGroundLine = plot(([CGgroundX(1) CGgroundX(1)]-LEMAC(1))/MAC,ylim,'g--',([CGgroundX(2) CGgroundX(2)]-LEMAC(1))/MAC,ylim,'g--');
    CGFlyingLine = plot(([CGflyX(1) CGflyX(1)]-LEMAC(1))/MAC,ylim,'m:',([CGflyX(2) CGflyX(2)]-LEMAC(1))/MAC,ylim,'m:');
    legend([HarmonicHandle FerryHandle CGGroundLine(1) CGFlyingLine(1)],{'Harmonic Mission','Ferry Mission','Ground CG limit','Flying CG limit'})
end
pause(0.001)


CGground = [CGgroundX(1) 0 CGz; CGgroundX(2) 0 CGz];
CGfly = [CGflyX(1) 0 CGz; CGflyX(2) 0 CGz];

MissionCG.Harmonic = CGflyHarm;
MissionCG.Ferry = CGflyFerry;

CGlimits.Harmonic = CGlimitsHarm;
CGlimits.Ferry = CGlimitsFerry;


end

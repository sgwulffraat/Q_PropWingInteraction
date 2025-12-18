function run(obj)
% Run method of the InertiaEstimation module
% Calculates inertia of each component according to their shape assumption

% HARDCODED:
Density = 2810 ;                                                            %%kg/m3 density of al7075t6

% Get Aircraft CG and weight
WeightResults = obj.Controller.getModuleResults('Class2WeightEstimation');
AircraftCG = WeightResults.TotalCGHarmonic ;

%% Fuselage
% Call the fuselage and it's mass
Fuselage = obj.Aircraft.findPart('Fuselage') ;
FuselageMass = WeightResults.Parts.Fuselage.Mass ;

% Calculate fuselage inertia 
I_Fuselage = BodiesOfRevolutionInertia(obj,Fuselage,FuselageMass,AircraftCG) ;

%% Wing
% Call the wing
MainWing = obj.Aircraft.findPart('MainWing');

% Calculate the wing inertia 

if isa(MainWing, 'BoxWing')
    I_MainWing = 0;
    [~,~,~,components] = MainWing.getGeometry;
    for idx = 1:length(components)
        componentInertia = obj.LiftingSurfacesInertia(components{idx},AircraftCG,Density);
        I_MainWing = I_MainWing + componentInertia;
    end
else
    I_MainWing = LiftingSurfacesInertia(obj,MainWing,AircraftCG,Density);
end
 
% Check
% This check can be commented out if LiftingSurfacesInertia is Working
% WingWeight = WeightResults.Parts.MainWing.Mass;
% MainWingCG = WeightResults.Parts.MainWing.CG;
% I_MainWing2 = HTInertia(obj,MainWing,WingWeight,MainWingCG,AircraftCG);
% Check = I_MainWing-I_MainWing2;
 
%% Horizontal Tail %%%
% Check if there is horizontal tail
HTail = obj.Aircraft.findPart('horizontaltail') ;

if ~isempty(HTail)
    HTWeight = WeightResults.Parts.HorizontalStabiliser.Mass ;
    HTCG = WeightResults.Parts.HorizontalStabiliser.CG ;
    % HorizontaltTailInertia2 --> determined with DATCOM, can be removed as
    % soon as LiftingSurfacesInertia is Working
    I_HTail = HTInertia(obj,HTail,HTWeight,HTCG,AircraftCG) ;
    % HorizontalTailInertia2 =  LiftingSurfacesInertia(obj,HTail,AircraftCG,Density);
    % Check2 = HorizontalTailInertia2-HorizontalTailInertia;
else
    I_HTail = zeros(3,3);
end

%% Canard %%%
% check if there is canard
Canard = obj.Aircraft.findPart('canard') ;
if ~isempty(Canard)
    CanardWeight = WeightResults.Parts.FrontStabiliser.Mass ;
    CanardCG = WeightResults.Parts.FrontStabiliser.CG ;
    I_Canard = HTInertia(obj,Canard,CanardWeight,CanardCG,AircraftCG) ;
else
    I_Canard = zeros(3,3);
end

%% Vertical Tail %%%
% check if there is a vertical tail
VTail = obj.Aircraft.findPart('horizontaltail') ;
if ~isempty(VTail)
    VTWeight = WeightResults.Parts.VerticalStabiliser.Mass ;
    VTCG = WeightResults.Parts.VerticalStabiliser.CG ;
    I_VTail = VTInertia(obj,VTail,VTWeight,VTCG,AircraftCG);
else
    I_VTail = zeros(3,3);
end

%% Nacelle %%% 
% Get required data 
Engines = obj.Aircraft.findPart('engine') ;
% Calculate nacelle inertia
I_Nacelles = zeros(3);
NacelleMass = 0;
   for i=1:length(Engines)
       EngineData = WeightResults.Parts.(removeSpaces(Engines{i}.Name));
       NacelleMass = NacelleMass + EngineData.Nacelle.Mass; 
%        [Xnacelle,Ynacelle,Znacelle] = Engines{i}.getGeometry ;
%        % save('nacellepoints.mat','Xnacelle','Ynacelle','Znacelle');
% 
%        I_Nacelle = CalculateNacelleInertia(obj,Xnacelle',Ynacelle',Znacelle',NacelleMass,AircraftCG) ;
%        I_Nacelles = I_Nacelles+I_Nacelle ;
% 
%    end
   end
   
%% Landing Gear 

% Get weight and CG results from Class25WeightEstimation module
MainGear1Weight = WeightResults.Parts.MainGear1.Mass ;
MainGear1CG = WeightResults.Parts.MainGear1.CG ;
MainGear2Weight = WeightResults.Parts.MainGear2.Mass ;
MainGear2CG = WeightResults.Parts.MainGear2.CG ;
NoseGearWeight = WeightResults.Parts.NoseGear.Mass ;
NoseGearCG = WeightResults.Parts.NoseGear.CG ;

% Calculate the inertia
MainLandingGear1Inertia = PointMassInertia(obj,MainGear1Weight,MainGear1CG,AircraftCG) ;
MainLandingGear2Inertia = PointMassInertia(obj,MainGear2Weight,MainGear2CG,AircraftCG);
NoseLandingGearInertia = PointMassInertia(obj,NoseGearWeight,NoseGearCG,AircraftCG) ;

I_LandingGear = NoseLandingGearInertia+MainLandingGear1Inertia+MainLandingGear2Inertia ;

%% Engine&starter&controls
I_Engines = 0;
 for i=1:length(Engines)
    EngineData = WeightResults.Parts.(removeSpaces(Engines{i}.Name));

    % NOTE that the total engine inertia depends on the indiviual masses
       % and cgs of the engine components
       EngineComponentIDs = fieldnames(EngineData);
       NumberOfEngineComponents = length(EngineComponentIDs);
       % Determine the Inertia of all engine components
       I_Engine = 0; % Reset engine inertia
       for j = 1:NumberOfEngineComponents
           EngineComponent              = EngineData.(EngineComponentIDs{j});
           EngineComponentWeight        = EngineComponent.Mass + NacelleMass/NumberOfEngineComponents;
           EngineComponentCG            = EngineComponent.CG;
           I_EngineComponent{j}{:,:}    = PointMassInertia(obj,EngineComponentWeight,EngineComponentCG,AircraftCG);
           % Update inertia of one engine
           I_Engine                     = I_Engine + I_EngineComponent{j}{:,:};
       end
       % Update inertia of all engines
       I_Engines = I_Engines + I_Engine;
end

%% Other items
% Systems
I_Systems = obj.getSystemInertia(WeightResults);

% Operational Items 
I_OperationalItems = obj.getOperationalItemsInertia(WeightResults);

% Furnishing 
FurnishingWeight = WeightResults.Parts.Furnishing.Mass;
FurnishingCG = WeightResults.Parts.Furnishing.CG;
I_Furnishing = PointMassInertia(obj,FurnishingWeight,FurnishingCG,AircraftCG);

% Sum into one contribution
I_Other = I_Systems + I_OperationalItems + I_Furnishing;

% Fuel
totalFuelMass = WeightResults.HarmonicMission.FM;
if isa(MainWing, 'BoxWing')
    [~,~,~,components] = MainWing.getGeometry;
    maxVolumetricFuelMass = 0;
    for idx = 1:length(components)
        if isa(components{idx}, 'Wing') && components{idx}.FuelTank.HasTank
            maxVolumetricFuelMass = maxVolumetricFuelMass + components{idx}.FuelTank.Mass;
        end
    end
    I_Fuel = 0;
    scalingFactor = totalFuelMass / maxVolumetricFuelMass;
    for idx = 1:length(components)
        if isa(components{idx}, 'Wing') && components{idx}.FuelTank.HasTank
            maxMass = components{idx}.FuelTank.Mass;
            fuelInertia = getFuelInertia(obj,components{idx},maxMass*scalingFactor,AircraftCG);
            I_Fuel = I_Fuel + fuelInertia;
        end
    end
else
    I_Fuel = getFuelInertia(obj,MainWing,totalFuelMass,AircraftCG);
end

% Payload
[I_Pax,I_Cargo] = obj.getPayloadInertia(WeightResults);

%% Total Aircraft Inertia
I_OEM = I_Fuselage+I_MainWing+I_HTail+I_Canard+I_VTail+I_Nacelles+...
    I_LandingGear+I_Engines+I_Systems+I_OperationalItems+I_Furnishing;
I_ZFM = I_OEM + I_Pax+I_Cargo;
I_MTOM = I_ZFM + I_Fuel;

% outputs of inertia estimation module
obj.Results.OEM = I_OEM;
obj.Results.ZFM = I_ZFM;
obj.Results.MTOM = I_MTOM;

%% Plot contributions
% Sum contributions for OEW Inertia
I_OEW = I_Fuselage+I_MainWing+I_HTail+I_Canard+I_VTail+I_Nacelles+...
    I_LandingGear+I_Engines+I_Systems+I_OperationalItems+I_Furnishing;

% Set-up contributions to MTOM Inertia
y1 = [I_OEW(1,1) I_Pax(1,1) I_Cargo(1,1) I_Fuel(1,1)
	I_OEW(2,2) I_Pax(2,2) I_Cargo(2,2) I_Fuel(2,2)
	I_OEW(3,3) I_Pax(3,3) I_Cargo(3,3) I_Fuel(3,3)
	I_OEW(1,2) I_Pax(1,2) I_Cargo(1,2) I_Fuel(1,2)
    I_OEW(2,3) I_Pax(2,3) I_Cargo(2,3) I_Fuel(2,3)
	I_OEW(1,3) I_Pax(1,3) I_Cargo(1,3) I_Fuel(1,3)];

% Set-up contributions to EOM
y2 = [I_Fuselage(1,1) I_MainWing(1,1) I_HTail(1,1) I_VTail(1,1) I_Nacelles(1,1) I_Engines(1,1) I_LandingGear(1,1) I_Other(1,1)
    I_Fuselage(2,2) I_MainWing(2,2) I_HTail(2,2)  I_VTail(2,2) I_Nacelles(2,2) I_Engines(2,2) I_LandingGear(2,2) I_Other(2,2)
    I_Fuselage(3,3) I_MainWing(3,3) I_HTail(3,3)  I_VTail(3,3) I_Nacelles(3,3) I_Engines(3,3) I_LandingGear(3,3) I_Other(3,3)
    I_Fuselage(1,2) I_MainWing(1,2) I_HTail(1,2)  I_VTail(1,2) I_Nacelles(1,2) I_Engines(1,2) I_LandingGear(1,2) I_Other(1,2)
    I_Fuselage(2,3) I_MainWing(2,3) I_HTail(2,3)  I_VTail(2,3) I_Nacelles(2,3) I_Engines(2,3) I_LandingGear(2,3) I_Other(2,3)
    I_Fuselage(1,3) I_MainWing(1,3) I_HTail(1,3)  I_VTail(1,3) I_Nacelles(1,3) I_Engines(1,3) I_LandingGear(1,3) I_Other(1,3)];
    
% Create Figure
h = obj.Controller.getFigure(51);
set(h,'Name','Inertia Estimation')
subplot(1,2,1);
% color1 = {'b' 'r' 'g' 'c'};
bar(y1,'stacked');
title('Inertia Breakdown Harmonic Mission MTOM');
axis([0 7 min(I_MTOM(:)) 1.1*max(I_MTOM(:))]);
set(gca,'xticklabel',{'Ixx', 'Iyy', 'Izz', 'Ixy', 'Iyz', 'Ixz'});
legend('OEW','Pax','Cargo','Fuel');
ylabel('[kg*m^2]');

subplot(1,2,2);
bar(y2,'stacked');
title('Inertia Breakdown EOM');
axis([0 7 min(I_MTOM(:)) 1.1*max(I_MTOM(:))]);
set(gca,'xticklabel',{'Ixx', 'Iyy', 'Izz', 'Ixy', 'Iyz', 'Ixz'});
legend('Fuselage','MainWing','HTail','VTail','Nacelles','Engines','Landing Gear','Other');
ylabel('[kg*m^2]');

PlotTool.addPlot(h,'Inertia Breakdown ',class(obj));


run@AnalysisModule(obj)
end

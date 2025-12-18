function designData(obj)
%This file loads the parameters needed from the designed aircraft. These
%are saved in obj.DataSets

%NB: The more fields are filled in the better will be our cost estimation!

%% Make array with values of parameters from aircraftDB.xls with values of aircraft under consideration
%Make initial array to store data of aircraft considered = design aircraft
designWing = zeros(1,size(obj.DataSets.aircraftWing,2));        %array for design wing
designFrontWing = zeros(1,size(obj.DataSets.aircraftWing,2));   %array for design front wing (= type wing), for boxwing
designRearWing = zeros(1,size(obj.DataSets.aircraftWing,2));    %array for design rear wing (= type wing), for boxwing
designConnector = zeros(1,size(obj.DataSets.aircraftVT,2));     %array for design connector wing (= type VT), for boxwing
designVT = zeros(1,size(obj.DataSets.aircraftVT,2));            %array for design VT
designHT = zeros(1,size(obj.DataSets.aircraftHT,2));            %array for design HT
designCanard = zeros(1,size(obj.DataSets.aircraftHT,2));        %array for design canard (= type HT), for TSA & Canard
designEngine = zeros(1,size(obj.DataSets.aircraftEngine,2));    %array for design engine
designFuselage = zeros(1,size(obj.DataSets.aircraftFuselage,2));%array for design fuselage
designNoseGear = zeros(1,size(obj.DataSets.aircraftGear,2));    %array for design nose gear
designMainGear = zeros(1,size(obj.DataSets.aircraftGear,2));    %array for design main gear
designOther = zeros(1,size(obj.DataSets.aircraftOther,2));      %array for design other

% Get data and results from other modules
if ~isempty(obj.Controller.getModuleResults('Cabinconfigurator'))
    Cabinconfiguratorresults = obj.Controller.getModuleResults('Cabinconfigurator');
    NoS = Cabinconfiguratorresults.Number_of_passengers_placed; %Number of passengers [-]
else
    NoS = obj.Controller.Aircraft.Requirements.Pax;
end
WeightResults = obj.Controller.getModuleResults('Class25WeightEstimation');     %Get all weights results
PerformanceResults = obj.Controller.getModuleResults('PerformanceEstimation');  %Get all performance results
EngineResults = obj.Controller.getModuleResults('EngineModel');                 %Get all engine results
CG = WeightResults.HarmonicMission.CG;      %Coordinates of centre of gravity

%% Get data and store it in array similar to input aircraft database
% -1 means no data available, will not be used in: regressionModel.m
% 0 means no numeric value, but need to be kept
% Note that units should be converted to those in the input aircraft
% database

%Wing
if ~strcmp(obj.Aircraft.Type, 'Prandtl')
    WingPart = obj.Aircraft.findPart('MainWing');
    designWing(1,1) = 0;                                        %Name, Keep value zero
    designWing(1,2) = 0;                                        %List Price, Keep value zero  [US$]
    designWing(1,3) = PerformanceResults.CruiseLD;              %L/D cruise [-]
    designWing(1,4) = -1;                                       %Clmax take-off [-]
    designWing(1,5) = -1;                                       %Clmax landing [-]
    designWing(1,6) = 1e3*WingPart.getFuelVolume;               %Total tank volume (m^3 to L) [liters]
    designWing(1,7) = WingPart.planform;                        %Wing area [m^2]
    designWing(1,8) = WingPart.Span;                            %Wing span [m]
    designWing(1,9) = WingPart.Span^2 / WingPart.planform;      %Wing aspect ratio [-]
    designWing(1,10) = prod(WingPart.Tapers);                   %Wing taper overall = product of inner and outer wing taper [-]
    designWing(1,11) = WingPart.RootChord;                      %Wing root chord lenght [m]
    designWing(1,12) = mean(WingPart.Sweeps(0.25));             %Wing 1/4 chord sweep = average of inner and outer wing [degrees]
    designWing(1,13) = -1;                                      %Wing root LE x-position [% fuselage length]
    designWing(1,14) = -1;                                      %Wing root LE z-position [% fuselage length]
    designWing(1,15) = 100*WingPart.SectionPositions(2);        %Wing kink location, spanwise (converted to %) [% of span]
    designWing(1,16) = -1;                                      %Wing kink loaction, chordwise [% of span]
    obj.DataSets.designWing = designWing;                       %Save Wing
end

%Boxwing
if strcmp(obj.Aircraft.Type, 'Prandtl')
    BoxwingPart = obj.Aircraft.findPart('BoxWing');                     %make variable to handle boxwing
    FrontWing_LE = BoxwingPart.FrontWing.getPosOnLeadingEdge(1);        %Coordinates of LE of front wing tip
    FrontWing_TE = BoxwingPart.FrontWing.getPosOnTrailingEdge(1);       %Coordinates of TE of front wing tip
    FrontWing_mid = FrontWing_LE + 0.5*(FrontWing_TE - FrontWing_LE);   %Coordinates of center of front wing tip    
    RearWing_LE = BoxwingPart.RearWing.getPosOnLeadingEdge(1);          %Coordinates of LE of rear wing tip
    RearWing_TE = BoxwingPart.RearWing.getPosOnTrailingEdge(1);         %Coordinates of TE of rear wing tip
    RearWing_mid = RearWing_LE + 0.5*(RearWing_TE - RearWing_LE);       %Coordinates of center of rear wing tip  
    ConnHeight = abs(RearWing_mid(3) - FrontWing_mid(3));               %Height of the connector [m]
    ConnDepth = abs(RearWing_mid(1) - FrontWing_mid(1));                %Depth of the connector [m]
    TipChordFront = BoxwingPart.FrontWing.RootChord * BoxwingPart.FrontWing.Tapers; %Chord length of Front wing tip [m]
    TipChordRear = BoxwingPart.RearWing.RootChord * BoxwingPart.RearWing.Tapers;    %Chord length of Rear wing tip [m]
    ConnTaper = TipChordRear/TipChordFront;                             %Taper ratio of connector [-]
    ConnPlanform = 0.5*(TipChordFront + TipChordRear) * ConnHeight;     %Connector planform [m^2]
    ConnSweep = atand(ConnDepth/ConnHeight);                            %1/4 chord sweep (assumes taper = 1) [degrees]
    %front wing = wing type
    designFrontWing(1,1) = 0;                                   %Name, Keep value zero
    designFrontWing(1,2) = 0;                                   %List Price, Keep value zero [US$]
    designFrontWing(1,3) = PerformanceResults.CruiseLD;         %L/D cruise
    designFrontWing(1,4) = -1;                                  %Clmax take-off (should be in PerformanceResults)
    designFrontWing(1,5) = -1;                                  %Clmax landing (should be in PerformanceResults)
    designFrontWing(1,6) = 1e3*BoxwingPart.FrontWing.getFuelVolume; %Total tank volume (m^3 to L)
    designFrontWing(1,7) = BoxwingPart.FrontWing.planform;      %Boxwing area
    designFrontWing(1,8) = BoxwingPart.FrontWing.Span;          %Boxwing span
    designFrontWing(1,9) = BoxwingPart.FrontWing.Span^2 / BoxwingPart.FrontWing.planform;   %Boxwing aspect ratio
    designFrontWing(1,10) = prod(BoxwingPart.FrontWing.Tapers); %Boxwing taper overall = product of inner and outer Boxwing taper
    designFrontWing(1,11) = BoxwingPart.FrontWing.RootChord;    %Boxwing root chord lenght
    designFrontWing(1,12) = mean(BoxwingPart.FrontWing.Sweeps(0.25)); %Boxwing 1/4 chord sweep = average of inner and outer Boxwing
    designFrontWing(1,13) = -1;                                 %Boxwing root LE x-position [% fuselage length]
    designFrontWing(1,14) = -1;                                 %Boxwing root LE z-position [% fuselage length]
    designFrontWing(1,15) = 100*BoxwingPart.FrontWing.SectionPositions(2);%Boxwing kink location, spanwise (converted to %) [% of span]
    designFrontWing(1,16) = -1;                                 %Boxwing kink loaction, chordwise
    %rear wing = wing type
    designRearWing(1,1) = 0;                                    %Name, Keep value zero
    designRearWing(1,2) = 0;                                    %List Price, Keep value zero [US$]
    designRearWing(1,3) = PerformanceResults.CruiseLD;          %L/D cruise [-]
    designRearWing(1,4) = -1;                                   %Clmax take-off [-]
    designRearWing(1,5) = -1;                                   %Clmax landing [-]
    designRearWing(1,6) = 1e3*BoxwingPart.RearWing.getFuelVolume;   %Total tank volume (m^3 to L) [liters]
    designRearWing(1,7) = BoxwingPart.RearWing.planform;        %Boxwing area [m^2]
    designRearWing(1,8) = BoxwingPart.RearWing.Span;            %Boxwing span  [m]
    designRearWing(1,9) = BoxwingPart.RearWing.Span^2 / BoxwingPart.RearWing.planform;   %Boxwing aspect ratio  [-]
    designRearWing(1,10) = prod(BoxwingPart.RearWing.Tapers);   %Boxwing taper overall = product of inner and outer Boxwing taper  [-]
    designRearWing(1,11) = BoxwingPart.RearWing.RootChord;      %Boxwing root chord lenght  [m]
    designRearWing(1,12) = mean(BoxwingPart.RearWing.Sweeps(0.25));   %Boxwing 1/4 chord sweep = average of inner and outer Boxwing 
    designRearWing(1,13) = -1;                                  %Boxwing root LE x-position [% fuselage length]
    designRearWing(1,14) = -1;                                  %Boxwing root LE z-position [% fuselage length]
    designRearWing(1,15) = 100*BoxwingPart.RearWing.SectionPositions(2); %Boxwing kink location, spanwise (converted to %) [% of span]
    designRearWing(1,16) = -1;                                  %Boxwing kink loaction, chordwise
    %connector = VT type
    designConnector(1,1) = 0;                                   %Name
    designConnector(1,2) = 0;                                   %ListPrice [US$]
    designConnector(1,3) = ConnPlanform;                        %Area [m^2]
    designConnector(1,4) = obj.Aircraft.Parts.MainWing.WingDistance(1,3);   %Height of the connector [m]
    designConnector(1,5) = ConnHeight^2/ConnPlanform;           %AR
    designConnector(1,6) = ConnTaper;                           %Taper = Ctip,rear/Ctip,front [-]                                
    designConnector(1,7) = ConnSweep;                           %1/4 chord Sweep [degree]
    designConnector(1,8) = -1;                                  %Control volume, not applicable for connector
    designConnector(1,9) = -1;                                  %T-tail? No for connector
    %save the design data
    obj.DataSets.designFrontWing = designFrontWing;             %Save FrontWing
    obj.DataSets.designRearWing = designRearWing;               %Save RearWing
    obj.DataSets.designConnector = designConnector;             %Save Connector
end

%VT 
if strcmp(obj.Aircraft.Type, 'Conventional') || strcmp(obj.Aircraft.Type, 'ThreeSurface') || strcmp(obj.Aircraft.Type, 'Canard')
    VTPart = obj.Aircraft.findPart('VerticalTail'); %Conventional, TSA, Canard
else %for BWB and Prandtl plane --> have 2 VTs, refer to first of them since both are equal
    VTPart = obj.Aircraft.findPart('VerticalTail'); %PP, BWB 
    VTPart = VTPart{1,1}; %have 2 fins, refer to the first
end
designVT(1,1) = 0;                                          %Name
designVT(1,2) = 0;                                          %ListPrice [US$]
designVT(1,3) = VTPart.planform;                            %Area [m^2]
designVT(1,4) = VTPart.Span;                                %Span = height [m]
designVT(1,5) = VTPart.Span^2 / VTPart.planform;            %AR [-]
designVT(1,6) = VTPart.Tapers;                              %Taper [-]
designVT(1,7) = VTPart.Sweeps(0.25);                              %1/4 chord Sweep [degree]
designVT(1,8) = -1;                                         %Volume coefficient [-]
designVT(1,9) = -1;                                         %T-tail?
obj.DataSets.designVT = designVT;                           %Save VT

%HT
if strcmp(obj.Aircraft.Type, 'Conventional') || strcmp(obj.Aircraft.Type, 'ThreeSurface')
    HTPart = obj.Aircraft.findPart('HorizontalTail');
    [macHTcoord,x,y,z] = HTPart.meanAeroChord;
    macHTcoordX = x(1) + 0.25*(x(2)-x(1));
    lHT = macHTcoordX - CG(1);
    %lHT = 1;
    CvHT = (lHT*HTPart.planform)/(WingPart.meanAeroChord*WingPart.planform);
    designHT(1,1) = 0;                                          %Name
    designHT(1,2) = 0;                                          %ListPrice [US$]
    designHT(1,3) = HTPart.planform;                            %Area [m^2]
    designHT(1,4) = HTPart.Span;                                %Span [m]
    designHT(1,5) = HTPart.Span^2 / HTPart.planform;            %AR [-]
    designHT(1,6) = HTPart.Tapers;                              %Taper [-]
    designHT(1,7) = HTPart.Sweeps(0.25);                              %1/4 chord Sweep [degree]
    designHT(1,8) = CvHT;                                       %Control volume [-]
    obj.DataSets.designHT = designHT;                           %Save HT
end

%Canard (NB: said is same type as HT)
if strcmp(obj.Aircraft.Type, 'Canard') || strcmp(obj.Aircraft.Type, 'ThreeSurface')
    CanardPart = obj.Aircraft.findPart('Canard');
    designCanard(1,1) = 0;                                      %Name
    designCanard(1,2) = 0;                                      %ListPrice [US$]
    designCanard(1,3) = CanardPart.planform;                    %Area [m^2]
    designCanard(1,4) = CanardPart.Span;                        %Span [m]
    designCanard(1,5) = CanardPart.Span^2 / CanardPart.planform;%AR [-]
    designCanard(1,6) = CanardPart.Tapers;                      %Taper [-]
    designCanard(1,7) = CanardPart.Sweeps(0.25);                      %1/4 chord Sweep [degree]
    designCanard(1,8) = -1;                                     %Control volume, [-]
    obj.DataSets.designCanard = designCanard;                   %Save Canard
end

%Engine, per engine
EnginePart = obj.Aircraft.findPart('Engine');
EngineName = strrep(EnginePart{1,1}.Name,'-','');               %In EnginePart name is 'CFM56-1' and in obj.Aircraft.Parts it is 'CFM561' (example)
designEngine(1,1) = 0;                                          %Name
designEngine(1,2) = 0;                                          %List Price [US$]
designEngine(1,3) = size(EnginePart,2);                         %Number of engines [-]
designEngine(1,4) = (EnginePart{1,1}.Thrust / 1000);            %Static thrust per engine [kN]
designEngine(1,5) = WeightResults.Parts.(EngineName).Mass;      %Weight of the engine [kg]
designEngine(1,6) = EnginePart{1,1}.Length;                     %Length of the engine [m]
designEngine(1,7) = EnginePart{1,1}.Diameter;                   %Diameter of the engine [m]
obj.DataSets.designEngine = designEngine;                       %Save Engine

%Fuselage
FuselagePart = obj.Aircraft.findPart('Fuselage');
designFuselage(1,1) = 0;                                        %Name
designFuselage(1,2) = 0;                                        %List Price [US$]
designFuselage(1,3) = FuselagePart.Length;                      %Fuselage length [m]
designFuselage(1,4) = FuselagePart.Diameter;                    %Fuselage height [m]
designFuselage(1,5) = FuselagePart.Diameter;                    %Fuselage width [m]
obj.DataSets.designFuselage = designFuselage;                   %Save Fuselage

%NoseGear
%NB: Need to make distinction between nose and main landing gear since
%Initiator makes an object for each individual landing gear.
GearPart = obj.Aircraft.findPart('Landinggear');
NoGears = size(GearPart,2);                                     %Number of gears (nose and main)
NoseGearPart = GearPart{1,NoGears};                             %Nose gear is always last part in cell array
designNoseGear(1,1) = 0;                                        %Name, Keep value zero
designNoseGear(1,2) = 0;                                        %List Price [US$]
designNoseGear(1,3) = NoseGearPart.NRows * NoseGearPart.NWheelsPerRow;  %Number of wheels on gear component [-]
designNoseGear(1,4) = -1;                                       %Number of struts main gear, not relevant for nose gear, hence -1 [-]
obj.DataSets.designNoseGear = designNoseGear;                   %Save nose gear

%MainGear, per main gear
MainGearPart = GearPart{1,1};                                   %Main gear is alway first
designMainGear(1,1) = 0;                                        %Name, Keep value zero
designMainGear(1,2) = 0;                                        %List Price [US$]
designMainGear(1,3) = MainGearPart.NRows * MainGearPart.NWheelsPerRow;  %Number of wheels per main gear component (later we multiply with amount of main gears)
designMainGear(1,4) = NoGears - 1;                              %Number of struts main gear
obj.DataSets.designMainGear = designMainGear;                   %Save main gear

%Other
designOther(1,1) = 0;                                           %Name, keep value zero
designOther(1,2) = 0;                                           %List Price [US$]
designOther(1,3) = WeightResults.HarmonicMission.PLM;           %Payload mass, MTOM range [kg]
designOther(1,4) = m2ft(obj.Aircraft.Requirements.Altitude);    %Cruise altitude (convert from m to feet) [feet]
designOther(1,5) = obj.Aircraft.Requirements.CruiseMach;        %Cruise Mach number [-]
designOther(1,6) = obj.Aircraft.Requirements.Range;             %Range maximum payload mass [nm]
designOther(1,7) = PerformanceResults.CD0Cruise;                %CD0 clean [-]
designOther(1,8) = WeightResults.HarmonicMission.MTOM;                    %Maximum Take-off mass [kg]
designOther(1,9) = WeightResults.HarmonicMission.OEM;                     %Operational Empty mass [kg]
designOther(1,10) = WeightResults.HarmonicMission.MLM;                    %Maximum Landing mass [kg]
designOther(1,11) = WeightResults.HarmonicMission.ZFM;                    %Maximum zero fuel mass [kg]
designOther(1,12) = -1;                                         %Maximum payload fuel mass [kg]
designOther(1,13) = obj.Aircraft.Requirements.TakeOffDistance;  %Take-off distance [m]
designOther(1,14) = obj.Aircraft.Requirements.LandingDistance;  %Landing distance [m]
if isfield(obj.Aircraft.Requirements,'MaxTakeoffLandingAltitude') == 1   %Maximum take-off and landing altitude, (optional input requirement)
    designOther(1,15) = obj.Aircraft.Requirements.MaxTakeoffLandingAltitude;  
else
    designOther(1,15) = -1;
end
designOther(1,16) = EngineResults.CruiseSFC;                    %Specific fuel consumption in cruise [gr/kW/hr}
designOther(1,17) = -1;                                         %Specific fuel consumption in loiter (Initiator assumes equal to cruise, but is not valid) [gr/kW/hr}
designOther(1,18) = -1;                                         %Rotation speed (V2) [kts]
designOther(1,19) = -1;                                         %Approach speed [kts]
designOther(1,20) = -1;                                         %Year of initial service [year]
designOther(1,21) = NoS;                                        %Two class seating capacity (NB: Initiator 1 class configuration) [-]
designOther(1,22) = WeightResults.HarmonicMissionPax.Mass;          %weight of passengers in two class seating configuration [kg]
obj.DataSets.designOther = designOther;                         %Save other

end


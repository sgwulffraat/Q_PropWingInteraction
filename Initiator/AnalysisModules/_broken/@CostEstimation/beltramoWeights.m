function beltramoWeights(obj)
%{
This script calculates addidional weights needed for RC according to Beltramo method
Some additional comments:
- Beltramo uses the emperical system
- Some information is required which is not provided by Initiator, such as
the type of thrust reverses. This information is user input.
- Weight for different landing gear components are not available as well.
Therefore the weights are calculate using another part of the Beltramo
method. Their ratio w.r.t total landing gear weight is used to determine
the weights of the design aircraft's landing gear.

%}

%% Load data needed
WeightResults = obj.Controller.getModuleResults('Class25WeightEstimation');
%Wings
if strcmp(obj.Aircraft.Type, 'Prandtl')
    WingPart = obj.Aircraft.findPart('BoxWing');
else
    WingPart = obj.Aircraft.findPart('MainWing');
end
%HT
if strcmp(obj.Aircraft.Type, 'Conventional') || strcmp(obj.Aircraft.Type, 'ThreeSurface')
    HTPart = obj.Aircraft.findPart('HorizontalTail');
end
%Canard
if strcmp(obj.Aircraft.Type, 'ThreeSurface') || strcmp(obj.Aircraft.Type, 'Canard')
    CanardPart = obj.Aircraft.findPart('Canard');
    CanardName = strrep(CanardPart.Name,'-','');   %remove '-'
    CanardName = strrep(CanardName,' ','');        %remove ' '
end
%VT
if strcmp(obj.Aircraft.Type, 'Conventional') || strcmp(obj.Aircraft.Type, 'ThreeSurface') || strcmp(obj.Aircraft.Type, 'Canard')
    VTPart = obj.Aircraft.findPart('VerticalTail');
end
EnginesPart = obj.Aircraft.findPart('Engine');
EnginesPart = EnginesPart{1,1};
EngineName = strrep(EnginesPart.Name,'-','');   %remove '-'
ACdesign = obj.DataSets.ACdesign;

%% conversion functions
ft2m = @(l) l.*0.3048;          %feet to meter
m2ft = @(l) l./0.3048;          %meter to feet
m2inch = @(l) l.*39.3701;       %meter to inch
inch2m = @(l) l./39.3701;       %inch to meter
sm2sft = @(a) a.*10.76;         %meter^2 to feet^2
sft2sm = @(a) a./10.76;         %feet^2 to meter^2
ms2kts = @(v) v.*1.94384449;    %m/s to knots
kts2ms = @(v) v./1.94384449;    %knots to m/s
kg2lbs = @(w) w.*2.20462;       %kilogram to pounds
lbs2kg = @(w) w./2.20462;       %pounds to kilogram
km2nm = @(l) l.*0.539957;       %kilometer to nautical mile
nm2km = @(l) l./0.539957;       %nautical mile to kilometer
l2gal = @(i) i.*0.264172;       %liter to gallon
gal2l = @(i) i./0.264172;       %gallon to liter
N2lb = @(f) f.*0.22481;         %newtorn to pound force
lb2N = @(f) f./0.22481;         %pound force to newton

%% Input values
%Aircraft type
MTOW = kg2lbs(WeightResults.HarmonicMission.MTOM);    %maximum take-off weight [lbs]
if MTOW > 110000                            %in pounds MTOW
    ACtype = 1;                             %medium or large commercial a/c
else
    ACtype = 2;                             %small commercial a/c
end
% if strcmp(EnginesPart.Location,'Main Wing') || strcmp(EnginesPart.Location,'FrontWing')
%     tailengine = 0;                         %Does a/c have a tail mounted engine?
% else 
%     tailengine = 1;
% end
tailengine = 0;
Type_rev_noz = ACdesign.TypeThrustRev;      %Type of thrust reverse used on engines
        % 1 = Cascade or Target reverser with translating sleeve
        % 2 = Simple Target Type reverser with separate flow exhaust nozzle
        % 3 = Simplet Target type reverser with mixed flw exhaust nozzle
        % 4 = Separate flow engine exhaust system without thrust reverser
        % 5 = Short duct engine exhaust system without thrust reverser
Auto_throttle = ACdesign.AutoThrottle;      %Engine has auto throttle? 0 = no, 1 = yes

%Wing
span = m2ft(WingPart.Span);                 %Wing span in ft
Lw = 0.5*span;                              %Length of one wing in ft

%Nacelle
Le = m2inch(EnginesPart.Length);            %Length of the engine

%Propulsion
Lftr = 0.1*Le;                              %Length of the fan thrust reverser, assume 10% of engine length
Lpex = 0.2*Le;                              %Length of primary exhaust nozzle, assume 20% of engine length
T = N2lb(EnginesPart(1,1).Thrust);          %Engine thrust, used  static engine thrust = max thrust
Tftr = 0.20*T;                              %Fan thrust reverser force , assume 20% (Tftr + Tptr =75% based on discussion on airliners.net.)
Tptr = 0.55*T;                              %Exaust reverser and nozzles thrust reverse force, assume 55%

%keep
Ne = length(EnginesPart);                   %Number of engines
if ~isempty(obj.Controller.getModuleResults('Cabinconfigurator'))
    Cabinconfiguratorresults = obj.Controller.getModuleResults('Cabinconfigurator');
    NoS = Cabinconfiguratorresults.Number_of_passengers_placed; %Number of passengers [-]
else
    NoS = obj.Controller.Aircraft.Requirements.Pax;
end
Nft = 4;                                    %Amount of fuel tanks, assume 4. Could be more or less.
Le = m2inch(EnginesPart.Length);            %Length of the engine
De = m2inch(EnginesPart.Diameter);          %Diameter of the engine
Lc = 0.7*Le;                                %Length of the cowl = 70% engine length
Dc = De;                                    %Diameter of the cowl = engine diameter
Lf = 0.2*Lc;                                %Length of the fan, assume 20% length of engine --> ???
Df = 0.6*De;                                %Fan diameter (inches) (assume is 80% of engine diamter) --> ???
Li = 0.2*Le;                                %Length of lip to engine front face, assume 20% of engine length = length cowl --> ???
Lfex = 0.4*Le;                              %Length fan exhaust ducting including bifurcated ducts and outer cowl, assume 40% engine length --> ???
Wdem = kg2lbs(WeightResults.Parts.(EngineName).Mass); %Weight of demountable engine
Lpy = 0.2*Le;                               %Length of pylon, assume as long as engine it self, though shifted
Hpy = 0.25*Dc;                              %Height of the pylon, assume it is 25% of the engine cowl diamter
Spy = 2*(Lpy*Hpy)*1.2*0.0069444;                      %Surface of pylon, assume it is height times length, that both sides, plus 20% extra
Ipy = (Wdem*Lpy)/(Hpy*Spy);                 %Weight index of the pylon
Ic = (1.316 + 0.0125*Df)*Li*Df + Lf*Df + (1.316 + 0.0191*Df)*Lfex/Df + Lc*Dc; %Weight index of nacelle cowl
Dt = 0.75*De;                               %Tail mounted engine diameter, assume 25% of normal engine diameter

%% Weights
%per configuration
if strcmp(obj.Aircraft.Type, 'Conventional')
    Wwing = kg2lbs(WeightResults.Parts.MainWing.Mass);          %Normal wing weight [lbs]
    Wtail = kg2lbs(WeightResults.Parts.HorizontalStabiliser.Mass + WeightResults.Parts.VerticalStabiliser.Mass);    %Tail is VT and HT combined [lbs]
    Wcanard = 0;
    Wfuselage = kg2lbs(WeightResults.Parts.Fuselage.Mass);      %Fuselage weight [lbs]
elseif strcmp(obj.Aircraft.Type, 'ThreeSurface')
    Wwing = kg2lbs(WeightResults.Parts.MainWing.Mass);          %Normal wing weight [lbs]
    Wtail = kg2lbs(WeightResults.Parts.HorizontalStabiliser.Mass + WeightResults.Parts.VerticalStabiliser.Mass); %Tail mass [lbs]
    Wcanard = kg2lbs(WeightResults.Parts.(CanardName).Mass);   	%Canard mass [lbs]
    Wfuselage = kg2lbs(WeightResults.Parts.Fuselage.Mass);      %Fuselage weight [lbs]
elseif strcmp(obj.Aircraft.Type, 'BlendedWing')
    Wwing = kg2lbs(WeightResults.Parts.MainWing.Mass);          %Normal wing weight [lbs]
    Wtail = kg2lbs(WeightResults.Parts.FirstFin.Mass);          %take one tail, multiply by two later
    Wcanard = 0;
    Wfuselage = kg2lbs(WeightResults.Parts.Fuselage.Mass);      %Fuselage weight [lbs]
elseif strcmp(obj.Aircraft.Type, 'Prandtl')
    WwingFront = kg2lbs(WeightResults.Parts.FrontWing.Mass);    %Prandtl plane wing weight [lbs]
    WwingRear = kg2lbs(WeightResults.Parts.RearWing.Mass);      %Prandtl plane wing weight [lbs]
    Wtail = kg2lbs(WeightResults.Parts.FirstFin.Mass);          %take one tail, multiply by two later
    Wcanard = 0;
    Wfuselage = kg2lbs(WeightResults.Parts.Fuselage.Mass);      %Fuselage weight [lbs]
    Wconnectors = kg2lbs(WeightResults.Parts.MainWingConnector.Mass); %Main wing connector mass [lbs] (at this point W = 0 kg, only dimensions)
elseif strcmp(obj.Aircraft.Type, 'Canard')
    Wwing = kg2lbs(WeightResults.Parts.MainWing.Mass);          %Normal wing weight [lbs]
    Wtail = kg2lbs(WeightResults.Parts.VerticalStabiliser.Mass);%Tail mass [lbs]
    Wcanard = kg2lbs(WeightResults.Parts.FrontStabiliser.Mass);	%Mass of canard [lbs]
    Wfuselage = kg2lbs(WeightResults.Parts.Fuselage.Mass);      %Fuselage weight [lbs]
end

%Landing gear, same for all configurations
Wgear = kg2lbs(WeightResults.Parts.MainGear1.Mass + WeightResults.Parts.MainGear2.Mass + ...
    WeightResults.Parts.NoseGear.Mass); 	%Total weight of design landing gear [lbs]
if ACtype == 1
    Wgear_tempBel = 0.0440*MTOW-672;     	%Basic Alighting Gear
else
    Wgear_tempBel = 0.0395*MTOW;
end
Wgear_strBel = Wgear_tempBel*(0.450+23.1e-8*MTOW);      %Weight of gear structure [lbs]
Wgear_contrBel = Wgear_tempBel*(0.130-6.56e-8*MTOW);    %Weight of gear controls [lbs]
Wgear_whbrBel = Wgear_tempBel*(0.286-8.12e-8*MTOW);     %Weight of gear wheels and brakes [lbs]
Wgear_tiresBel = Wgear_tempBel*(0.152-8.38e-8*MTOW);    %Weight of gear tires [lbs]
WlowprBel = Wgear_tempBel*(0.125-0.0102e-5*MTOW);       %Weight of gear factor for low pressure tires [lbs]
WsinkBel = Wgear_tempBel*0.038;                         %Weight of gear factor for sink speed [lbs]
WinflBel = Wgear_tempBel*0.184;                         %Weight of gear factor for inflation [lbs]
WcarbrBel = Wgear_tempBel*(0.0786-0.071e-6*MTOW);       %Weight of gear carbon brakes [lbs]
WgearBel = sum([Wgear_strBel Wgear_contrBel Wgear_whbrBel Wgear_tiresBel]) + ...
    sum([WlowprBel WsinkBel WinflBel WcarbrBel]);       %Weight of gear structure [lbs]
WgearUsed = sum([Wgear_strBel Wgear_contrBel Wgear_whbrBel Wgear_tiresBel]);
WgearOthers = sum([WlowprBel WsinkBel WinflBel WcarbrBel]);
Wgear_strBelTot = Wgear_strBel + (Wgear_strBel/WgearUsed)*WgearOthers;
Wgear_contrBelTot = Wgear_contrBel + (Wgear_contrBel/WgearUsed)*WgearOthers;
Wgear_whbrBelTot = Wgear_whbrBel + (Wgear_whbrBel/WgearUsed)*WgearOthers;
Wgear_tiresBelTot = Wgear_tiresBel + (Wgear_tiresBel/WgearUsed)*WgearOthers;
%Using Beltramo component weight and total design weight convert to design
%component weight
Wgear_str = Wgear/WgearBel * Wgear_strBelTot;              %Weight of the gear structure for the design aircraft [lbs]
Wgear_contr = Wgear/WgearBel * Wgear_contrBelTot;          %Weight of the gear controls for the design aircraft [lbs]
Wgear_whbr = Wgear/WgearBel * Wgear_whbrBelTot;            %Weight of the gear wheels and brakes for the design aircraft [lbs]
Wgear_tires = Wgear/WgearBel * Wgear_tiresBelTot;          %Weight of the gear tires for the design aircraft [lbs]

%Nacelle, same for all configurations
WcowlBel = 0.0415*Ne*Ic;                                %Weight of engine cowl [lbs]
WpylonBel = Spy*Ne*(8+0.0144*Ipy);                      %Weight of the eninge pylon [lbs]
if tailengine == 0                                      %Do we have a tail mounted engine 0 = no, 1 = yes
    Wnacelle_tailBel = 0;                               %Weight of a tail mounted engine [lbs]
else
    Wnacelle_tailBel = 0.75*Wdem;                       %Weigth tail engine [lbs], Beltramo assumes it to be 75%
end
WnacelleBel = WcowlBel + WpylonBel + Wnacelle_tailBel;  %Weight of the nacelle [lbs]

%Propulsion (=engine)
Wprop_fantrBel = (0.218*Df*Lftr + 0.0120*Tftr)*Ne;      %Weight of a fan thrust reverser [lbs]
if Type_rev_noz == 1
    Wprop_revnozBel = (0.179*Dt*Lpex + 0.0389*Tptr)*Ne; %Weight of engine exhaust reversers and nozzles [lbs]
elseif Type_rev_noz == 2
    Wprop_revnozBel = (0.131*Dt*Lpex + 0.0239*Tptr)*Ne; %Weight of engine exhaust reversers and nozzles [lbs]
elseif Type_rev_noz == 3
    Wprop_revnozBel = (0.105*Dt*Lpex + 0.0122*Tptr)*Ne; %Weight of engine exhaust reversers and nozzles [lbs]
elseif Type_rev_noz == 3
    Wprop_revnozBel = (0.113*Dt*Lpex + 0.0144*Tptr)*Ne; %Weight of engine exhaust reversers and nozzles [lbs]
else
    Wprop_revnozBel = (0.096*Dt*Lpex + 0.0094*Tptr)*Ne; %Weight of engine exhaust reversers and nozzles [lbs]
end
Wprop_trBel = Wprop_fantrBel + Wprop_revnozBel;         %Weight of thrust reverser [lbs]
Wprop_fuelBel = 2.71*(Lw*Nft)^0.956;                    %Weight of fuel system [lbs]
if Auto_throttle == 0
    Wprop_engBel = 117*Ne;                              %Weight of engine system [lbs]
else
    Wprop_engBel = 133*Ne;                              %Weight of engine system [lbs]
end
WpropBel = Wprop_trBel + Wprop_fuelBel + Wprop_engBel;  %Weight of propulsion [lbs]

%Total propulsion and nacelle weight
WenginesBel = WnacelleBel + WpropBel;                               %Assume total weight is that of nacelle and propulsion systems combined (final) [lbs]
WenginesTotal = kg2lbs(WeightResults.Parts.(EngineName).Mass)*Ne;   %Total weight of engines design a/c  (final) [lbs]
Wcowl = WenginesTotal/WenginesBel * WcowlBel;                       %Weight of the engine cowl (final) [lbs]
Wpylon = WenginesTotal/WenginesBel * WpylonBel;                     %Weight of the engine pylon (final) [lbs]
Wnacelle_tail = WenginesTotal/WenginesBel * Wnacelle_tailBel;       %Weight of a tail mounted engine (final) [lbs]
Wnacelle = Wcowl + Wpylon + Wnacelle_tail;                          %Weight of the nacelle (final) [lbs]
Wprop_fantr = WenginesTotal/WenginesBel * Wprop_fantrBel;           %Weight of the fan thrust reverser (final) [lbs]
Wprop_revnoz = WenginesTotal/WenginesBel * Wprop_revnozBel;         %Weight of the nozzle and thrust reverser (final) [lbs]
Wprop_tr = Wprop_fantr + Wprop_revnoz;                              %Weight of the thrust reversers (final) [lbs]
Wprop_fuel = WenginesTotal/WenginesBel * Wprop_fuelBel;             %Weight of the fuel system (final) [lbs]
Wprop_eng = WenginesTotal/WenginesBel * Wprop_engBel;               %Weight of the engine system (final) [lbs]


%Flight controls and Hydraulics
Wflc = kg2lbs(WeightResults.Parts.Systems.FlightControls.Mass);     %Flight control mass [lbs]
Whyd = kg2lbs(WeightResults.Parts.Systems.Hydraulics.Mass);         %Hydraulics mass [lbs]

%Electrical
Welec = kg2lbs(WeightResults.Parts.Systems.Electrical.Mass);        %Weigh of electrical systems mass [lbs]

%Pneumatic, Airco and APU
Wpneu_airco = 13.6*NoS;                                             %Weight of the pneumatics of the airco [lbs]
Wpneu = 0.29*Wpneu_airco;                                           %Weight of the pneumatics [lbs]
Wairco = kg2lbs(WeightResults.Parts.Systems.AirConditioning.Mass);  %Air conditioning mass [lbs]
Wapu = kg2lbs(WeightResults.Parts.Systems.APU.Mass);                %APU mass [lbs]

%Anti-icing
Wice = kg2lbs(WeightResults.Parts.Systems.AntiIce.Mass);            %Anti ice mass [lbs]

%Furnishing and equipment
Wfurn = kg2lbs(WeightResults.Parts.Furnishing.Mass);                %Furnishing mass [lbs]

%Instruments
Winstr_fuel = kg2lbs(WeightResults.Parts.Systems.FuelSystem.Mass);  %Fuel system mass [lbs]
Winstr_prop = (0.00145*T+30)*Ne;                                    %Propulsion system mass [lbs]

%Avionics
Wav = kg2lbs(WeightResults.Parts.Systems.Avionics.Mass);            %Avionics mass [lbs]

%Load and Handling
Wload_hand = kg2lbs(WeightResults.Parts.Systems.HandlingGear.Mass); %Load handling mass [lbs]


%% save results
%In emperical system
if ~strcmp(obj.Aircraft.Type, 'Prandtl')
    obj.Results.Production.BottomUp.RCweightsLBS.Wwing = Wwing;
else
    obj.Results.Production.BottomUp.RCweightsLBS.WwingFront = WwingFront;
    obj.Results.Production.BottomUp.RCweightsLBS.WwingRear = WwingRear;
    obj.Results.Production.BottomUp.RCweightsLBS.Wconnectors = Wconnectors;
end
obj.Results.Production.BottomUp.RCweightsLBS.Wtail = Wtail;
obj.Results.Production.BottomUp.RCweightsLBS.Wcanard = Wcanard;
obj.Results.Production.BottomUp.RCweightsLBS.Wfuselage = Wfuselage;
obj.Results.Production.BottomUp.RCweightsLBS.Wgear_str = Wgear_str;
obj.Results.Production.BottomUp.RCweightsLBS.Wgear_contr = Wgear_contr;
obj.Results.Production.BottomUp.RCweightsLBS.Wgear_whbr = Wgear_whbr;
obj.Results.Production.BottomUp.RCweightsLBS.Wgear_tires = Wgear_tires;
obj.Results.Production.BottomUp.RCweightsLBS.Wnacelle = Wnacelle;
obj.Results.Production.BottomUp.RCweightsLBS.Wprop_tr = Wprop_tr;    
obj.Results.Production.BottomUp.RCweightsLBS.Wprop_fuel = Wprop_fuel; 
obj.Results.Production.BottomUp.RCweightsLBS.Wprop_eng = Wprop_eng;
obj.Results.Production.BottomUp.RCweightsLBS.Wflc = Wflc;
obj.Results.Production.BottomUp.RCweightsLBS.Whyd = Whyd;
obj.Results.Production.BottomUp.RCweightsLBS.Welec = Welec;
obj.Results.Production.BottomUp.RCweightsLBS.Wpneu = Wpneu;
obj.Results.Production.BottomUp.RCweightsLBS.Wairco = Wairco;
obj.Results.Production.BottomUp.RCweightsLBS.Wapu = Wapu;
obj.Results.Production.BottomUp.RCweightsLBS.Wice = Wice;
obj.Results.Production.BottomUp.RCweightsLBS.Wfurn = Wfurn;
obj.Results.Production.BottomUp.RCweightsLBS.Winstr_fuel = Winstr_fuel;
obj.Results.Production.BottomUp.RCweightsLBS.Winstr_prop = Winstr_prop;
obj.Results.Production.BottomUp.RCweightsLBS.Wav = Wav;
obj.Results.Production.BottomUp.RCweightsLBS.Wload_hand = Wload_hand;
obj.Results.Production.BottomUp.RCweightsLBStotal = sum(cell2mat(struct2cell(obj.Results.Production.BottomUp.RCweightsLBS)));

%In metric system
if ~strcmp(obj.Aircraft.Type, 'Prandtl')
    obj.Results.Production.BottomUp.RCweightsKG.Wwing = Wwing/2.20462;
else
    obj.Results.Production.BottomUp.RCweightsKG.WwingFront = WwingFront/2.20462;
    obj.Results.Production.BottomUp.RCweightsKG.WwingRear = WwingRear/2.20462;
    obj.Results.Production.BottomUp.RCweightsKG.Wconnectors = Wconnectors/2.20462;
end
obj.Results.Production.BottomUp.RCweightsKG.Wtail = Wtail/2.20462;
obj.Results.Production.BottomUp.RCweightsKG.Wcanard = Wcanard/2.20462;
obj.Results.Production.BottomUp.RCweightsKG.Wfuselage = Wfuselage/2.20462;
obj.Results.Production.BottomUp.RCweightsKG.Wgear_str = Wgear_str/2.20462;
obj.Results.Production.BottomUp.RCweightsKG.Wgear_contr = Wgear_contr/2.20462;
obj.Results.Production.BottomUp.RCweightsKG.Wgear_whbr = Wgear_whbr/2.20462;
obj.Results.Production.BottomUp.RCweightsKG.Wgear_tires = Wgear_tires/2.20462;
obj.Results.Production.BottomUp.RCweightsKG.Wnacelle = Wnacelle/2.20462;
obj.Results.Production.BottomUp.RCweightsKG.Wprop_tr = Wprop_tr/2.20462;    
obj.Results.Production.BottomUp.RCweightsKG.Wprop_fuel = Wprop_fuel/2.20462; 
obj.Results.Production.BottomUp.RCweightsKG.Wprop_eng = Wprop_eng/2.20462;
obj.Results.Production.BottomUp.RCweightsKG.Wflc = Wflc/2.20462;
obj.Results.Production.BottomUp.RCweightsKG.Whyd = Whyd/2.20462;
obj.Results.Production.BottomUp.RCweightsKG.Welec = Welec/2.20462;
obj.Results.Production.BottomUp.RCweightsKG.Wpneu = Wpneu/2.20462;
obj.Results.Production.BottomUp.RCweightsKG.Wairco = Wairco/2.20462;
obj.Results.Production.BottomUp.RCweightsKG.Wapu = Wapu/2.20462;
obj.Results.Production.BottomUp.RCweightsKG.Wice = Wice/2.20462;
obj.Results.Production.BottomUp.RCweightsKG.Wfurn = Wfurn/2.20462;
obj.Results.Production.BottomUp.RCweightsKG.Winstr_fuel = Winstr_fuel/2.20462;
obj.Results.Production.BottomUp.RCweightsKG.Winstr_prop = Winstr_prop/2.20462;
obj.Results.Production.BottomUp.RCweightsKG.Wav = Wav/2.20462;
obj.Results.Production.BottomUp.RCweightsKG.Wload_hand = Wload_hand/2.20462;
obj.Results.Production.BottomUp.RCweightsKGtotal = sum(cell2mat(struct2cell(obj.Results.Production.BottomUp.RCweightsKG)));





end


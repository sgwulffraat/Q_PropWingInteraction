function [ RC ] = beltramoRC(obj,Q,trueQ)
%{
This script calculates the RC according to Beltramo method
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
Inflation = obj.DataSets.Inflation;

%% Input values
fiscalYear = obj.DataSets.UserSettings.FiscalYear;  %US$ year we are considering in evaluating the design
rowYear = find(Inflation.Year(:,1) == fiscalYear);  %find row in dataset inflation with year of initial service aircraft
row1975 = find(Inflation.Year(:,1) == 1975);        %find row in dataset inflation with year of initial service aircraft
CEF_bel = obj.DataSets.Manufacturer.CEF_beltramo;                %Factor needed for correct year US$ for method Beltramo
CEF_1975 = CEF_bel*prod(Inflation.InflationFactor(row1975:rowYear-1,1)); %Cost Escalation Factor 1970 till 2013 (>1) = product of inflation factor

%% Load weights
if ~strcmp(obj.Aircraft.Type, 'Prandtl')
    Wwing = obj.Results.Production.BottomUp.RCweightsLBS.Wwing;
else
    WwingFront = obj.Results.Production.BottomUp.RCweightsLBS.WwingFront;
    WwingRear = obj.Results.Production.BottomUp.RCweightsLBS.WwingRear;
    Wconnectors = obj.Results.Production.BottomUp.RCweightsLBS.Wconnectors;
end
Wtail = obj.Results.Production.BottomUp.RCweightsLBS.Wtail;
Wcanard = obj.Results.Production.BottomUp.RCweightsLBS.Wcanard;
Wfuselage = obj.Results.Production.BottomUp.RCweightsLBS.Wfuselage;
Wgear_str = obj.Results.Production.BottomUp.RCweightsLBS.Wgear_str;
Wgear_contr = obj.Results.Production.BottomUp.RCweightsLBS.Wgear_contr;
Wgear_whbr = obj.Results.Production.BottomUp.RCweightsLBS.Wgear_whbr;
Wgear_tires = obj.Results.Production.BottomUp.RCweightsLBS.Wgear_tires;
Wnacelle = obj.Results.Production.BottomUp.RCweightsLBS.Wnacelle;
Wprop_tr = obj.Results.Production.BottomUp.RCweightsLBS.Wprop_tr;    
Wprop_fuel = obj.Results.Production.BottomUp.RCweightsLBS.Wprop_fuel; 
Wprop_eng = obj.Results.Production.BottomUp.RCweightsLBS.Wprop_eng;
Wflc = obj.Results.Production.BottomUp.RCweightsLBS.Wflc;
Whyd = obj.Results.Production.BottomUp.RCweightsLBS.Whyd;
Welec = obj.Results.Production.BottomUp.RCweightsLBS.Welec;
Wpneu = obj.Results.Production.BottomUp.RCweightsLBS.Wpneu;
Wairco = obj.Results.Production.BottomUp.RCweightsLBS.Wairco;
Wice = obj.Results.Production.BottomUp.RCweightsLBS.Wice;
Wapu = obj.Results.Production.BottomUp.RCweightsLBS.Wapu;
Wfurn = obj.Results.Production.BottomUp.RCweightsLBS.Wfurn;
Winstr_fuel = obj.Results.Production.BottomUp.RCweightsLBS.Winstr_fuel;
Winstr_prop = obj.Results.Production.BottomUp.RCweightsLBS.Winstr_prop;
Wav = obj.Results.Production.BottomUp.RCweightsLBS.Winstr_fuel;
Wload_hand = obj.Results.Production.BottomUp.RCweightsLBS.Winstr_prop;

%% Cost, 1975 USD and 10% profits
%wing
if strcmp(obj.Aircraft.Type, 'Prandtl')
    CwingFront = 1730*WwingFront^0.766.*Q.^(-0.218);                 %Cost of front wing, used wing relation
    CwingRear = 1730*WwingRear^0.766.*Q.^(-0.218);                   %Cost of front wing, used wing relation
    Cconnectors = 1820*Wconnectors^0.766.*Q.^(-0.218);               %Cost of connector, used tail relation
    Cwing = CwingFront + CwingRear + Cconnectors;                    %Total cost of the wing
else
    Cwing = 1730*Wwing^0.766.*Q.^(-0.218);                           %Cost of all other configuration's wing
end
%tail (combination of VT and HT present)
if strcmp(obj.Aircraft.Type, 'Prandtl') || strcmp(obj.Aircraft.Type, 'BlendedWing')
    Ctail = 2 * (1820*Wtail^0.766.*Q.^(-0.218));                     %Prandtl and BWB have double fin, hence multiply by 2 the normal tail relation
else
    Ctail = 1820*Wtail^0.766.*Q.^(-0.218);                           %Combination of VT and HT if applied to rear of fuselage
end
%canard (optional)
if strcmp(obj.Aircraft.Type, 'Canard') || strcmp(obj.Aircraft.Type, 'ThreeSurface')
    Ccanard = 1730*Wcanard^0.766.*Q.^(-0.218);                       %Assume same cost formula as for wing, since only we could use, tail also has VT in it.
else
    Ccanard = 0;                                                     %if no canard is present 
end
%fuselage
Cfuselage = 2060*Wfuselage^0.766.*Q.^(-0.218);                       %Cost of the fuselage
%gear
if Wgear_str <= 10000 
    Cgear_str = 1180*Wgear_str^0.766.*Q.^(-0.218);                   %Cost of the landing gear structure if <= 10000 lbs
else
    Cgear_str = 136*Wgear_str.*Q.^(-0.218);                          %Cost of the landing gear structure if > 10000 lbs
end
Cgear_contr = 157*Wgear_contr.*Q.^(-0.0896);                         %Cost of the landing gear controls 
Cgear_whbr = 23.8*Wgear_whbr.*Q.^(-0.0896);                          %Cost of the landing gear wheels and brakes
Cgear_tires = 2*Wgear_tires;                                         %Cost of the landing gear tires
Cgear = Cgear_str + Cgear_contr + Cgear_whbr + Cgear_tires;          %Cost of the total landing gear

Cnacelle = 3470*Wnacelle^0.766.*Q.^(-0.218);                         %Cost of the engine nacelle
Cprop_tr = 380*Wprop_tr^0.766.*Q.^(-0.218);                          %Cost of the engine thrust reversers
Cprop_fuel = 61.9*Wprop_fuel.*Q.^(-0.0896);                          %Cost of the engine fuel system
Cprop_eng = 159*Wprop_eng.*Q.^(-0.0896);                             %Cost of the engine systems
Cprop = Cprop_tr + Cprop_fuel + Cprop_eng;                           %Cost of the total engine

EnginePart = obj.Aircraft.findPart('Engine');
Ne = length(EnginePart);  
Ce_raw = (1 - obj.DataSets.UserSettings.EarningsRate - obj.DataSets.UserSettings.DiscountRate)*1e6*obj.Results.Regression.PartPrice.Engine1;
Ce = Ce_raw * 0.6 * Ne;

Cflc = 205*Wflc.*Q.^(-0.0896);                                       %Cost of flight controls    
Chyd = 54.4*Whyd.*Q.^(-0.0896);                                      %Cost of hydraulics
if Welec <= 5000   %pounds or kg
    Celec = 209*Welec.*Q.^(-0.0896);                                 %Cost of electrical systems if weight <=5000 lbs
else
    Celec = 178.*Q.^(-0.0896);                                       %Cost of electrical systems if weight >5000 lbs    
end
if Wpneu <= 400 
    Cpneu = 151*Wpneu.*Q.^(-0.0896);                                 %Cost of pneumatics if weight <= 400 lbs
else
    Cpneu = 201*Wpneu.*Q.^(-0.0896);                                 %Cost of pneumatics if weight > 400 lbs
end
Cairco = 234*Wairco.*Q.^(-0.0896);                                   %Cost of airconditioning
Cice = 230*Wice.*Q.^(-0.0896);                                       %Cost of anti-icing systems
Capu = 243*Wapu.*Q.^(-0.0896);                                       %Cost of APU
if Wfurn <= 25000                                                   
    Cfurn = 102*Wfurn.*Q.^(-0.0896);                                 %Cost of furnishing if <= 25000 lbs
else
    Cfurn = 115*Wfurn.*Q.^(-0.0896);                                 %Cost of furnishing if > 25000 lbs
end
Cinstr_fuel = 1930*Winstr_fuel.*Q.^(-0.184);                         %Cost of fuel instrumentation
Cinstr_prop = 154*Winstr_prop.*Q.^(-0.184);                          %Cost of propulsion
Cinstr = Cinstr_fuel + Cinstr_prop;                                  %Cost of total instrumentation
Cav_eq = 1930*Wav.*Q.^(-0.184);                                      %Cost of avionics equipment
Cav_ohter = 154*Wav.*Q.^(-0.184);                                    %Cost of other avionics components
Cav = Cav_eq + Cav_ohter;                                            %Cost of total avionics
Cload_hand = Wload_hand/Wfuselage * Cfuselage;                       %Cost of load handlings
Cassembly = 0.25.*(Cwing + Ctail + Ccanard + Cfuselage + Cgear + Cnacelle + Ce/CEF_1975 + ...    %Cost of assembly
    Cprop + Cflc + Chyd + Celec + Cpneu + Cairco + Cice + Capu + ...
    Cfurn + Cinstr + Cav + Cload_hand);

%% Recurring cost in correct year currency
CwingYear = Cwing.*CEF_1975;
CtailYear = Ctail.*CEF_1975;
CcanardYear = Ccanard.*CEF_1975;
CempennageYear = CtailYear + CcanardYear;
CfuselageYear = Cfuselage.*CEF_1975;
CgearYear = Cgear.*CEF_1975;
CnacelleYear = Cnacelle.*CEF_1975;
CpropYear = Cprop.*CEF_1975;
CflcYear = Cflc.*CEF_1975;
ChydYear = Chyd.*CEF_1975;
CelecYear = Celec.*CEF_1975;
CpneuYear = Cpneu.*CEF_1975;
CaircoYear = Cairco.*CEF_1975;
CiceYear = Cice.*CEF_1975;
CapuYear = Capu.*CEF_1975;
CfurnYear = Cfurn.*CEF_1975;
CinstrYear = Cinstr.*CEF_1975;
CavYear = Cav.*CEF_1975;
Cload_handYear = Cload_hand.*CEF_1975;
CassemblyYear = Cassembly.*CEF_1975;

%Recurring cost in current year USD
RC = CwingYear + CempennageYear + CfuselageYear + CgearYear + CnacelleYear + Ce + ...             %Total recurring cost
    CpropYear + CflcYear + ChydYear + CelecYear + CpneuYear + CaircoYear + CiceYear + CapuYear + ...
    CfurnYear + CinstrYear + CavYear + Cload_handYear + CassemblyYear;

%% save results
if trueQ == 1
    obj.Results.Production.BottomUp.RC.Cwing = CwingYear;
    obj.Results.Production.BottomUp.RC.Ctail = CtailYear;
    obj.Results.Production.BottomUp.RC.Ccanard = CcanardYear;
    obj.Results.Production.BottomUp.RC.Cempennage = CempennageYear;
    obj.Results.Production.BottomUp.RC.Cfuselage = CfuselageYear;
    obj.Results.Production.BottomUp.RC.Cgear = CgearYear;
    obj.Results.Production.BottomUp.RC.Cnacelle = CnacelleYear;
    obj.Results.Production.BottomUp.RC.Cprop = CpropYear;
    obj.Results.Production.BottomUp.RC.Ce = Ce;
    obj.Results.Production.BottomUp.RC.Cflc = CflcYear;
    obj.Results.Production.BottomUp.RC.Chyd = ChydYear;
    obj.Results.Production.BottomUp.RC.Celec = CelecYear;
    obj.Results.Production.BottomUp.RC.Cpneu = CpneuYear;
    obj.Results.Production.BottomUp.RC.Cairco = CaircoYear;
    obj.Results.Production.BottomUp.RC.Cice = CiceYear;
    obj.Results.Production.BottomUp.RC.Capu = CapuYear;
    obj.Results.Production.BottomUp.RC.Cfurn = CfurnYear;
    obj.Results.Production.BottomUp.RC.Cinstr = CinstrYear;
    obj.Results.Production.BottomUp.RC.Cav = CavYear;
    obj.Results.Production.BottomUp.RC.Cload_hand = Cload_handYear;
    obj.Results.Production.BottomUp.RC.Cassembly = CassemblyYear;
    obj.Results.Production.BottomUp.RC.RCtotal = RC;
    obj.Results.Production.BottomUp.RC.RC_Q = Q;
end

end


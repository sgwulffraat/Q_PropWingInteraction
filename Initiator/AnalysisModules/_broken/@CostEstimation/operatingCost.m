function operatingCost(obj)
%This method calculates the operating cost of the design aircraft
%   It uses Roskam part VIII
%{
This method is based on the assumptions that:
- We only look at commercial a/c not corporate or privat a/c. Some cost
components are not applicable to these operators.
-All number of aircraft are acquired (by any operator) in the same year and
at the same price. This since production may vary if demand fluctuates.
Making a operating cost model will be more difficult, hence the assumption.
- This tool will calculate the operating cost for a specific operator. If
the total program operating cost is to be defined one should take
industrial averages for input values, since IOC for instance varies extremely
between operators. The number of a/c acquired have to be set to the total
program value (Nacq = Nprogram) (see Roskam p.70)
- Assume Aircraft Market Price (AMP) equals List Price obtained in previous
methods. I also use AEP which I say is the same.
- Maintenance labor rate is samer for airframe/systems and engines.
- For engines we assume turbine engines only, no rotor
engines.
- Since Roskam only provides IOC as a factor of DOC by using a dated chart
IOC is determined using method of Maddalon
%}

%% unit conversion functions
ft2m = @(l) l.*0.3048;
m2ft = @(l) l./0.3048;
m2inch = @(l) l.*39.3701;
inch2m = @(l) l./39.3701;
sm2sft = @(a) a.*10.76;
sft2sm = @(a) a./10.76;
ms2kts = @(v) v.*1.94384449;
kts2ms = @(v) v./1.94384449;
kg2lbs = @(w) w.*2.20462;
lbs2kg = @(w) w./2.20462;
km2nm = @(l) l.*0.539957;
nm2km = @(l) l./0.539957;
l2gal = @(i) i.*0.264172;
gal2l = @(i) i./0.264172;
N2lb = @(f) f.*0.22481;
lb2N = @(f) f./0.22481;
kgperm32lbspergal = @(f) f./119.826427;

%% Load data needed
Manufacturer = obj.DataSets.Manufacturer;                                       %Load manufacturing data
UserSettings = obj.DataSets.UserSettings;                                       %Load user settings
ACdesign = obj.DataSets.ACdesign;                                               %Load additional aircraft design data
Operator = obj.DataSets.Operator;                                               %Load Operator data
WeightResults = obj.Controller.getModuleResults('Class25WeightEstimation');     %Load weight results
MissionResults = obj.Controller.getModuleResults('MissionAnalysis');            %Load weight results
EnginesPart = obj.Aircraft.findPart('Engine');                                  %Load results engines module
EnginesPart = EnginesPart{1,1};                                                 %Get first of the engines field, doesn't matter which one
EngineName = strrep(EnginesPart.Name,'-','');                                   %Change engine name to get rid of '-'
format = obj.DataSets.UserSettings.PlotFormat;                                  %Plot format

%% Input
%operator
Nyr = Operator.YearsInService;                      %Number of years a/c is operated by operator [-]
UDayBl = Operator.DailyUtilizationBLHRS;            %Daily utilization of the a/c [block hrs]
K = Operator.FactorSalaryVacationEtc;               %Factor that accounts for vacation pay, training, insuracne etc. [-]
SALcapt = Operator.SalaryCaptain;                   %Annual salary of the captain [US$/yr]
SALco = Operator.SalaryCopilot;                     %Annual salary of the co-pilot [US$/yr]
SALeng = Operator.SalaryFlightEngineer;             %Annual salary of the flight engineer [US$/yr]
AHcrew = Operator.AnnualCrewHours;                  %Annual hours a crew member works [hrs/yr]
TEF = Operator.TravelExpenseFactor;                 %Travel expense factor, equal for all crew members [US$/bl hr]
FuelPrice = Operator.FuelPrice;                     %Price of fuel [US$/US gal]
OilPrice = Operator.FuelPrice;                      %Price of oil [US$/US gal]
FuelDensity = kgperm32lbspergal(obj.Controller.getSetting('FuelDensity')); %Fuel density in [lbs/US gal]
OilDensity = kgperm32lbspergal(Operator.OilDensity);    %Oil density in [lbs/US gal]
AnnInsRate = Operator.AnnualInsuranceRate;          %Annual hull insurance rate [US$/US$/ac/yr] (insurance rate per US$ listprice per ac per year)
MaintLabRate = Operator.MaintLabRate;               %Maintenance labor rate per hour [US$/hr]
Hem = Operator.EngOverhaulHours;                    %Hours between engine overhaul [hrs]
Famb_lab = Operator.FoverheadMaintLab;              %Maintenance overhead factor associated with labor [-]
Famb_mat = Operator.FoverheadMaintMat;              %Maintenance overhead factor associated with materials [-]
FapSpares = Operator.FapSpares;                     %Airplane spare parts factor, value as suggested by Roskam [-]
FengSpares = Operator.FengSpares;                   %Engine spare parts factor, values as suggested by Roskam [-]
Capnf = Operator.NavigationFee;                     %Fee for navigation per fligth
f_fin = Operator.FinanceFactor;                     %Factor for financing the operations [-], typically 0.07 according to Roskam.
YieldFirst = Operator.YieldFirstClass;              %Yield factor first class passengers [ct/pass/nm]
YieldBusiness = Operator.YieldBusinessClass;        %Yield factor business class passengers [ct/pass/nm]
YieldEconPr = Operator.YieldEconomyPremiumClass;  %Yield factor economy premium class passengers [ct/pass/nm]
YieldEcon = Operator.YieldEconomyClass;             %Yield factor economy passengers [ct/pass/nm]
YieldCargo = Operator.YieldCargo;                   %Yield factor cargo [ct/pass/nm]


%aircraft
MTOW = kg2lbs(WeightResults.HarmonicMission.MTOM);      %Maximum take-off mass [lbs]
Ne = obj.DataSets.designEngine(1,3);                    %Number of engines of a/c [-]
EOW = kg2lbs(WeightResults.HarmonicMission.OEM);            %Empty operating weight [lbs]
Weng = kg2lbs(WeightResults.Parts.(EngineName).Mass);   %Weight of one engine [lbs]
Waf = EOW - Ne*Weng;                                    %Weight of the airframe [lbs]
Ttakeoff = N2lb(1e3*obj.DataSets.designEngine(1,4));    %Thrust at takeoff per engine [lbs]
Vcr = ms2kts(obj.Aircraft.Requirements.CruiseSpeed);    %Cruise speed [kts]
Vcl = 30;                                               %!!!!!!!!???????????? Climb speed, horizontal projection [kts]
Vde = 45;                                               %!!!!!!!!???????????? Descent speed, horizontal projection [kts]
AltHold = obj.Controller.getSetting('AltitudeLoiter'); %Altitude at which the a/c will be in holding [ft]
if AltHold < 10000
    Vman = 205;                                         %!!!!!!!!???????????? Speed of a/c during holding [kts]
else
    Vman = Vcr;                                         %Speed of a/c during holding [kts]
end

if ~isempty(obj.Controller.getModuleResults('Cabinconfigurator'))
    Cabinconfiguratorresults = obj.Controller.getModuleResults('Cabinconfigurator');
    NoS = Cabinconfiguratorresults.Number_of_passengers_placed; %Number of passengers [-]
else
    NoS = obj.Controller.Aircraft.Requirements.Pax;
end
Np = ACdesign.NoPropellers;                             %Number of propellers [-] CHECK WITH THIJS!!!!

%mission
Rbl = km2nm(obj.Aircraft.Requirements.Range);           %Block distance [nm]
DomInt = Operator.InternationalFlight;                  %Domestic or international flight [-] (0=domestic, 1=international)Rman = 0;    %Distance of block distance in climb [nm]
WfuelBl = kg2lbs(MissionResults.Class25.FuelBurn.Standard.Total);  %Block fuel used [lbs], assume = mission fuel
LFpax = Operator.PaxLoadFactor;                         %Passenger load factor

FpaxFirst = obj.Aircraft.Parts.Fuselage.ClassDistribution(1);             % Factor of first class passengers [-]
FpaxBusiness = obj.Aircraft.Parts.Fuselage.ClassDistribution(2);             % Factor of business class passengers [-]
FpaxEconPr = obj.Aircraft.Parts.Fuselage.ClassDistribution(3);             % Factor of economy premium class passengers [-]
FpaxEcon = obj.Aircraft.Parts.Fuselage.ClassDistribution(4);             % Factor of economy class passengers [-]
% WoC = 27780;                                              %Weight of cargo [lbs]
% WoFr = 27780;                                               %Weight of freight
% WoC = 25684;                                              %Weight of cargo [lbs]
% WoFr = 25684;                                               % Weight of freight
% WoC = 20172;                                              %Weight of cargo [lbs]
% WoFr = 20172;                                               % Weight of freight
% WoC = 14661;                                              %Weight of cargo [lbs]
% WoFr = 14661;                                               %Weight of freight
% WoC = 9149;                                              %Weight of cargo [lbs]
% WoFr = 9149;                                               %Weight of freight
% WoC = 3638;                                              %Weight of cargo [lbs]
% WoFr = 3638;                                               %Weight of freight
WoC = 0.001;                                              %Weight of cargo [lbs]
PaxMass = obj.Controller.getSetting('PaxMass');
LuggageMass = obj.Controller.getSetting('LuggageMass');
WoFr = (WeightResults.HarmonicMission.PLM)-(NoS*(PaxMass+LuggageMass)*LFpax);                                               %Weight of freight

for i = 1:2
    %financial
    if i ==1 %Top-down approach
        AMP = obj.Results.Production.TopDown.LPtd;          %Aircraft market price [US$]
        AEP = obj.Results.Production.TopDown.AEPtd;         %Aircraft estimated price [US$]
        Cac = obj.Results.Production.TopDown.AEPtd;         %Cost of aircraft, say equals AEP [US$]
        PriceEng = 1e6*obj.Results.Regression.PartPrice.Engine1;    %Engine price [US$]
        PriceAf = AEP - Ne*PriceEng;                        %Airframe price [US$]
        PriceAv = obj.Results.Regression.ListPriceOverall*0.9*0.38*0.39;	%cost of avionics of one a/c in RDTE phase (Obtained from percentages Lammering)                %Avionics price [US$]
        approach = genvarname('TopDown');
    else
        AMP = obj.Results.Production.BottomUp.LPbu;         %Aircraft market price [US$]
        AEP = obj.Results.Production.BottomUp.AEPbu;        %Aircraft estimated price [US$]
        Cac = obj.Results.Production.BottomUp.AEPbu;        %Cost of aircraft, say equals AEP [US$]
        PriceEng = (obj.Results.Production.BottomUp.RC.Ce + ...
            obj.Results.Production.BottomUp.RC.Cnacelle + obj.Results.Production.BottomUp.RC.Cprop)/Ne;    %Engine price [US$]
        PriceAf = AEP - Ne*PriceEng;                        %Airframe price [US$]
        PriceAv = obj.Results.Production.BottomUp.RC.Cav;   %Avionics price [US$]
        approach = genvarname('BottomUp');
    end
    
    PriceProp = Manufacturer.PricePropeller;                %Price per propeller [US$]
    ESPPF = Operator.ESPPF;                                 %Engine spare part price factor [-], value suggested by Roskam
    DeprPeriodAc = Operator.DeprPeriodAc;                   %Depreciation period [yr]
    DeprPeriodAf = Operator.DeprPeriodAf;                   %Depreciation period [yr]
    DeprPeriodEng = Operator.DeprPeriodEng;                 %Depreciation period [yr]
    DeprPeriodProp = Operator.DeprPeriodProp;               %Depreciation period [yr]
    DeprPeriodAv = Operator.DeprPeriodAv;                   %Depreciation period [yr]
    DeprPeriodApSpares = Operator.DeprPeriodApSpares;       %Depreciation period [yr]
    DeprPeriodEngSpares = Operator.DeprPeriodEngSpares;     %Depreciation period [yr]
    ResValAf = Operator.ResidualValuePercAf;                %Residual value of airframe in percent [%]
    ResValEng = Operator.ResidualValuePercEng;              %Residual value of engines in percent [%]
    ResValProp = Operator.ResidualValuePercProp;            %Residual value of propellers in percent [%]
    ResValAv = Operator.ResidualValuePercAv;                %Residual value of avionics in percent [%]
    ResValApSpares = Operator.ResidualValuePercApSpares;    %Residual value of airplane spares in percent [%]
    ResValEngSpares = Operator.ResidualValuePercEngSpares;  %Residual value of engine spares in percent [%]
    RevInflRate = Operator.RevInflationRate;                %Revenue inflation rate [-]
    IntR = Operator.InterestRate;                           %Interest rate [-]
    TaxR = Operator.TaxRate;                                %Tax rate [-]
    IntRroi = Operator.InterestRateROI;                     %Interest rate for ROI [-]
    
    %% Pre-calculations
    t_gm = 0.51e-6*MTOW + 0.125;                %Time for ground maneuvers [hrs]
    t_cl = 0;                                   %Time for climb phase [hrs]
    t_de = 0;                                   %Time for climb phase [hrs]
    t_man = 0.25e-6*MTOW + 0.0625;              %Time spend in holding [hrs]
    Rcl = Vcl*t_cl;                             %Distance of block distance in climb [nm]
    Rde = Vde*t_de;                             %Distance of block distance in descent [nm]
    Rman = Vman*t_man;                          %Distance flown due to ATC restictions (=holding) [nm]
    if DomInt == 0
        t_cr = (1.06*Rbl-Rcl-Rde+Rman)/Vcr;     %Time for cruise phase [hrs]
    else
        t_cr = (1.01*Rbl-Rcl-Rde+Rman)/Vcr;     %Time for cruise phase [hrs]
    end
    t_flt = t_cl + t_cr + t_de;                 %Time spend in flight [hrs]
    t_bl = t_gm + t_cl + t_cr + t_de;           %Block time [hrs]
    Vbl = Rbl/t_bl;                             %Block speed [nm/hr]
    Vflt = Vcr*(t_cr/t_flt);                    %Average flight speed [kts]
    UAnnBl = UDayBl*365;                        %Annual utilization of the a/c [block hrs]
    RblAnn = Vbl*UAnnBl;                        %Annual block miles flown [nm]
    UAnnFlt = UAnnBl*Vbl/Vflt;                  %Annual utilization [flight hrs];
    FdeprAf = 1 - ResValAf/100;                 %Depreciation factor of airframe [-]
    FdeprEng = 1 - ResValEng/100;               %Depreciation factor of engines [-]
    FdeprProp = 1 - ResValProp/100;             %Depreciation factor of propellers [-]
    FdeprAv = 1 - ResValAv/100;                 %Depreciation factor of avionics [-]
    FdeprApSpares = 1 - ResValApSpares/100;     %Depreciation factor of airplane spares [-]
    FdeprEngSpares = 1 - ResValEngSpares/100;   %Depreciation factor of engine spares [-]
    NoD = UAnnBl/t_bl;                          %Number of annual departures [-]
    NoFirstPax = NoS*FpaxFirst;                 %Number of first class passengers [-]
    NoBusinessPax = NoS*FpaxBusiness;           %Number of business class passengers [-]
    NoEconPrPax = NoS*FpaxEconPr;               %Number of economy premium class passengers [-]
    NoEconPax = NoS*FpaxEcon;                   %Number of economy class passengers [-] 
    %Factors needed for Maddalon method used for IOC
    if DomInt == 0          %for domestic flight
        K1 = 0.52;
        K2 = 1.86;
        K3 = 23.83;
        K4 = 29.33;
        K5 = 0.96;
        K6 = 6.56;
        K7 = 98.2;
        K8 = 0.0065;
        K9 = 0.0082;
        K0 = 0.048;
    elseif DomInt == 1      %for international fligth
        K1 = 0.56;
        K2 = 1.64;
        K3 = 67.72;
        K4 = 37.0;
        K5 = 0.63;
        K6 = 15.84;
        K7 = 150.69;
        K8 = 0.0088;
        K9 = 0.23;
        K0 = 0.053;
    end
    %change K4 if needed for sensitivity analysis salaries
    if obj.DataSets.UserSettings.Sensitivity == 1 && obj.DataSets.SensK4 == 1
        K4 = K4*obj.DataSets.SensFactor;
    end
    
    %% Operating cost
    
    %DOC of flying
    if t_bl < 10
        Ncapt = 1;      %Number of captains on flight
        Nco = 1;        %Number of co-pilots on flight
        Neng = 1;       %Number of flight engineers on flight --> depends on room in cockpit. do I get this from design a/c?
    else
        Ncapt = 2;      %Number of captains on flight
        Nco = 2;        %Number of co-pilots on flight
        Neng = 2;       %Number of flight engineers on flight --> depends on room in cockpit. do I get this from design a/c?
    end
    Kcapt = K;          %Factor that accounts for vacation pay, training, insuracne etc. [-] (Assume all K's are equal)
    Kco = K;            %Factor that accounts for vacation pay, training, insuracne etc. [-]
    Keng = K;           %Factor that accounts for vacation pay, training, insuracne etc. [-]
    %Cost of crew
    Ccrew_capt = Ncapt*((1+Kcapt)/Vbl)*(SALcapt/AHcrew) + (TEF/Vbl);    %Cost of captain crew [US$/nm]
    Ccrew_co = Nco*((1+Kco)/Vbl)*(SALco/AHcrew) + (TEF/Vbl);            %Cost of co-pilot crew [US$/nm]
    Ccrew_eng = Neng*((1+Keng)/Vbl)*(SALeng/AHcrew) + (TEF/Vbl);        %Cost of flight engineer crew [US$/nm]
    Ccrew = Ccrew_capt + Ccrew_co + Ccrew_eng;                          %Cost of total crew [US$/nm] (cabin crew is included in IOC)
    %Cost of petroleum, oil and lubricants
    WoilBl = 0.70*Ne*t_bl;                                              %Block oil used [lbs], fraction of fuel used and includes lubricants
    Cpol = (WfuelBl/Rbl)*(FuelPrice/FuelDensity) + (WoilBl/Rbl)*(OilPrice/OilDensity);   %Cost of petroleum, oil and lubricants [US$/nm]
    %Cost of insurance
    Cins = AnnInsRate*AMP/(UAnnBl*Vbl);                                 %Cost of insurance [US$/nm]
    %DOC flying
    DOCflt = Ccrew + Cpol + Cins;                                       %Cost of flying [US$/nm]
    
    %Cost of maintenance
    % MHRapBL = MHRapFlt*t_flt/t_bl;                                    %Number of maintenance hours for airframe and systems per block hour [hrs/bl hr]
    MHRapBl = (0.067*Waf/1000)-10;
    Clab_ap = 1.03*MHRapBl*MaintLabRate/Vbl;                            %Cost of labor on airframe and systems [US$/nm]
    if MTOW > 10000
        ATF = 1;                                                        %Aircraft type factor (depending on MTOW [lbs])
    elseif MTOW < 5000
        ATF = 0.25;
    else
        ATF = 0.5;
    end
    Cmat_apBlHr = 30*ATF + 0.79e-5*PriceAf;                             %Cost of maintanance (airframe/engines) materials per block hour [US$/bl hr]
    Cmat_ap = 1.03*Cmat_apBlHr/Vbl;                                     %Cost of materials on airframe and systems [US$/nm]
    MHRengBl = (0.718 + 0.0317*(Ttakeoff/Ne/1000))*(1100/Hem + 0.10);   %Number of maintenance hours for engines per block hour [hrs/bl hr]
    Khem = 0.021*Hem/100 + 0.769;                                       %Attainded period between engine overhaul factor [-]
    Clab_eng = 1.03*1.3*Ne*MHRengBl*MaintLabRate/Vbl;                   %Cost of labor on engines [US$/nm]
    Cmat_engBlHr = (5.43e-5*PriceEng*ESPPF - 0.47)*(1/Khem);            %Cost of materials on engines per block hour [US$/nm/BlHr]
    Cmat_eng = 1.03*1.3*Ne*Cmat_engBlHr / Vbl;                          %Cost of materials on engines [US$/nm]
    Camb = 1.03*(Famb_lab*(MHRapBl*MaintLabRate + Ne*MHRengBl*MaintLabRate) + ...
        (Famb_mat*(Cmat_ap + Ne*Cmat_eng)))/Vbl;                        %Cost of applied maintenance burden [US$/nm]
    DOCmaint = Clab_ap + Clab_eng + Cmat_ap + Cmat_eng + Camb;          %Cost of maintenance [US$/nm]
    
    %Cost of depreciation
    Cdap = FdeprAf*(PriceAf - Np*PriceProp - PriceAv)/(DeprPeriodAf*UAnnBl*Vbl);   %Cost of aircraft depreciation without engines/propellers/avionics/spares [US$/nm]
    Cdeng = (FdeprEng*Ne*PriceEng)/(DeprPeriodEng*UAnnBl*Vbl);          %Cost of engine depreciation withiout propellers [US$/nm]
    Cdprp = (FdeprProp*Np*PriceProp)/(DeprPeriodProp*UAnnBl*Vbl);       %Cost of depreciation of propellers [US$/nm]
    Cdav = (FdeprAv*PriceAv)/(DeprPeriodAv*UAnnBl*Vbl);                 %Cost of depreciation of avionics systems [US$/nm]
    Cdapsp = (FdeprApSpares*FapSpares*PriceAf)/(DeprPeriodApSpares*UAnnBl*Vbl); %Cost of depriciation of aiplane spare parts [US$/nm]
    Cdengsp = (FdeprEngSpares*FengSpares*Ne*PriceEng*ESPPF)/(DeprPeriodEngSpares*UAnnBl*Vbl);     %Cost of depriciation of airplane engines spare parts [US$/nm]
    DOCdepr = Cdap + Cdeng + Cdprp + Cdav + Cdapsp + Cdengsp;            %Cost of depreciation [US$/nm]
    
    %Cost of landing fees, navigation fees, and registry taxes
    Caplf = 0.007*MTOW;                 %Cost of landing fee per landing [US$/lbs]
    Clf = Caplf/(Vbl*t_bl);             %Cost of landing fees [US$/nm]
    Cnf = Capnf/(Vbl*t_bl);             %Cost of navigation fees [US$/nm]
    f_rt = 0.003 + MTOW*1e-8;           %Factor of registry taxes wrt DOC [-]
    DOClnr = Clf + Cnf;                 %Cost of landing/navigation fees and registry taxes [US$/nm]
    
    %Have to add cost components that are based on % of DOC
    DOCtemp = DOCflt + DOCmaint + DOCdepr + DOClnr; %Temporary DOC, for further calculations [US$/nm]
    f_DOCtemp = 1 - f_rt - f_fin;                   %Fraction of known cost to this point [-]
    DOCrt = (f_rt/f_DOCtemp)*DOCtemp;               %Cost of registry taxes [US$/nm]
    DOCfin = (f_fin/f_DOCtemp)*DOCtemp;             %Cost of financing [US$/nm]
    
    %Direct Operating cost [US$/nm]
    DOC = DOCtemp + DOCrt + DOCfin;    %Direct operating cost of the operator considered [US$/nm]
    DOCbl = DOC*Vbl;                   %Direct operating cost per block hour [US$/blhr]
    
    %% Indirect Operating Cost (IOC) --> all in [US$/nm]
%     NoCA = ceil(NoS/PaxPerCabAtt + 0.9999);               %Number of cabin attendants [-], round of to highest integer
    NoCA = obj.Controller.getSetting('NumberOfCrew');
    Csystem = K1*(Clab_ap + Clab_eng)*(1+RevInflRate);    %System cost [US$/nm]
    Clocal = (K2*MTOW/1000*(1+RevInflRate))/Rbl;          %Local cost [US$/nm]
    CcontrAC = K3*(1+RevInflRate)/Rbl;                    %Aircraft contract cost [US$/nm]
    CcabAtt = K4*NoCA*t_bl*(1+RevInflRate)/Rbl;           %Cost of cabin attendants [US$/nm]
    if DomInt == 0
        Cfood = K5*LFpax*(2.25*(NoFirstPax+NoBusinessPax) + (NoEconPax + NoEconPrPax))*t_bl*(1+RevInflRate)/Rbl;  %Cost of food domestic flight [US$/nm]
    else
        Cfood = K5*LFpax*(3.5*(NoFirstPax+NoBusinessPax) + (NoEconPax + NoEconPrPax))*t_bl*(1+RevInflRate)/Rbl;   %Cost of food international flight [US$/nm]
    end
    WoFrLbs = kg2lbs(WoFr);
    CpaxH = K6*LFpax*NoS*(1+RevInflRate)/Rbl;           %Cost of passenger handling [US$/nm]
    CcargoH = K7*(WoFrLbs/650)*(1+RevInflRate)/Rbl;               %Cost of cargo handling [US$/nm]
    Cother = K8*LFpax*NoS*Rbl*(1+RevInflRate)/Rbl;      %Cost of other cost components [US$/nm]
    CfrComAdv = K9*WoFrLbs*(1+RevInflRate)/Rbl;        %Cost of freight commission and advertising [US$/nm]
    IOCtemp = Csystem + Clocal + CcontrAC + CcabAtt + ...
        Cfood + CpaxH + CcargoH + Cother + CfrComAdv;
    CgenAdm = K0*(IOCtemp + (DOC - DOCdepr)*(1+RevInflRate)*Rbl)/Rbl; %General and Administrative cost [US$/nm]
    IOC = IOCtemp + CgenAdm;                    %Indirect operating cost of the operator considered [US$/nm]
    IOCs = IOC/(Rbl*NoS) *100;                  %IOC per passenger per nm  [US$/nm/pax]
    IOCr = IOCs/LFpax;                          %IOC if entire plane would be full (correct?) [US$/nm]
    IOCfl = IOC*Rbl;                            %IOC per nm [US$/fligth]
    IOCbl = IOC*Rbl/t_bl;                       %IOC per block hour  [US$/BlHr]
    IOCfh = IOC*Rbl/t_flt;                      %IOC per flight hour [US$/FltHr]
    
    %% Total Operating Cost (TOC) --> all in [US$/nm]
    TOC = DOC + IOC;                   %Total operating cost [US$/nm]
    
    %% Total program operational cost
    UAnn = Vbl*UAnnBl;                          %Annual utilization in nautical miles [nm]
    DOCprogram = DOC*RblAnn*Nyr;                %Total program DOC [US$]
    IOCprogram = IOC*RblAnn*Nyr;                %Total program IOC [US$]
    TOCprogram = DOCprogram + IOCprogram;       %Total program TOC [US$]
    
    %% Return On Investments (ROI)
    SUMrev = 0;                                 %Variable to store sum of revenue
    SUMtoc = 0;                                 %Variable to store sum of total operating cost
    SUMebit = 0;                                %Variable to store sum of EBIT
    SUMint = 0;                                 %Variable to store sum of interest
    SUMtax = 0;                                 %Variable to store sum of taxes
    SUMearn = 0;                                %Variable to store sum of earnings
    DCFperiod = Operator.DCFperiod;             %Discouned cash flow of operator
    Rev = zeros(DCFperiod,1);                   %Revenue
    Ctoc = zeros(DCFperiod,1);                  %Total operating cost
    Cdepr_py = zeros(DCFperiod,1);              %Depreciation cost per year
    EBIT = zeros(DCFperiod,1);                  %Earnings before interest and taxes
    Book = zeros(DCFperiod,1);                  %Book value
    Cint = zeros(DCFperiod,1);                  %Cost of interest
    Tax = zeros(DCFperiod,1);                   %Taxes
    Test = zeros(DCFperiod,1);                  %Earnings before taxes
    Earnings = zeros(DCFperiod,1);              %Earnings
    DCF = zeros(DCFperiod,1);                   %Discouted cash flow
    for k = 1:DCFperiod                         %loop all depreciation years
        Rev(k) = (((YieldEcon*NoEconPax + YieldFirst*NoFirstPax + YieldBusiness*NoBusinessPax + YieldEconPr*NoEconPrPax )*LFpax + YieldCargo*(WoFr/1000)) * Rbl*UAnnBl/t_bl) *(1+RevInflRate)^k;    %Revenue
        if k > DeprPeriodAc
            Ctoc(k) = (TOC-DOCdepr)  *UAnnBl*Vbl*(1+RevInflRate)^k;     %Don't include DOCdepr anymore
            Cdepr_py(k) = 0;                                            %no value on balance sheet
            EBIT(k) = Rev(k) - Ctoc(k);                                 %EBIT
            Book(k) = 0;                                                %Book value is zero
        else
            Ctoc(k) = TOC*UAnnBl*Vbl*(1+RevInflRate)^k;                 %Total operating cost
            Cdepr_py(k) = DOCdepr*UAnnBl*Vbl;                           %still has value on balance sheet
            EBIT(k) = Rev(k) - Ctoc(k);                                 %EBIT
            Book(k) = Cac - Cdepr_py(k)*k;                              %Booek value
        end
        Cint(k) = IntR*Book(k);                                         %Interest cost
        Tax(k) = TaxR*(EBIT(k) - Cint(k));                              %Taxes
        Test(k) = EBIT(k) - Cint(k);                                    %earnings before taxes
        if Test(k) <= 0
            Tax(k) = 0;
        end
        Earnings(k) = EBIT(k) - Cint(k) - Tax(k);                       %Earnings
        
        SUMrev = SUMrev + Rev(k);
        SUMtoc = SUMtoc + Ctoc(k);
        SUMebit = SUMebit + EBIT(k);
        SUMint = SUMint + Cint(k);
        SUMtax = SUMtax + Tax(k);
        SUMearn = SUMearn + Earnings(k);
        
        DCF(k) = Earnings(k)/ (1+IntRroi)^k; %Discounted cash flow of earnings in year k
        
    end
    
    %Get ROI for sensitivity step
    SUMdcf = sum(DCF);              %Total discounted cash flow
    Investment = Cac;               %Investment cost = cost of the a/c considered
    ROI = SUMdcf/Investment;
    
    %% Make pie charts of DOC, IOC, TOC(DOC&IOC)
    %DOC vs IOC
    if obj.DataSets.UserSettings.Plots == 1
        PercDOC = DOC/TOC;                      %Percentage DOC of TOC
        PercIOC = IOC/TOC;                      %Percentage IOC of TOC
        ac_name = obj.Aircraft.Name;            %Aircraft name
        h = figure('visible', 'off');
        pie([PercDOC PercIOC]);
        title(['Break down of TOC for ' obj.Aircraft.Name ' (' approach ')'])
        legend('Direct Operating Cost','Indirect Operating Cost','Location','EastOutside')
        saveas(h, [pwd '/Plots/CostEstimationOutputs/Operating/Pie chart TOC for ' ac_name ' (' approach ').' format]);
        %matlab2tikz([pwd '/Plots/CostEstimationOutputs/Operating/Pie chart TOC for ' ac_name ' (' approach ').tikz'], 'height', '\figureheight', 'width', '\figurewidth','showinfo',false);
    end
    
    % DOC components
    if obj.DataSets.UserSettings.Plots == 1
        PercDOCflt = DOCflt/DOC;                %Percentage of flight cost
        PercDOCmaint = DOCmaint/DOC;            %Percentage of maintenance cost
        PercDOCdepr = DOCdepr/DOC;              %Percentage of depreciation cost
        PercDOClnr = DOClnr/DOC;                %Percentage of landing and navigation fees
        PercDOCrt = DOCrt/DOC;                  %Percentage of regestry taxes
        PercDOCfin = DOCfin/DOC;                %Percentage of finance cost
        g = figure('visible', 'off');
        pie([PercDOCflt PercDOCmaint PercDOCdepr PercDOClnr PercDOCrt PercDOCfin]);
        hText = findobj(g,'Type','text');
        str = {'';'';'';'';'';''};
        set(hText,{'String'},str);
%         title(['Break down of DOC for ' obj.Aircraft.Name ' (' approach ')'])
        legend(['Flight (' sprintf('%4.2f',DOCflt) ')'], ...
            ['Maintenance (' sprintf('%4.2f',DOCmaint) ')'], ...
            ['Depreciation (' sprintf('%4.2f',DOCdepr) ')'], ...
            ['Landing and navigation (' sprintf('%4.2f',DOClnr) ')'], ...
            ['Registry taxes (' sprintf('%4.2f',DOCrt) ')'], ...
            ['Financing (' sprintf('%4.2f',DOCfin) ')'], ...
            'Location','EastOutside')
        saveas(g, [pwd '/Plots/CostEstimationOutputs/Operating/Pie chart DOC for ' ac_name ' (' approach ').' format]);
%         matlab2tikz([pwd '/Plots/CostEstimationOutputs/Operating/Pie chart DOC for ' ac_name ' (' approach ').tikz'], 'height', '\figureheight', 'width', '\figurewidth','showinfo',false);
    end
    
    %IOC components
    if obj.DataSets.UserSettings.Plots == 1
        PercIOCsystem = Csystem/IOC;
        PercIOClocal = Clocal/IOC;
        PercIOCcontrAC = CcontrAC/IOC;
        PercIOCcabAtt = CcabAtt/IOC;
        PercIOCfood = Cfood/IOC;
        PercIOCpaxH = CpaxH/IOC;
        PercIOCcargoH = CcargoH/IOC;
        PercIOCother = Cother/IOC;
        PercIOCfrComAdv = CfrComAdv/IOC;
        PercIOCgenAdm = CgenAdm/IOC;
        h = figure('visible', 'off');
        pie([PercIOCsystem PercIOClocal PercIOCcontrAC PercIOCcabAtt PercIOCfood ...
            PercIOCpaxH PercIOCcargoH PercIOCother PercIOCfrComAdv PercIOCgenAdm]);
        hText = findobj(h,'Type','text');
        str = {'';'';'';'';'';'';'';'';'';''};
        set(hText,{'String'},str);
%         title(['Break down of IOC for ' obj.Aircraft.Name ' (' approach ')'])
        legend(['System (' sprintf('%4.2f',Csystem) ')'], ...
            ['Local (' sprintf('%4.2f',Clocal) ')'], ...
            ['Contract (' sprintf('%4.2f',CcontrAC) ')'], ...
            ['Cabin attendants (' sprintf('%4.2f',CcabAtt) ')'], ...
            ['Food (' sprintf('%4.2f',Cfood) ')'], ...
            ['Passenger handling (' sprintf('%4.2f',CpaxH) ')'], ...
            ['Cargo handling (' sprintf('%4.2f',CcargoH) ')'], ...
            ['Other (' sprintf('%4.2f',Cother) ')'], ...
            ['Freight commission and adv. (' sprintf('%4.2f',CfrComAdv) ')'], ...
            ['General & administative (' sprintf('%4.2f',CgenAdm) ')'], ...
            'Location','EastOutside')
        saveas(h, [pwd '/Plots/CostEstimationOutputs/Operating/Pie chart IOC for ' ac_name ' (' approach ').' format]);
        %matlab2tikz([pwd '/Plots/CostEstimationOutputs/Operating/Pie chart IOC for ' ac_name ' (' approach ').tikz'], 'height', '\figureheight', 'width', '\figurewidth','showinfo',false);
    end
    
    %Make bar chart of DCF over depreciation years
    if obj.DataSets.UserSettings.Plots == 1
        f = figure('visible', 'off');
        bar(1:DCFperiod,DCF, 'FaceColor',str2num(obj.DataSets.UserSettings.PlotColor))
        title(['Discounted cash flow (' approach ')'])
        xlabel('Years [-]')
        ylabel(['DCF [' num2str(UserSettings.FiscalYear) ' US$]'])
        saveas(f, [pwd '/Plots/CostEstimationOutputs/Operating/DCF for ' ac_name ' (' approach ').' format]);
        %matlab2tikz([pwd '/Plots/CostEstimationOutputs/Operating/DCF for ' ac_name ' (' approach ').tikz'], 'height', '\figureheight', 'width', '\figurewidth','showinfo',false);
    end
    
    %% Save data if sensitivity analysis is desired
    if obj.DataSets.UserSettings.Sensitivity == 1
        Step = obj.DataSets.Sensitivity.Step;
        if i == 1
            obj.Results.Sensitivity.DOC_td_sens(Step,1) = DOC;
            obj.Results.Sensitivity.IOC_td_sens(Step,1) = IOC;
        else
            obj.Results.Sensitivity.DOC_bu_sens(Step,1) = DOC;
            obj.Results.Sensitivity.IOC_bu_sens(Step,1) = IOC;
        end
        
    end
    
    %% Save to obj.
    obj.Results.Operating.(approach).DOCtotal = DOC;
    obj.Results.Operating.(approach).IOCtotal = IOC;
    obj.Results.Operating.(approach).TOCtotal = TOC;
    obj.Results.Operating.(approach).DOC.DOCflt = DOCflt;                
    obj.Results.Operating.(approach).DOC.DOCmaint = DOCmaint;            
    obj.Results.Operating.(approach).DOC.DOCdepr = DOCdepr;              
    obj.Results.Operating.(approach).DOC.DOClnr = DOClnr;                
    obj.Results.Operating.(approach).DOC.DOCrt = DOCrt;                  
    obj.Results.Operating.(approach).DOC.DOCfin = DOCfin;               
    obj.Results.Operating.(approach).IOC.IOCsystem = Csystem;
    obj.Results.Operating.(approach).IOC.IOClocal = Clocal;
    obj.Results.Operating.(approach).IOC.IOCcontrAC = CcontrAC;
    obj.Results.Operating.(approach).IOC.IOCcabAtt = CcabAtt;
    obj.Results.Operating.(approach).IOC.IOCfood = Cfood;
    obj.Results.Operating.(approach).IOC.IOCpaxH = CpaxH;
    obj.Results.Operating.(approach).IOC.IOCcargoH = CcargoH;
    obj.Results.Operating.(approach).IOC.IOCother = Cother;
    obj.Results.Operating.(approach).IOC.IOCfrComAdv = CfrComAdv;
    obj.Results.Operating.(approach).IOC.IOCgenAdm = CgenAdm;
    obj.Results.Operating.(approach).Rbl = Rbl;
    obj.Results.Operating.(approach).WfuelBl = WfuelBl;
	obj.Results.Operating.(approach).SUMdcf = SUMdcf;
    obj.Results.Operating.(approach).SUMdcfPerPaxPerFlight = (SUMdcf)/(7300)/(NoS*LFpax);
    obj.Results.Operating.(approach).ROI = ROI;
end

end


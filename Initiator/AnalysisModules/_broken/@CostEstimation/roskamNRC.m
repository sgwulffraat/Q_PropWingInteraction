function [ NRC ] = roskamNRC(obj)
% NRC calculation for INITIATOR using Roskam method
%   Detailed explanation goes here

%% Load data needed
Inflation = obj.DataSets.Inflation;
Manufacturer = obj.DataSets.Manufacturer;
UserSettings = obj.DataSets.UserSettings;
format = obj.DataSets.UserSettings.PlotFormat;                  %Plot format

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
%non-communality factor
if strcmp(obj.Aircraft.Type, 'Conventional')
    NCFpartsType = obj.DataSets.NonCommunality.Conventional;    %get Non-communality factor for parts (=user input)
    PercNCFparts = obj.DataSets.PercNCF.Conventional;           %get percentage of cost per part wrt total cost (=user input)
elseif strcmp(obj.Aircraft.Type, 'Prandtl')
    NCFpartsType = obj.DataSets.NonCommunality.PP;              %get Non-communality factor for parts (=user input)
    PercNCFparts = obj.DataSets.PercNCF.PP;                     %get percentage of cost per part wrt total cost (=user input)
elseif strcmp(obj.Aircraft.Type, 'ThreeSurface')
    NCFpartsType = obj.DataSets.NonCommunality.TSA;             %get Non-communality factor for parts (=user input)
    PercNCFparts = obj.DataSets.PercNCF.TSA;                    %get percentage of cost per part wrt total cost (=user input)
elseif strcmp(obj.Aircraft.Type, 'Canard')
    NCFpartsType = obj.DataSets.NonCommunality.Canard;          %get Non-communality factor for parts (=user input)
    PercNCFparts = obj.DataSets.PercNCF.Canard;                 %get percentage of cost per part wrt total cost (=user input)
else %if BWB
    NCFpartsType = obj.DataSets.NonCommunality.BWB;             %get Non-communality factor for parts (=user input)
    PercNCFparts = obj.DataSets.PercNCF.BWB;                    %get percentage of cost per part wrt total cost (=user input)
end

%total Non-Communality factor of the a/c
NCF = (PercNCFparts.Fuselage*NCFpartsType.Fuselage + PercNCFparts.Wing*NCFpartsType.Wing + ...     %Calculate non-communality factor for aircraft considered
    PercNCFparts.Systems*NCFpartsType.Systems + PercNCFparts.Empennage*NCFpartsType.Empennage + ...
    PercNCFparts.Engines*NCFpartsType.Engines + PercNCFparts.Canard*NCFpartsType.Canard)/100;
if obj.DataSets.UserSettings.Sensitivity == 1 && obj.DataSets.SensNCF == 1
    NCF = NCF*obj.DataSets.SensFactor;
end

%Cost Esticalation rates needed to determine 2013 US$ value
fiscalYear = UserSettings.FiscalYear;                   %Year of interest
salYearEng = Manufacturer.SalYearEngineering;           %Year salary data was obtained
salYearMan = Manufacturer.SalYearManufacturing;         %Year salary data was obtained
salYearTool = Manufacturer.SalYearTooling;              %Year salary data was obtained
rowYear = find(Inflation.Year(:,1) == fiscalYear);      %find row in dataset inflation with year of initial service aircraft
rowEng = find(Inflation.Year(:,1) == salYearEng);       %find row in dataset of year engineering salary
rowMan = find(Inflation.Year(:,1) == salYearMan);       %find row in dataset of year manufacturing salary
rowTool = find(Inflation.Year(:,1) == salYearTool);     %find row in dataset of year tooling salary
row1970 = find(Inflation.Year(:,1) == 1970);            %find row in dataset of year 1970, needed for dated statistical equations
%adjust salary rates for correct fiscal year:
%   fiscal year can be: lower/equal/larger that current year
if salYearEng == fiscalYear     %Cost Estcalation Factor for Engineering salary
    CEF_salEng = 1;
elseif  salYearEng < fiscalYear
    CEF_salEng = prod(Inflation.InflationFactor(rowEng:rowYear-1,1));  
else
    CEF_salEng = 1/(prod(Inflation.InflationFactor(rowYear:rowEng-1,1)));   
end
if salYearMan == fiscalYear     %Cost Estcalation Factor for Manufacturing salary
    CEF_salMan = 1;
elseif salYearMan < fiscalYear
    CEF_salMan = prod(Inflation.InflationFactor(rowMan:rowYear-1,1));   
else
    CEF_salMan = 1/(prod(Inflation.InflationFactor(rowYear:rowMan-1,1)));   
end
if salYearTool == fiscalYear    %Cost Estcalation Factor for Tooling salary
    CEF_salTool = 1;
elseif salYearTool < fiscalYear
    CEF_salTool = prod(Inflation.InflationFactor(rowTool:rowYear-1,1));
else
    CEF_salTool = 1/(prod(Inflation.InflationFactor(rowYear:rowTool-1,1))); 
end
CEF_1970 = prod(Inflation.InflationFactor(row1970:rowYear-1,1));   %Cost Escalation Factor 1970 till 2013 (>1) = product of Inflation factor
%Labor rates
Re_r_data = Manufacturer.EngineeringRate;       %Engineering dollar for rate per hour for RDTE phase (data sheet)
Re_r = Re_r_data * CEF_salEng;                  %Engineering dollar for rate per hour for RDTE phase in correct dollar year
Rm_r_data = Manufacturer.ManufacturingRate;     %Manufacturer dollar for rate per hour for RDTE phase (data sheet)
Rm_m = Rm_r_data;                               %Manufacturer dollar rate per hour for manufacturing phase (data sheet)
Rm_r = Rm_m * CEF_salMan;                       %Manufacturer dollar for rate per hour for RDTE phase in correct dollar year
Rt_r_data = Manufacturer.ToolingRate;           %Tooling dollar for rate per hour for RDTE phase (data sheet)
Rt_r = Rt_r_data * CEF_salTool;                 %Tooling dollar for rate per hour for RDTE phase in correct dollar year

%% Input
% Plot inflation of past years in % per year
if obj.DataSets.UserSettings.Plots == 1
    years = Inflation(:,1);         %Years of inflation
    percInfl = Inflation(:,2);      %Inflation percentages
    p = figure('visible', 'off');
    plot(years,percInfl, 'Color',str2num(obj.DataSets.UserSettings.PlotColor))
%     title('US$ annual inflation till 2050 (historical & assumed forecast)')
    xlabel('Time [year]','FontSize', 18)
    ylabel('US$ inflation [%]','FontSize', 18)
    saveas(p, [pwd '/Plots/CostEstimationOutputs/Production/Annual inflation till 2050.' format]);
    %matlab2tikz([pwd '/Plots/CostEstimationOutputs/Production/Annual inflation till 2050.tikz'], 'height', '\figureheight', 'width', '\figurewidth','showinfo',false);
end

%All equal constants (independent of a/c type)
Nrdte = Manufacturer.Nrdte;                 %Number of a/c build in RDT&E phase (used for flight test & static testing)
                                            %Commercial a/c = 2-8
Fdiff = Manufacturer.ProgramComplexity;     %Judgement factor for complexity of a/c program
                                            % 1 = conventional a/c, 1970 era
                                            % 1.5 = a/c With moderately aggressive use of advanced
                                            % technology
                                            % 2 = a/c With very aggressive use of advanced technology
Fcad = Manufacturer.CADFactor;              %Judgement factor for effect of Computer Aided Design (CAD) on RDT&E costs
                                            % 1.2 = for manufacturers which are in CAD learning mode
                                            % 1 = for manufacturers which are using 'manual'drafting
                                            % techniques
                                            % 0.8 = for manufacturers which are experienced with CAD
Fmat = Manufacturer.TypeMaterial;           %Correction factor for type of material used for construction
                                            % 1 = conventional alloys
                                            % 1.5 = stainless steel airframes
                                            % 2-2.5 = primary structure is conventional compostie
                                            % materials Li/Al or ARAL
                                            % 3 = for carbon composite airframes
Fobs = Manufacturer.StealthFactor;          %Factor depends on stealth requirements (commerial = 1, stealth = 3)
Ftsf = Manufacturer.FacilityFactor;         %Judgement factor which depends on degree of facilities needed 
                                            % 0 = no extra facilities are required --> build using
                                            % existing facilities (interesting)
                                            % 0.2 = if extensive test and simulation facilities are
                                            % needed
Fpro_r = Manufacturer.ProfitFactorRDTE;     %Profit factor for RDT&E phase itself (Roskam suggest use 0,10)
Ffin_r = Manufacturer.FinanceFactorRDTE;    %Factor of finance costs on RDT&E cost (0.1-0.2 depending on interest rates available
Nst = Manufacturer.Nstatictest;             %Number of a/c used for static test (1 for static 1 for dynamic testing)
Nr_r = Manufacturer.ProdRateRDTE;           %RDTE production rate in units per month (0.33 is typical)

%% variables needed for Roskam method: RDT&E and production
%Weights
We_p = kg2lbs(obj.DataSets.designOther(1,9));         %Operational Empty Weight (lbs)
Wi_p = We_p * (0.08+0.18+0.25);             %Total weight of different components/installations see Roskam --> quick estimate

%Performance
Ne = obj.DataSets.designEngine(1,3);        %Number of engines [-]

%Number of items
ACdesign = obj.DataSets.ACdesign;  
Np = ACdesign.NoPropellers;                                    %Number of propellers per a/c (Appendix C Roskam)

%Unit costs
%NB: did not use calculations Beltramo, since they require Q which we don't
%know yet.
Ce = obj.Results.Regression.PartPrice.Engine1;          	%Engine cost per engine as estimated by regression analysis
Ce_r = Ce;                                                 	%Estimated cost of 1 engine in RDTE phase
Cp_r = 0;                                                   %Estimated cost per propeller RDTE phase(Appendix B Roskam)
Ca_r = obj.Results.Regression.ListPriceOverall*0.9*0.38*0.39;	%cost of avionics of one a/c in RDTE phase (Obtained from percentages Lammering)
%I assume (search in literature) that recurring cost is ±90% of total cost, so I assume 90% of List Price (not the same though)
%Then I use percentages Lammering

%% RDT&E

%Airframe engineering and design costs
Wampr = We_p-Wi_p;                          %AMPR weight of a/c (Aeronautical Manufacturers Planning Report)
Vmax_kts = ms2kts(1.25*obj.Aircraft.Requirements.CruiseSpeed); %speed at cruise altitude [kts]
MHRaed_r = 0.0396*Wampr^0.791 * Vmax_kts^1.526 * Nrdte^0.183 * Fdiff * Fcad;    %Total engineering man hours required for RDT&E phase

Caed_r = MHRaed_r * Re_r * NCF;             %Airframe engineering and design cost for RDT&E phase (including CF reduction)

%Development support and testing cost
Cdst_r = 0.008325*Wampr^0.873 * Vmax_kts^1.890 * Nrdte^0.346 * CEF_1970 * Fdiff * NCF; %Development support and testing cost (including CF reduction)

%Flight test airplanes cost
Cea_r = (Ce_r*Ne + Cp_r*Np + Ca_r) * (Nrdte - Nst);                             %Cost of engines and avionics as acquired from vendors
MHRman_r = 28.984*Wampr^0.740 * Vmax_kts^0.543 * Nrdte^0.524 * Fdiff;           %Number of manufacturing man hours
Cman_r = MHRman_r * Rm_r;                                                       %Manufacturing cost of the flight test a/c
Cmat_r = 37.632*Fmat*Wampr^0.689 * Vmax_kts^0.624 * Nrdte^0.792 * CEF_1970;     %Cost of materials to manufacture the flight test a/c
MHRtool_r = 4.0127*Wampr^0.764 * Vmax_kts^0.899 * Nrdte^0.178 * Nr_r^0.066 * Fdiff;     %Number of tooling manhours for flight test a/c
Ctool_r = MHRtool_r * Rt_r * NCF;                                               %Tooling cost for manufacturing  flight test a/c (including CF reduction)
Cqc_r = 0.13*Cman_r;                                                            %Cost for quality and control of flight test a/c

Cfta_r = Cea_r + Cman_r + Cmat_r + Ctool_r + Cqc_r;      	%Flight test aircraft cost

%Flight test operation cost
Cfto_r = 0.001244*Wampr^1.160 * Vmax_kts^1.371 * (Nrdte - Nst)^1.281 * CEF_1970 * Fobs * NCF;  %Flight test operation cost (including CF reduction)

%RDT&E cost before profit and finance cost
Crdte_bp = Caed_r + Cdst_r + Cfta_r + Cfto_r;               %Total RDT&E cost before profit and finance costs

%Test and simulation facilities cost
Ctsf_r = Ftsf * Crdte_bp * NCF;                             %Cost for test and simulation facilities (including CF reduction)

%RDT&E profit
Cpro_r = Fpro_r * Crdte_bp;                                 %Cost of profit

%Cost to finance RDT&E phase
Cfin_r = Ffin_r * Crdte_bp;                                 %RDT&E finance costs (cost of using cash that could have given interest

%RDT&E total cost
Crdte = Crdte_bp + Ctsf_r + Cpro_r + Cfin_r;
NRC = Crdte;                                                %Store ac RC for output to lammering

%% save results
obj.Results.Production.NRC.Caed_r = Caed_r;
obj.Results.Production.NRC.Cdst_r = Cdst_r;
obj.Results.Production.NRC.Cea_r = Cea_r;
obj.Results.Production.NRC.Cman_r = Cman_r;
obj.Results.Production.NRC.Cmat_r = Cmat_r;
obj.Results.Production.NRC.Ctool_r = Ctool_r;
obj.Results.Production.NRC.Cqc_r = Cqc_r;
obj.Results.Production.NRC.Cfto_r = Cfto_r;
obj.Results.Production.NRC.Ctsf_r = Ctsf_r;
obj.Results.Production.NRC.Cpro_r = Cpro_r;
obj.Results.Production.NRC.Cfin_r = Cfin_r;
obj.Results.Production.NRC.NRCtotal = NRC;



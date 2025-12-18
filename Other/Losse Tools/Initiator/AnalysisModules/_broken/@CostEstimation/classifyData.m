function classifyData(obj)
%This function classifies the data
%   Does this according to 'aircraf age' and 'aircraft parts'

%% load data base
Aircraft = obj.DataSets.Aircraft;                       %Aircraft database
RegressionSettings = obj.DataSets.RegressionSettings;   %Regression settings, user input
Outliers = obj.DataSets.Outliers;                       %Sheet with ouliers (0 = good, 1 = outlier)
ParameterNames = obj.DataSets.ParameterNames;           %Proper names of Parameters for graphics
Inflation = obj.DataSets.Inflation;                     %Inflation data base

%% Classify data based on age
% Bounds
ageBound1 = RegressionSettings.AgeBound1;           %Set bound for 1st to 2nd age classes
ageBound2 = RegressionSettings.AgeBound1;           %Set bound for 2nd to 3rd age classes
aircraft_age1 = Aircraft;                           %For more speed make array to store age classification 1, aircraft
aircraft_age2 = Aircraft;                           %For more speed make array to store age classification 2, aircraft
aircraft_age3 = Aircraft;                           %For more speed make array to store age classification 3, aircraft
outliers_age1 = Outliers;                           %For more speed make array to store age classification 1, outliers
outliers_age2 = Outliers;                           %For more speed make array to store age classification 2, outliers
outliers_age3 = Outliers;                           %For more speed make array to store age classification 3, outliers
ctr_l1 = 0;                                         %Conrol variable for storing correct in classification array 1
ctr_l2 = 0;                                         %Conrol variable for storing correct in classification array 2
ctr_l3 = 0;                                         %Conrol variable for storing correct in classification array 3
for i = 1:1:length(Aircraft)                        %Loop aircraft data to make three arrays with age classification
    if Aircraft.DOIS(i) <= ageBound1    %Younger than bound 1
        ctr_l1 = ctr_l1 + 1;                        %Increase control variable 1 with 1
        aircraft_age1(ctr_l1,:) = Aircraft(i,:);    %Add specific aircraft to age class 1 for aircraft
        outliers_age1(ctr_l1,:) = Outliers(i,:);    %Add specific aircraft to age class 1 for outliers
    elseif (Aircraft.DOIS(i) > ageBound1 && Aircraft.DOIS(i) <= ageBound2) %Between bound 1 and 2
        ctr_l2 = ctr_l2 + 1;                        %Increase control variable 2 with 1
        aircraft_age2(ctr_l2,:) = Aircraft(i,:);    %Add specific aircraft to age class 2 for aircraft
        outliers_age2(ctr_l2,:) = Outliers(i,:);    %Add specific aircraft to age class 2 for outliers
    else        %Older than bound 2
        ctr_l3 = ctr_l3 + 1;                        %Increase control variable 3 with 1
        aircraft_age3(ctr_l3,:) = Aircraft(i,:);    %Add specific aircraft to age class 3 for aircraft
        outliers_age3(ctr_l3,:) = Outliers(i,:);    %Add specific aircraft to age class 3 for outliers
    end
end
aircraft_age1 = aircraft_age1(1:ctr_l1,:);    %Delete rows that are not relavant for aircraft data, age class 1
aircraft_age2 = aircraft_age2(1:ctr_l2,:);    %Delete rows that are not relavant for aircraft data, age class 2
aircraft_age3 = aircraft_age3(1:ctr_l3,:);    %Delete rows that are not relavant for aircraft data, age class 3
outliers_age1 = outliers_age1(1:ctr_l1,:);    %Delete rows that are not relavant for outlier data, age class 1
outliers_age2 = outliers_age2(1:ctr_l2,:);    %Delete rows that are not relavant for outlier data, age class 2
outliers_age3 = outliers_age3(1:ctr_l3,:);    %Delete rows that are not relavant for outlier data, age class 3

%Only use ageclass defined by the author
if obj.DataSets.RegressionSettings.AircraftAgeClass == 1
    useAircraft = aircraft_age1;
    useOutlier = outliers_age1;
elseif obj.DataSets.RegressionSettings.AircraftAgeClass == 2
    useAircraft = aircraft_age2;
    useOutlier = outliers_age2;
else 
    useAircraft = aircraft_age3;
    useOutlier = outliers_age3;
end

%% Convert list prices to required year currency
fiscalYear = obj.DataSets.UserSettings.FiscalYear;              %Fiscal year
lpYear = obj.DataSets.UserSettings.ListPriceDataYear;       %Year in which databases gives the list price
rowFiscalYear = find(Inflation.Year(:,1) == fiscalYear);     %find row in dataset inflation with year of initial service aircraft
rowLpYear = find(Inflation.Year(:,1) == lpYear);             %find row in dataset of year engineering salary
%   fiscal year can be: lower/equal/larger that current year
if rowLpYear == fiscalYear     %Cost Estcalation Factor for Engineering salary
    CEF_lp = 1;
elseif  rowLpYear < fiscalYear
    CEF_lp = prod(Inflation.InflationFactor(rowLpYear:rowFiscalYear-1,1));  
else
    CEF_lp = 1/(prod(Inflation.InflationFactor(rowFiscalYear:rowLpYear-1,1)));   
end
useAircraft(:,2) = dataset(CEF_lp.*double(useAircraft(:,2)));

%% Parameter numbers per parts catergory
obj.DataSets.Parameters.Wing = str2num(obj.DataSets.RegressionSettings.ParWing);          %Load paramerer numbers Wing
obj.DataSets.Parameters.HT = str2num(obj.DataSets.RegressionSettings.ParHT);              %Load paramerer numbers HT
obj.DataSets.Parameters.VT = str2num(obj.DataSets.RegressionSettings.ParVT);              %Load paramerer numbers VT
obj.DataSets.Parameters.Fuselage = str2num(obj.DataSets.RegressionSettings.ParFuselage);  %Load paramerer numbers Fuselage
obj.DataSets.Parameters.Engine = str2num(obj.DataSets.RegressionSettings.ParEngine);      %Load paramerer numbers Engine
obj.DataSets.Parameters.Gear = str2num(obj.DataSets.RegressionSettings.ParGear);          %Load paramerer numbers Gear
obj.DataSets.Parameters.Other = str2num(obj.DataSets.RegressionSettings.ParOther);        %Load paramerer numbers Other

%% Classify data based on parts
%Segment the database
aircraftWing = useAircraft(:,obj.DataSets.Parameters.Wing);           %Put Wing parameters in Wing database 
aircraftHT = useAircraft(:,obj.DataSets.Parameters.HT);               %Put HT parameters in HT database
aircraftVT = useAircraft(:,obj.DataSets.Parameters.VT);               %Put VT parameters in VT database
aircraftFuselage = useAircraft(:,obj.DataSets.Parameters.Fuselage);   %Put Fuselage parameters in Fuselage database
aircraftEngine = useAircraft(:,obj.DataSets.Parameters.Engine);       %Put Engine parameters in Engine database
aircraftGear = useAircraft(:,obj.DataSets.Parameters.Gear);           %Put Landing Gear parameters in Gear database
aircraftOther = useAircraft(:,obj.DataSets.Parameters.Other);         %Put Other parameters in Other database
%Change list price column of dataset to factor of RC
aircraftWing(:,2) = dataset((obj.DataSets.PartsPercLP.WingPercLP/100) .* double(aircraftWing(:,2)));    %Change list price for Wing
aircraftHT(:,2) = dataset((obj.DataSets.PartsPercLP.HTPercLP/100) .* double(aircraftHT(:,2)));          %Change list price for HT
aircraftVT(:,2) = dataset((obj.DataSets.PartsPercLP.VTPercLP/100) .* double(aircraftVT(:,2)));          %Change list price for VT
aircraftFuselage(:,2) = dataset((obj.DataSets.PartsPercLP.FuselagePercLP/100) .* double(aircraftFuselage(:,2)));    %Change list price for Fuselage
aircraftEngine(:,2) = dataset((obj.DataSets.PartsPercLP.EnginePercLP/100) .* double(aircraftEngine(:,2)) ./ double(aircraftEngine(:,4)));   %Change list price for Engine
    %devide by number of engines. Need LP per engine
aircraftEngine(:,obj.DataSets.RegressionSettings.EngineParTST) = [];   %Delete total static thrust since we already have it per engine.
aircraftGear(:,2) = dataset((obj.DataSets.PartsPercLP.GearPercLP/100) .* double(aircraftGear(:,2)));
%NB: We let aircraftOther the same. When new List Price is determined we
%look at LP obtained from geometry and from other

%% Store aircraft data to obj.DataSets
obj.DataSets.aircraftWing = aircraftWing;           %Save database for Wing
obj.DataSets.aircraftHT = aircraftHT;               %Save database for Horizontal Tail
obj.DataSets.aircraftVT = aircraftVT;               %Save database for Vertical Tail
obj.DataSets.aircraftFuselage = aircraftFuselage;   %Save database for Fuselage
obj.DataSets.aircraftEngine = aircraftEngine;       %Save database for Engine
obj.DataSets.aircraftGear = aircraftGear;           %Save database for Landing Gear
obj.DataSets.aircraftOther = aircraftOther;         %Save database for Others

%% Store outlier data to obj.DataSets
%Segement the outliers as did with parameters
obj.DataSets.OutliersWing = useOutlier(:,obj.DataSets.Parameters.Wing);          %Put Wing parameters in Wing database 
obj.DataSets.OutliersHT = useOutlier(:,obj.DataSets.Parameters.HT);              %Put HT parameters in HT database
obj.DataSets.OutliersVT = useOutlier(:,obj.DataSets.Parameters.VT);              %Put VT parameters in VT database
obj.DataSets.OutliersFuselage = useOutlier(:,obj.DataSets.Parameters.Fuselage);  %Put Fuselage parameters in Fuselage database
obj.DataSets.OutliersEngine = useOutlier(:,obj.DataSets.Parameters.Engine);      %Put Engine parameters in Engine database
obj.DataSets.OutliersGear = useOutlier(:,obj.DataSets.Parameters.Gear);          %Put Landing Gear parameters in Gear database
obj.DataSets.OutliersOther = useOutlier(:,obj.DataSets.Parameters.Other);        %Put Other parameters in Other database

%% Store parameter names to obj.DataSets
obj.DataSets.NamesWing = ParameterNames(1,obj.DataSets.Parameters.Wing);            %Store parameter names for wing         
obj.DataSets.NamesHT = ParameterNames(1,obj.DataSets.Parameters.HT);                %Store parameter names for horizontal tail
obj.DataSets.NamesVT = ParameterNames(1,obj.DataSets.Parameters.VT);                %Store parameter names for vertical tail
obj.DataSets.NamesFuselage = ParameterNames(1,obj.DataSets.Parameters.Fuselage);    %Store parameter names for fuselage
obj.DataSets.NamesEngine = ParameterNames(1,obj.DataSets.Parameters.Engine);        %Store parameter names for engine
obj.DataSets.NamesEngine(:,obj.DataSets.RegressionSettings.EngineParTST) = [];      %Delete Ttotalthrust otherwise we get mismatch with graphs
obj.DataSets.NamesGear = ParameterNames(1,obj.DataSets.Parameters.Gear);            %Store parameter names for landing gear
obj.DataSets.NamesOther = ParameterNames(1,obj.DataSets.Parameters.Other);          %Store parameter names for other

end


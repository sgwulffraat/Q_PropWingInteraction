function run(obj)
%{
COST ESTIMATION MODULE
Developed by: Steven Zijp
Last updated on: 21-05-2014

This module determines the financial performance of the aircraft designed.
It is compatible with conventional and unconventional configurations.
The module calculates:
-non-recurring cost (NRC)
-recurring cost (RC)
-unit cost (UC)
-list price (LP)
-target quantity of aircraft to build (Qtarget)
-quantity of aircraft to get break-even (Qbe)
-direct operating cost (DOC)
-indirect operating cost (IOC)

The methods used are from: Roskam, Beltramo and Maddalon.

This file is the main file. It loads the data deeded, user input, calls 
other files and allows for a sensitivity analysis of the costs.
%}

%Close figures Initiator opened thus far.
% close all

% profile on

% %% Delete this when finally implemented in Initiator:
% testModule = 1;

%if the data is loaded before it will not be loaded again.
if isempty(obj.DataSets) %|| testModule == 1 %delete statement after || if finally implemented in Initiator
    %% Open data needed in CostEstimation module and store to obj
    h = tixiOpenDocument('CodeAnalysis/Data/CostData.xml');
    CostData = XMLReader.toStruct(h,'/CostData');
    %Save content of CostData.xml to fields in obj.DataSets
    obj.DataSets.UserSettings = CostData.UserSettings;              %User settings for module
    obj.DataSets.RegressionSettings = CostData.RegressionSettings;  %Settings for the regression analysis
    obj.DataSets.ACdesign = CostData.ACdesign;                      %Additional data needed of the design aircraft    
    obj.DataSets.NonCommunality = CostData.NonCommunality;          %Non-communality factors (NCF) for all configurations  
    obj.DataSets.Manufacturer = CostData.Manufacturer;              %Manufacturing settings
    obj.DataSets.Operator = CostData.Operator;                      %Operator settings
    obj.DataSets.PartsPercLP = CostData.PartsPercLP;                %Initial list price percentages
    obj.DataSets.PercNCF = CostData.PercNCF;                        %NRC percentages for NCF
    %Save excel data to obj.DataSets
    obj.DataSets.Aircraft = dataset('xlsfile', 'AnalysisModules/@CostEstimation/InputFiles/AircraftData.xls');          %Aircraft database
    obj.DataSets.Outliers = dataset('xlsfile', 'AnalysisModules/@CostEstimation/InputFiles/Outliers.xls');              %Outliers database
    obj.DataSets.Inflation = dataset('xlsfile', 'AnalysisModules/@CostEstimation/InputFiles/Inflation.xls');            %Inflation database    
    obj.DataSets.ParameterNames = dataset('xlsfile', 'AnalysisModules/@CostEstimation/InputFiles/ParameterNames.xls');  %Parameter names database
end

%% Allow to offer the user help
% obj.userInput;

%% Make folders to store plots if they don't already exist
if ~exist('Plots/CostEstimationOutputs', 'dir') && obj.DataSets.UserSettings.Plots == 1
    mkdir('Plots','CostEstimationOutputs');
    mkdir('Plots/CostEstimationOutputs','RegressionPlots');    %Folder to store regression plots
    mkdir('Plots/CostEstimationOutputs','ListPrices');         %Folder to store list price plots
    mkdir('Plots/CostEstimationOutputs','Production');         %Folder to store production plots    
    mkdir('Plots/CostEstimationOutputs','Operating');          %Folder to store operating plots
end

%% Classify Data
obj.classifyData;

%% Design Aircraft Data
obj.designData;

%% Check if regression model is available, if not create it.
if ~exist('AnalysisModules/@CostEstimation/InputFiles/RegressionModel.mat', 'file')
    obj.regressionModel;
else
    RegressionModel = load('AnalysisModules/@CostEstimation/InputFiles/RegressionModel.mat','RegressionModel');
    obj.DataSets.RegressionModel.modelDataWing = RegressionModel.RegressionModel.modelDataWing;               %Load regression model for wing
    obj.DataSets.RegressionModel.modelDataHT = RegressionModel.RegressionModel.modelDataHT;                   %Load regression model for horizontal tail
    obj.DataSets.RegressionModel.modelDataVT = RegressionModel.RegressionModel.modelDataVT;                   %Load regression model for vertical tail
    obj.DataSets.RegressionModel.modelDataFuselage = RegressionModel.RegressionModel.modelDataFuselage;       %Load regression model for fuselage
    obj.DataSets.RegressionModel.modelDataEngine = RegressionModel.RegressionModel.modelDataEngine;           %Load regression model for enginge
    obj.DataSets.RegressionModel.modelDataFrontWing = RegressionModel.RegressionModel.modelDataFrontWing;     %Load regression model for front wing of prandtl plane
    obj.DataSets.RegressionModel.modelDataRearWing = RegressionModel.RegressionModel.modelDataRearWing;       %Load regression model for rear wing of prandtl plane
    obj.DataSets.RegressionModel.modelDataCanard = RegressionModel.RegressionModel.modelDataCanard;           %Load regression model for canard
    obj.DataSets.RegressionModel.modelDataConnector = RegressionModel.RegressionModel.modelDataConnector;     %Load regression model for connector of prandtl plane
    obj.DataSets.RegressionModel.modelDataGear = RegressionModel.RegressionModel.modelDataGear;               %Load regression model for landing gear
    obj.DataSets.RegressionModel.modelDataOther = RegressionModel.RegressionModel.modelDataOther;             %Load regression model for other
end

%% Determine List Price using regression model
obj.listPrice;

%% Determine Production and Operating coss
% NO SENSITIVITY ANALYSIS
if obj.DataSets.UserSettings.Sensitivity == 0
    % Determine NRC (Roskam) and RC (Beltramo)
    obj.beltramoWeights;    %Get component weights
    obj.productionCost;     %Get production cost per aircraft component    
    
    % Determine Operational cost using Roskam (DOC) and Maddelon (IOC)
    obj.operatingCost;
    
% WITH SENSITIVITY ANALYSIS
else
    %create folder to store .mat results and plots of sensitivity analysis
    mkdir('Plots/CostEstimationOutputs','Sensitivity');          %Folder to store operating plots
    
    %Variables needed for loop
    numSensVar = 12;                                            %Number of variables subject to sensitivity analysis
    dPerc = obj.DataSets.UserSettings.SensitivityStepPerc;      %Percentage step size
    boundPerc = obj.DataSets.UserSettings.SensitivityBoundPerc; %Upper and lower limit for sensitivity analysis
    sensPerc = -boundPerc:dPerc:boundPerc;                      %Array of all sensitivity steps
    sensSteps = length(sensPerc);                               %Number of steps in sensitivity analysis
    midVar = sensSteps/2 + 0.5;                                 %Number of middle variable, equals to 0% change
    
    %Original values of sensitivity parameters, to reset:
    %program variables
    EngineeringRate0 = obj.DataSets.Manufacturer.EngineeringRate;           %Engineering salary [US$/hr]
    ManufacturingRate0 = obj.DataSets.Manufacturer.ManufacturingRate;       %Manufacturing salary [US$/hr]
    ToolingRate0 = obj.DataSets.Manufacturer.ToolingRate;                   %Tooling salary [US$/hr]
    InterestRate0 = obj.DataSets.UserSettings.InterestRate;                 %Interest rate [-]
    DiscountRate0 = obj.DataSets.UserSettings.DiscountRate;                 %Interest rate [-]
    EarningsRate0 = obj.DataSets.UserSettings.EarningsRate;                 %Interest rate [-]
    ProductionRate0 = obj.DataSets.UserSettings.ProductionRate;             %Interest rate [ships/year]
    obj.DataSets.SensNCF = 0;                                               %Sensitivity for NCF is not acitivated [-]
    QuantityProduce0 = obj.DataSets.UserSettings.QuantityProduce;           %Sensitivity of Q [-]
    %operator variables
    FuelPrice0 = obj.DataSets.Operator.FuelPrice;                           %Fuel price [US$/US gallon]
    PaxLoadFactor0 = obj.DataSets.Operator.PaxLoadFactor;                   %Passenger load factor [-]
    SalaryCaptain0 = obj.DataSets.Operator.SalaryCaptain;                   %Salary of captain [US$/year]
    SalaryCopilot0 = obj.DataSets.Operator.SalaryCopilot;                   %Salary of co-pilot [US$/year]
    SalaryFlightEngineer0 = obj.DataSets.Operator.SalaryFlightEngineer;     %Salary of flight engineer [US$/year]
    obj.DataSets.SensK4 = 0;                                                %Factor for salary flight attendants [-]
    DeprPeriodAf0 = obj.DataSets.Operator.DeprPeriodAf;                     %Airframe depreciation period [years}
    DeprPeriodEng0 = obj.DataSets.Operator.DeprPeriodEng;                   %Engine depreciation period [years]
    DeprPeriodProp0 = obj.DataSets.Operator.DeprPeriodProp;                 %Propeller depreciation period [years]
    DeprPeriodAv0 = obj.DataSets.Operator.DeprPeriodAv;                     %Avionics depreciation period [years]
    DeprPeriodApSpares0 = obj.DataSets.Operator.DeprPeriodApSpares;         %Airframe spares depreciation period [years]
    DeprPeriodEngSpares0 = obj.DataSets.Operator.DeprPeriodEngSpares;       %Engine spares depreciation period [years]
    UDayBl0 = obj.DataSets.Operator.DailyUtilizationBLHRS;                  %Daily utilization [block hours]
    
    %Variables to store results
    obj.Results.Sensitivity.Qtarget_sens = zeros(sensSteps,1);
    obj.Results.Sensitivity.Qbe_td_sens = zeros(sensSteps,1);
    obj.Results.Sensitivity.Qbe_bu_sens = zeros(sensSteps,1);
    obj.Results.Sensitivity.NRC_sens = zeros(sensSteps,1);
    obj.Results.Sensitivity.RC_td_sens = zeros(sensSteps,1);
    obj.Results.Sensitivity.RC_bu_sens = zeros(sensSteps,1);
    obj.Results.Sensitivity.LP_td_sens = zeros(sensSteps,1);
    obj.Results.Sensitivity.LP_bu_sens = zeros(sensSteps,1);
    obj.Results.Sensitivity.NPV_td_sens = zeros(sensSteps,1);
    obj.Results.Sensitivity.NPV_bu_sens = zeros(sensSteps,1);
    obj.Results.Sensitivity.DOC_td_sens = zeros(sensSteps,1);
    obj.Results.Sensitivity.DOC_bu_sens = zeros(sensSteps,1);
    obj.Results.Sensitivity.IOC_td_sens = zeros(sensSteps,1);
    obj.Results.Sensitivity.IOC_bu_sens = zeros(sensSteps,1);
    
    for i = 1:numSensVar	%loop sensitivity variables
        
        for j = 1:sensSteps     %change sensitivity variable
            
            %Save step number
            obj.DataSets.Sensitivity.Step = j;
            %Set value for program variables
            if i == 1       %labor rates
                obj.DataSets.Manufacturer.EngineeringRate = EngineeringRate0*(1+sensPerc(j));         %Change sensitivity variable
                obj.DataSets.Manufacturer.ManufacturingRate = ManufacturingRate0*(1+sensPerc(j));     %Change sensitivity variable
                obj.DataSets.Manufacturer.ToolingRate = ToolingRate0*(1+sensPerc(j));                 %Change sensitivity variable
                sensName = 'Labor rates';
            elseif i == 2   %Interest rate
                obj.DataSets.Manufacturer.EngineeringRate = EngineeringRate0;                         %Reset previous  sensitivity variable
                obj.DataSets.Manufacturer.ManufacturingRate = ManufacturingRate0;                     %Reset previous  sensitivity variable
                obj.DataSets.Manufacturer.ToolingRate = ToolingRate0;                                 %Reset previous  sensitivity variable
                obj.DataSets.UserSettings.InterestRate = InterestRate0*(1+sensPerc(j));               %Change sensitivity variable
                sensName = 'Interest rate';
            elseif i == 3   %NCF
                obj.DataSets.UserSettings.InterestRate = InterestRate0;
                obj.DataSets.SensFactor = (1+sensPerc(j));
                obj.DataSets.SensNCF = 1;
                sensName = 'Non-Communality Factor';
            elseif i == 4   %Discount rate
                obj.DataSets.SensNCF = 0;
                obj.DataSets.UserSettings.DiscountRate = DiscountRate0*(1+sensPerc(j));
                sensName = 'Discount rate';
            elseif i == 5   %Earnings rate
                obj.DataSets.UserSettings.Discount = DiscountRate0;
                obj.DataSets.UserSettings.EarningsRate = EarningsRate0*(1+sensPerc(j));
                sensName = 'Earnings rate';
            elseif i == 6   %Production rate
                obj.DataSets.UserSettings.EarningsRate = EarningsRate0;
                obj.DataSets.UserSettings.ProductionRate = ProductionRate0*(1+sensPerc(j));
                sensName = 'Production rate';
            elseif i == 7
                obj.DataSets.UserSettings.ProductionRate = ProductionRate0;
                obj.DataSets.UserSettings.QuantityProduce = QuantityProduce0*(1+sensPerc(j));
                sensName = 'Production quantity';
                
            %Set value for operator variables
            elseif i == 8   %Fuel price
                obj.DataSets.UserSettings.QuantityProduce = QuantityProduce0;
                obj.DataSets.Operator.FuelPrice = FuelPrice0*(1+sensPerc(j));
                sensName = 'Fuel Price';
            elseif i == 9	%Passenger laod factor
                obj.DataSets.Operator.PaxLoadFactor = PaxLoadFactor0*(1+sensPerc(j));
                obj.DataSets.Operator.FuelPrice = FuelPrice0; 
                sensName = 'Passenger load factor';
            elseif i == 10	%Crew salary (both cockpit (DOC) and cabin crew(IOC))
                obj.DataSets.Operator.SalaryCaptain = SalaryCaptain0*(1+sensPerc(j));
                obj.DataSets.Operator.SalaryCopilot = SalaryCopilot0*(1+sensPerc(j));
                obj.DataSets.Operator.SalaryFlightEngineer = SalaryFlightEngineer0*(1+sensPerc(j));
                obj.DataSets.SensFactor = (1+sensPerc(j));
                obj.DataSets.SensK4 = 1;
                obj.DataSets.Operator.PaxLoadFactor = PaxLoadFactor0;        
                sensName = 'Crew salary';
            elseif i == 11  %Depreciation period
                obj.DataSets.Operator.DeprPeriodAf = DeprPeriodAf0*(1+sensPerc(j));
                obj.DataSets.Operator.DeprPeriodEng = DeprPeriodEng0*(1+sensPerc(j));
                obj.DataSets.Operator.DeprPeriodProp = DeprPeriodProp0*(1+sensPerc(j));
                obj.DataSets.Operator.DeprPeriodAv = DeprPeriodAv0*(1+sensPerc(j));
                obj.DataSets.Operator.DeprPeriodApSpares = DeprPeriodApSpares0*(1+sensPerc(j));
                obj.DataSets.Operator.DeprPeriodEngSpares = DeprPeriodEngSpares0*(1+sensPerc(j));
                obj.DataSets.Operator.SalaryCaptain = SalaryCaptain0;     
                obj.DataSets.Operator.SalaryCopilot = SalaryCopilot0;         
                obj.DataSets.Operator.SalaryFlightEngineer = SalaryFlightEngineer0;      
                obj.DataSets.SensK4 = 0;               
                sensName = 'Depreciation period';
            else            %Annual utilization
                obj.DataSets.Operator.DailyUtilizationBLHRS = UDayBl0*(1+sensPerc(j));
                obj.DataSets.Operator.DeprPeriodAf = DeprPeriodAf0;
                obj.DataSets.Operator.DeprPeriodEng = DeprPeriodEng0;
                obj.DataSets.Operator.DeprPeriodProp = DeprPeriodProp0;
                obj.DataSets.Operator.DeprPeriodAv = DeprPeriodAv0;
                obj.DataSets.Operator.DeprPeriodApSpares = DeprPeriodApSpares0;
                obj.DataSets.Operator.DeprPeriodEngSpares = DeprPeriodEngSpares0;
                sensName = 'Annual utilization in block hours';
            end
            
            %% Determine NRC (Roskam) and RC (Beltramo)
            obj.beltramoWeights;    %Get component weights
            obj.productionCost;     %Get production cost per aircraft component 
            
            %% Determine Operational cost using Roskam (DOC) and Maddelon (IOC)
            obj.operatingCost;
            
        end
        
        %percentage changes for sensitivity variable
        dQtarget = (obj.Results.Sensitivity.Qtarget_sens - obj.Results.Sensitivity.Qtarget_sens(midVar,1))./obj.Results.Sensitivity.Qtarget_sens(midVar,1).*100;
        dQbe_td = (obj.Results.Sensitivity.Qbe_td_sens - obj.Results.Sensitivity.Qbe_td_sens(midVar,1))./obj.Results.Sensitivity.Qbe_td_sens(midVar,1).*100;
        dQbe_bu = (obj.Results.Sensitivity.Qbe_bu_sens - obj.Results.Sensitivity.Qbe_bu_sens(midVar,1))./obj.Results.Sensitivity.Qbe_bu_sens(midVar,1).*100;
        dNRC = (obj.Results.Sensitivity.NRC_sens - obj.Results.Sensitivity.NRC_sens(midVar,1))./obj.Results.Sensitivity.NRC_sens(midVar,1).*100;
        dRC_td = (obj.Results.Sensitivity.RC_td_sens - obj.Results.Sensitivity.RC_td_sens(midVar,1))./obj.Results.Sensitivity.RC_td_sens(midVar,1).*100;
        dRC_bu = (obj.Results.Sensitivity.RC_bu_sens - obj.Results.Sensitivity.RC_bu_sens(midVar,1))./obj.Results.Sensitivity.RC_bu_sens(midVar,1).*100;
        dLP_td = (obj.Results.Sensitivity.LP_td_sens - obj.Results.Sensitivity.LP_td_sens(midVar,1))./obj.Results.Sensitivity.LP_td_sens(midVar,1).*100;
        dLP_bu = (obj.Results.Sensitivity.LP_bu_sens - obj.Results.Sensitivity.LP_bu_sens(midVar,1))./obj.Results.Sensitivity.LP_bu_sens(midVar,1).*100;
        dNPV_td = (obj.Results.Sensitivity.NPV_td_sens - obj.Results.Sensitivity.NPV_td_sens(midVar,1))./obj.Results.Sensitivity.NPV_td_sens(midVar,1).*100;
        dNPV_bu = (obj.Results.Sensitivity.NPV_bu_sens - obj.Results.Sensitivity.NPV_bu_sens(midVar,1))./obj.Results.Sensitivity.NPV_bu_sens(midVar,1).*100;
        dDOC_td = (obj.Results.Sensitivity.DOC_td_sens - obj.Results.Sensitivity.DOC_td_sens(midVar,1))./obj.Results.Sensitivity.DOC_td_sens(midVar,1).*100;
        dDOC_bu = (obj.Results.Sensitivity.DOC_bu_sens - obj.Results.Sensitivity.DOC_bu_sens(midVar,1))./obj.Results.Sensitivity.DOC_bu_sens(midVar,1).*100;
        dIOC_td = (obj.Results.Sensitivity.IOC_td_sens - obj.Results.Sensitivity.IOC_td_sens(midVar,1))./obj.Results.Sensitivity.IOC_td_sens(midVar,1).*100;
        dIOC_bu = (obj.Results.Sensitivity.IOC_bu_sens - obj.Results.Sensitivity.IOC_bu_sens(midVar,1))./obj.Results.Sensitivity.IOC_bu_sens(midVar,1).*100;
        
        %{
        %TOP DOWN
        %plot sensitivity analysis for production
        format = obj.DataSets.UserSettings.PlotFormat;
        f = figure('visible','off');
        plot(sensPerc*100, dLP_td,'b')          %Plot list price
        hold on
        plot(sensPerc*100, dQtarget,'r')        %Plot Qtarget
        plot(sensPerc*100, dQbe_td,'g')         %Plot Qbreak even    
        plot(sensPerc*100, dNRC,'c')            %Plot NRC
        plot(sensPerc*100, dRC_td,'m')          %Plot RC
        plot(sensPerc*100, dNPV_td, 'k')        %Plot NPV
        title(['Sensitivity analysis wrt ' sensName])
        xlabel(['Change in ' sensName ' [%]'])
        ylabel('Change in cost parameter [%]')
        axis([-25 25 -25 25])
        legend('LP','Qtarget','Qbe','NRC','RC','NPV','Location','SouthEast')
        saveas(f, [pwd '/Plots/CostEstimationOutputs/Sensitivity/Production sensitivity for ' sensName ' (td).' format]);
        %matlab2tikz([pwd '/Plots/CostEstimationOutputs/Sensitivity/Production sensitivity for ' sensName ' (td).tikz'], ...
        %            'height', '\figureheight', 'width', '\figurewidth','showinfo',false);
        hold off
        %plot for operation
        f = figure('visible','off');
        plot(sensPerc*100, dDOC_td,'b')        %Plot DOC
        hold on
        plot(sensPerc*100, dIOC_td,'r')        %Plot IOC
        title(['Sensitivity analysis wrt ' sensName])
        xlabel(['Change in ' sensName ' [%]'])
        ylabel('Change in cost parameter [%]')
        axis([-25 25 -25 25])
        legend('DOC','IOC','Location','SouthEast')
        saveas(f, [pwd '/Plots/CostEstimationOutputs/Sensitivity/Operating sensitivity for ' sensName ' (td).' format]);
        %matlab2tikz([pwd '/Plots/CostEstimationOutputs/Sensitivity/Operating sensitivity for ' sensName ' (td).tikz'], ...
        %            'height', '\figureheight', 'width', '\figurewidth','showinfo',false);
        hold off
        
        %BOTTOM UP
        %plot sensitivity analysis for production
        f = figure('visible','off');
        plot(sensPerc*100, dLP_bu,'b')          %Plot list price
        hold on
        plot(sensPerc*100, dQtarget,'r')        %Plot Qtarget
        plot(sensPerc*100, dQbe_bu,'g')         %Plot Qbreak even    
        plot(sensPerc*100, dNRC,'c')            %Plot NRC
        plot(sensPerc*100, dRC_bu,'m')          %Plot RC
        plot(sensPerc*100, dNPV_bu, 'k')        %Plot NPV
        title(['Sensitivity analysis wrt ' sensName])
        xlabel(['Change in ' sensName ' [%]'])
        ylabel('Change in cost parameter [%]')
        axis([-25 25 -25 25])
        legend('LP','Qtarget','Qbe','NRC','RC','NPV','Location','SouthEast')
        saveas(f, [pwd '/Plots/CostEstimationOutputs/Sensitivity/Production sensitivity for ' sensName ' (bu).'  format]);
        %matlab2tikz([pwd '/Plots/CostEstimationOutputs/Sensitivity/Production sensitivity for ' sensName ' (bu).tikz'], ...
        %            'height', '\figureheight', 'width', '\figurewidth','showinfo',false);
        hold off
        %plot for operation
        f = figure('visible','off');
        plot(sensPerc*100, dDOC_bu,'b')        %Plot DOC
        hold on
        plot(sensPerc*100, dIOC_bu,'r')        %Plot IOC
        title(['Sensitivity analysis wrt ' sensName])
        xlabel(['Change in ' sensName ' [%]'])
        ylabel('Change in cost parameter [%]')
        axis([-25 25 -25 25])
        legend('DOC','IOC','Location','SouthEast')
        saveas(f, [pwd '/Plots/CostEstimationOutputs/Sensitivity/Operating sensitivity for ' sensName ' (bu).'  format]);
        %matlab2tikz([pwd '/Plots/CostEstimationOutputs/Sensitivity/Operating sensitivity for ' sensName ' (bu).tikz'], ...
        %            'height', '\figureheight', 'width', '\figurewidth','showinfo',false);
        hold off   
        %}
        
        %Save sensitivity results for parameter to .mat file
        sensField = strrep(sensName,' ','_');   %Change variable name
        sensField = strrep(sensField,'-','_');  %Change variable name
        Sens.(sensField).dQtarget = dQtarget;   
        Sens.(sensField).dQbe_td = dQbe_td;
        Sens.(sensField).dQbe_bu = dQbe_bu;
        Sens.(sensField).dNRC = dNRC;
        Sens.(sensField).dRC_td = dRC_td;
        Sens.(sensField).dRC_bu = dRC_bu;
        Sens.(sensField).dLP_td = dLP_td;
        Sens.(sensField).dLP_bu = dLP_bu;
        Sens.(sensField).dNPV_td = dNPV_td;
        Sens.(sensField).dNPV_bu = dNPV_bu;
        Sens.(sensField).dDOC_td = dDOC_td;
        Sens.(sensField).dDOC_bu = dDOC_bu;
        Sens.(sensField).dIOC_td = dIOC_td;
        Sens.(sensField).dIOC_bu = dIOC_bu;
        
    end
end

if obj.DataSets.UserSettings.Sensitivity == 1
    %save sensitivity results
    save('Plots/CostEstimationOutputs/Sensitivity/Sens.mat','Sens')
end

run@AnalysisModule(obj);

end


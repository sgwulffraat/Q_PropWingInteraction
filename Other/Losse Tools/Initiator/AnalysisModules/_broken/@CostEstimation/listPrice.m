function listPrice(obj)
%This function determines the list price of the aircraft considered

%% Load data files needed
regModelWing = obj.DataSets.RegressionModel.modelDataWing;               %Load regression models for wing
regModelHT = obj.DataSets.RegressionModel.modelDataHT;                   %Load regression models for horizontal tail
regModelVT = obj.DataSets.RegressionModel.modelDataVT;                   %Load regression models for vertical tail
regModelFuselage = obj.DataSets.RegressionModel.modelDataFuselage;       %Load regression models for fuselage
regModelEngine = obj.DataSets.RegressionModel.modelDataEngine;           %Load regression models for engine
regModelFrontWing = obj.DataSets.RegressionModel.modelDataFrontWing;     %Load regression models for front wing of prandtl plane
regModelRearWing = obj.DataSets.RegressionModel.modelDataRearWing;       %Load regression models for rear wing of prandtl plane
regModelCanard = obj.DataSets.RegressionModel.modelDataCanard;           %Load regression models for canard
regModelConnector = obj.DataSets.RegressionModel.modelDataConnector;     %Load regression models for connector
regModelGear = obj.DataSets.RegressionModel.modelDataGear;               %Load regression models for landing gear
regModelOther = obj.DataSets.RegressionModel.modelDataOther;             %Load regression models for other
format = obj.DataSets.UserSettings.PlotFormat;                          %Plot format

%% Load the data of the design aircraft's parts needed for configuration considered
% parts loaded are those listed generated in designData.m and are listed in obj.DataSets
if any(strcmp('designWing',fieldnames(obj.DataSets)))       %Wing
    designWing = obj.DataSets.designWing;
end
if any(strcmp('designHT',fieldnames(obj.DataSets)))         %Horizontal tail
    designHT = obj.DataSets.designHT;
end
if any(strcmp('designVT',fieldnames(obj.DataSets)))         %Vertical tail
    designVT = obj.DataSets.designVT;
end
if any(strcmp('designFuselage',fieldnames(obj.DataSets)))   %Fuselage
    designFuselage = obj.DataSets.designFuselage;
end
if any(strcmp('designEngine',fieldnames(obj.DataSets)))     %Engine
    designEngine = obj.DataSets.designEngine;
end
if any(strcmp('designFrontWing',fieldnames(obj.DataSets)))  %Front wing
    designFrontWing = obj.DataSets.designFrontWing;
end
if any(strcmp('designRearWing',fieldnames(obj.DataSets)))   %Rear wing
    designRearWing = obj.DataSets.designRearWing;
end
if any(strcmp('designConnector',fieldnames(obj.DataSets)))  %Connector
    designConnector = obj.DataSets.designConnector;
end
if any(strcmp('designCanard',fieldnames(obj.DataSets)))     %Canard
    designCanard = obj.DataSets.designCanard;
end
if any(strcmp('designMainGear',fieldnames(obj.DataSets)))   %Main gear
    designMainGear = obj.DataSets.designMainGear;
end
if any(strcmp('designNoseGear',fieldnames(obj.DataSets)))   %Nose gear
    designNoseGear = obj.DataSets.designNoseGear;
end
if any(strcmp('designOther',fieldnames(obj.DataSets)))      %Other
    designOther = obj.DataSets.designOther;
end  

%% Determine list price for all parts
num_parts = size(fieldnames(obj.Aircraft.Parts),1);         %Number of parts listed for aircraft considered
field = fieldnames(obj.Aircraft.Parts);                     %Field names of the parts listed
ListPriceParts = zeros(num_parts,1);                        %List price of the parts
R2Parts = zeros(num_parts,1);                               %Coefficient of determination of the parts
for i = 1:num_parts
    Part = obj.Aircraft.Parts.(field{i});                   %Part considered in this loop
    PartType = Part.Type;                                   %Type of part considered in this loop
    
    %See what part we are considering in i-th loop
    if strcmp(PartType, 'MainWing')
        %run regression model
        [Price] = partPrice(obj, regModelWing, designWing, 'Wing',obj.DataSets.NamesWing );     %List price of wing part
        ListPriceParts(i) = 1e6*Price;                                                  %Store list price of wing part
        obj.Results.Regression.PartPrice.MainWing = Price;                              %Save it to obj.Results   
        R2Parts(i) = mean(regModelWing(:,3));                                           %Average R^2 for wing part
    elseif strcmp(PartType, 'BoxWing')  %For prandtl aircraft
        [PriceFrontWing] = partPrice(obj, regModelFrontWing, designFrontWing, 'FrontWing',obj.DataSets.NamesWing ); %List price of front wing part
        [PriceRearWing] = partPrice(obj, regModelRearWing, designRearWing, 'RearWing',obj.DataSets.NamesWing );     %List price of rear wing part
        [PriceConnector] = partPrice(obj, regModelConnector, designConnector, 'Connector',obj.DataSets.NamesVT );   %List price of connector  
        Price = PriceFrontWing + PriceRearWing + 2*PriceConnector;                      %Total list price of prandtl wing part
        ListPriceParts(i) = 1e6*Price;                                                  %Store list part of prandtl wing part
        obj.Results.Regression.PartPrice.Boxwing = Price;                               %Save it to obj.Results
        R2PartsFrontWing = regModelFrontWing(:,3);                                      %R^2 for front wing parameters
        R2PartsRearWing = regModelRearWing(:,3);                                        %R^2 for rear wing parameters
        R2PartsConnector = regModelConnector(:,3);                                      %R^2 for connector wing parameters
        R2Parts(i) = mean([R2PartsFrontWing ; R2PartsRearWing ; R2PartsConnector]);     %Average R^2 for wing of prandtl plane
    elseif strcmp(PartType, 'HorizontalTail')
        [Price] = partPrice(obj, regModelHT, designHT, 'HT',obj.DataSets.NamesHT );     %Total list price for HT part
        ListPriceParts(i) = 1e6*Price;                                                  %Store list part of HT part
        obj.Results.Regression.PartPrice.HT = Price;                                    %Save it to obj.Results
        R2Parts(i) = mean(regModelHT(:,3));                                             %Average R^2 for HT part
    elseif strcmp(PartType, 'Canard')
        [Price] = partPrice(obj, regModelCanard, designCanard, 'Canard',obj.DataSets.NamesHT );     %Total list price for canard part
        ListPriceParts(i) = 1e6*Price;                                                  %Store list part of canard part
        obj.Results.Regression.PartPrice.Canard = Price;                                %Save it to obj.Results
        R2Parts(i) = mean(regModelCanard(:,3));                                         %Average R^2 for canard part
    elseif strcmp(PartType, 'VerticalTail')
        [Price] = partPrice(obj, regModelVT, designVT, 'VT',obj.DataSets.NamesVT );%Total list price for VT part
        ListPriceParts(i) = 1e6*Price;                                                  %Store list part of VT part
        obj.Results.Regression.PartPrice.VT = Price;                                    %Save it to obj.Results
        R2Parts(i) = mean(regModelVT(:,3));                                             %Average R^2 for VT part
    elseif strcmp(PartType, 'Conventional')    %For conventional fuselage
        [Price] = partPrice(obj, regModelFuselage, designFuselage, 'Fuselage',obj.DataSets.NamesFuselage );     %Total list price for fuselage part
        ListPriceParts(i) = 1e6*Price;                                                  %Store list part of fuselage part
        obj.Results.Regression.PartPrice.Fuselage = Price;                              %Save it to obj.Results
        R2Parts(i) = mean(regModelFuselage(:,3));                                       %Average R^2 for HT part
    elseif strcmp(PartType, 'TurboFan')                                                 
        [Price] = partPrice(obj, regModelEngine, designEngine, 'Engine',obj.DataSets.NamesEngine );     %Total list price for engine part
        ListPriceParts(i) = 1e6*Price;                                                  %Store list part of engine part
        if isfield(obj.Results.Regression.PartPrice,'Engine1') == 0                     %handles maximum of 4 engines
            obj.Results.Regression.PartPrice.Engine1 = Price;                           %Save it to obj.Results
        elseif isfield(obj.Results.Regression.PartPrice,'Engine2') == 0
            obj.Results.Regression.PartPrice.Engine2 = Price;                           %Save it to obj.Results
        elseif isfield(obj.Results.Regression.PartPrice,'Engine3') == 0
            obj.Results.Regression.PartPrice.Engine3 = Price;                           %Save it to obj.Results
        else
            obj.Results.Regression.Regression.PartPrice.Engine4 = Price;                %Save it to obj.Results
        end
        R2Parts(i) = mean(regModelEngine(:,3));                                         %Average R^2 for engine part
    elseif strcmp(PartType, 'NoseGear')
        [Price] = partPrice(obj, regModelGear, designNoseGear, 'NoseGear', obj.DataSets.NamesGear );        %Total list price for nose gear part
        ListPriceParts(i) = 1e6*Price;                                                  %Store list part of nose gear part
        obj.Results.Regression.PartPrice.NoseGear = Price;                              %Save it to obj.Results
        R2Parts(i) = mean(regModelGear(:,3));                                           %Average R^2 for nose gear part
    elseif strcmp(PartType, 'MainGear')
        [Price] = partPrice(obj, regModelGear, designMainGear, 'MainGear', obj.DataSets.NamesGear );        %Total list price for main gear part
        ListPriceParts(i) = 1e6*Price;                                                  %Store list part of main gear part
        if isfield(obj.Results.Regression.PartPrice,'MainGear1') == 0                   %handles maximum of 4 main landing gears
            obj.Results.Regression.PartPrice.MainGear1 = Price;                         %Save it to obj.Results
        elseif isfield(obj.Results.Regression.PartPrice,'MainGear2') == 0
            obj.Results.Regression.PartPrice.MainGear2 = Price;                         %Save it to obj.Results
        elseif isfield(obj.Results.Regression.PartPrice,'MainGear3') == 0
            obj.Results.Regression.PartPrice.MainGear3 = Price;                         %Save it to obj.Results
        else
            obj.Results.Regression.Regression.PartPrice.MainGear4 = Price;              %Save it to obj.Results
        end
        R2Parts(i) = mean(regModelGear(:,3));                                           %Average R^2 for main gear part
    end
end
%Total list price of aircraft parts only
obj.Results.Regression.TotalPartPrice = sum(ListPriceParts);                            %Total list price according to all aircraft parts

%% Calculate list price based on "other" parameters
[Price] = partPrice(obj, regModelOther, designOther, 'Other',obj.DataSets.NamesOther);  %Total list price for other
ListOther = 1e6*Price;                                                                      %Store list part of other
obj.Results.Regression.OtherPrice = ListOther;                                          %Save it to obj.Results
R2other = mean(regModelOther(:,3));                                                     %Average R^2 for other

%% Determine Overall List Price
R2partsAll = mean(R2Parts);
obj.Results.Regression.ListPriceOverall = (R2partsAll*obj.Results.Regression.TotalPartPrice  ...
    + R2other*obj.Results.Regression.OtherPrice)/(R2partsAll + R2other);  

%% Plot list prices of: All parts | Others | Overall
xNames = {'$LP_{all parts}$' '$LP_{ohters}$' '$LP_{overall}$'};
yMax = 1.2/1e6*max([obj.Results.Regression.TotalPartPrice obj.Results.Regression.OtherPrice obj.Results.Regression.ListPriceOverall]);
if obj.DataSets.UserSettings.Plots == 1
    f = figure('visible','off');
    bar([obj.Results.Regression.TotalPartPrice/1e6 obj.Results.Regression.OtherPrice/1e6 obj.Results.Regression.ListPriceOverall/1e6], 'FaceColor',str2num(obj.DataSets.UserSettings.PlotColor))
    set(gca, 'XTickLabel',xNames,'YLim',[0 yMax],'fontsize',16)
%     title(['List price overview for ' obj.Aircraft.Name ])
    xlabel('List price category','FontSize', 18)
    ylabel(['List price in Millions [' num2str(obj.DataSets.UserSettings.FiscalYear) '] US$]'],'FontSize', 18)
    saveas(f, [pwd '/Plots/CostEstimationOutputs/ListPrices/Overview list prices for ' obj.Aircraft.Name '.' format]);
    %matlab2tikz([pwd '/Plots/CostEstimationOutputs/ListPrices/Overview list prices for ' obj.Aircraft.Name '.tikz'], 'height', '\figureheight', 'width', '\figurewidth','showinfo',false);
end

end




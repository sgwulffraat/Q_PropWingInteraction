    function [Price] = partPrice(obj, Model, designPart, PartName, ParNames )
%This function calculates part prices which combined form the total
%estimated list price of the aircraft considered

regressionModel = Model;
numModels = size(regressionModel,1);                        %Gives amount of models that can be used
parLP = zeros(numModels,1);                                 %Make array with List Price per accepted parameter
parRMSE = zeros(numModels,1);                               %Make array with RMSE per accepted parameter
r2 = regressionModel(:,3);                                  %All R^2 coefficient of accepted parameters
parNames = char(cellstr(ParNames(1,regressionModel(:,1)))); %Parameter names

for i = 1:numModels     %loop all parameters that are accepted
    
    regPar = regressionModel(i,1);          %Regression parameter number
    regType = regressionModel(i,2);         %Regression function type number
    parRMSE(i,1) = regressionModel(i,4);    %RMSE
    x = designPart(1,regPar);               %Value of design aircraft 
    
    %see what type of regression and calculate corresponding price
    %retrieve coefficient for each parameter from corresponding model
    if regType == 1 %linear
        b1 = regressionModel(i,6);  
        b2 = regressionModel(i,7);
        parLP(i,1) = b1 * x + b2;
    elseif regType == 2 %quadratic
        b1 = regressionModel(i,6);
        b2 = regressionModel(i,7);
        b3 = regressionModel(i,8);
        parLP(i,1) = b1*x^2 + b2*x + b3;
    elseif regType == 3 %exponential + additive
        b1 = regressionModel(i,6);
        b2 = regressionModel(i,7);
        b3 = regressionModel(i,8);
        parLP(i,1) = b1 + b2*x^b3;
    else %Exponential
        b1 = regressionModel(i,6);
        b2 = regressionModel(i,7);
        parLP(i,1) = b1*x^b2;
    end
end

%determine overall price
Price = sum(parLP(:,1).*r2(:,1))/sum(r2(:,1));

%make plot of all parameter's estimate and SE (bar-chart)
if obj.DataSets.UserSettings.Plots == 1
    f = figure('visible','off');
    bar(parLP, 'FaceColor',str2num(obj.DataSets.UserSettings.PlotColor))
    set(gca, 'XTickLabel',parNames,'fontsize',16)
    hold on
    errorbar(parLP,parRMSE,'rx')
%     title(['Estimate per parameter for part ' PartName ])
    xlabel('Parameter','FontSize', 18)
    ylabel(['Price of part in Millions [' num2str(obj.DataSets.UserSettings.FiscalYear) ' US$]'],'FontSize', 18)
    h = legend('Estimated price', 'RMSE');
    LEG = findobj(h,'type','text');
    set(LEG,'FontSize',18)
    saveas(f, [pwd '/Plots/CostEstimationOutputs/ListPrices/Price estimate for part ' PartName '.pdf']);
    %matlab2tikz([pwd '/Plots/CostEstimationOutputs/ListPrices/Price estimate for part ' PartName '.tikz'], 'height', '\figureheight', 'width', '\figurewidth','showinfo',false);
    hold off
end

end


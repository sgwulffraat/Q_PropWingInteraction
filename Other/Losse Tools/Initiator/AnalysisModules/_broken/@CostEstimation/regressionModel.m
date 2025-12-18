function regressionModel(obj)
%{
This function creates regression models needed to determine the initial List Price.
It loads a database and performs a regression analysis on all
parameters. It accepts parameters based on:
- R^2 value
- pValue
- availability of parameter value in design aircraft
%}

%% load data needed
R2acc = obj.DataSets.RegressionSettings.AcceptableR2;           %Minimum R^2 value for parameters to be accepted
pValueAcc = obj.DataSets.RegressionSettings.AcceptablePvalue;   %Maximum value of acceptable p-value
format = obj.DataSets.UserSettings.PlotFormat;                  %Plot format

%% Apply regression analyis per parameter classification = 7 in total
for parClass = 1:7
    
    %Set initial values for variables in regression loop
    if parClass == 1
        className = 'Wing';
    elseif parClass == 2
        className = 'HT';
    elseif parClass == 3
        className = 'VT';
    elseif parClass == 4
        className = 'Fuselage';
    elseif parClass == 5
        className = 'Engine';
    elseif parClass == 6
        className = 'Gear';
    else
        className = 'Other';
    end
    aircraft = obj.DataSets.(['aircraft' className]);
    num_par = size(aircraft,2);
    outliers = obj.DataSets.(['Outliers' className]);
    modelDataName = genvarname(['modelData' className]);
    RegressionModel.(['modelData' className]) = zeros(num_par,6);       %this is different
    ParNames = obj.DataSets.(['Names' className]);
    RegressionModel.(modelDataName)(:,1) = 1:num_par;                   %first column is parameter number, make these now    
    
    error_count = 0;                                    %inital value for amount of error parameters (give error in fitnlm run)
    reg_type = [3:num_par  ; zeros(1, num_par-2)]';     %stores the regression type per paramater (1st col = parameter number, 2nd col = zeros)
    
    for i = 3:num_par       %start at column 3 (1 = a/c type, 2 = list price)
        
        x = double(aircraft(:,i)); %parameter to be evaluated
        y = double(aircraft(:,2)); %list price values
        
        %select outliers and delete from x and y
        Outliers = find(double(outliers(:,i)) == 1);    %data for outliers for specific parameter
        xOriginal = x;                                  %save original x values
        yOriginal = y;                                  %save original y values
        xOutliers = x(Outliers,:);                      %make variable with outliers for x
        yOutliers = y(Outliers,:);                      %make variable with outliers for y
        x(Outliers,:) = [];                             %delete outliers from x
        y(Outliers,:) = [];                             %delete outliers from y
        
        %values needed for initial values statistical toolbox
        [xmin, ac_min] = min(x);        %minimum value and corresponding aircraft number
        [xmax, ac_max] = max(x);        %maximum value and corresponding aircraft number
        x_step = (xmax - xmin)/100;     %step size in which estimate of model graph is evaluated
        x_plot = xmin:x_step:xmax;      %value of x for which model graph is evaluated
        
        %see if specific parameter can be handled by regression model fitnlm
        if all(x == x(1)) %see if all elements of parameter are equal --> model can't handle this
            
        elseif any(isnan(x)) == 1   %skip parameters with NaN in them --> model can't handle this
            
        else
            
            % 1 = linear --> y = a*x + b
            try     %we add a try/catch statement. Keeps the model running if fitnlm model gets an error.
                %errors possible are: NaN, inf at some elements
                %get initial coefficients for regression function
                b1 = (y(ac_max)-y(ac_min)) / (x(ac_max)-x(ac_min));
                b2 = y(ac_max) - b1*x(ac_max);
                beta0 = [b1 b2];    %Initial value of coefficients
                %make model
                modelfun = @(b,x)b(1)*x(:,1)+b(2);
                model_linear = fitnlm(x,y,modelfun,beta0);
                %plot regression
                f = figure('visible', 'off');
                scatter(x,y,40,'b','o');
                hold on
                scatter(xOutliers,yOutliers,40,'r','x');
                a = double(model_linear.Coefficients(1,1)); %retrieve first coefficient
                b = double(model_linear.Coefficients(2,1)); %retrieve second coefficient
                y_est = a * x + b;                          %estimated values for regression function
                plot(x, y_est,'b');
                %retrieve p-value of the overall model
                [p_linear] = coefTest(model_linear);
            catch
                error_count = error_count + 1;  %count number of errors
                error_par(error_count) = i;     %store parameter number that gives error
            end
            
            % 2 = quadratic --> y = a*x^2 + b*x + c
            try     %we add a try/catch statement. Keeps the model running if fitnlm model gets an error.
                %errors possible are: NaN, inf at some elements
                %get initial coefficients for regression function
                b2 = (y(ac_max)-y(ac_min)) / (x(ac_max)-x(ac_min));
                b3 = y(ac_max) - b2*x(ac_max);
                beta0 = [b1 b2 b3]; %Initial value of coefficients
                %make model
                modelfun = @(b,x)   b(1)*x(:,1).^2 + b(2)*x(:,1) + b(3);
                model_quadratic = fitnlm(x,y,modelfun,beta0);
                %plot regression
                a = double(model_quadratic.Coefficients(1,1));  %retrieve first coefficient
                b = double(model_quadratic.Coefficients(2,1));  %retrieve second coefficient
                c = double(model_quadratic.Coefficients(3,1));  %retrieve third coefficient
                y_est = a*x_plot.^2 + b*x_plot + c;             %estimated values for regression function
                plot(x_plot, y_est, 'r')
                %retrieve p-value of the overall model
                [p_quadratic] = coefTest(model_quadratic);
            catch
                error_count = error_count + 1;  %count number of errors
                error_par(error_count) = i;     %store parameter number that gives error
            end
            
            % 3 = power of x --> y = a + b*x^c
            try     %we add a try/catch statement. Keeps the model running if fitnlm model gets an error.
                %errors possible are: NaN, inf at some elements
                %get initial coefficients for regression function
                b2 = (y(ac_max)-y(ac_min)) / (x(ac_max)-x(ac_min));
                b1 = y(ac_max) - b1*x(ac_max);
                b3 = 1;
                beta0 = [b1 b2 b3]; %Initial value of coefficients
                %make model
                modelfun = @(b,x)   b(1)+b(2)*x(:,1).^b(3);
                model_exp_add = fitnlm(x,y,modelfun,beta0);
                %plot regression
                a = double(model_exp_add.Coefficients(1,1));    %retrieve first coefficient
                b = double(model_exp_add.Coefficients(2,1));    %retrieve second coefficient
                c = double(model_exp_add.Coefficients(3,1));    %retrieve third coefficient
                y_est = a + b*x_plot.^c;                        %estimated values for regression function
                plot(x_plot, y_est, 'g');
                %retrieve p-value of the overall model
                [p_exp_add] = coefTest(model_exp_add);
            catch
                error_count = error_count + 1;  %count number of errors
                error_par(error_count) = i;     %store parameter number that gives error
            end
            
            % 4 = power of x no constant --> y = a*x^b
            try     %we add a try/catch statement. Keeps the model running if fitnlm model gets an error.
                %errors possible are: NaN, inf at some elements
                b1 = (y(ac_max)-y(ac_min)) / (x(ac_max)-x(ac_min));
                b2 = 1;
                beta0 = [b1 b2];    %Initial value of coefficients
                %make model
                modelfun = @(b,x)   b(1)*x(:,1).^b(2);
                model_exp = fitnlm(x,y,modelfun,beta0);
                %plot regression
                a = double(model_exp.Coefficients(1,1));    %retrieve first coefficient
                b = double(model_exp.Coefficients(2,1));    %retrieve second coefficient
                y_est = a*x_plot.^b;                        %estimated values for regression function
                plot(x_plot, y_est, 'y');
                %retrieve p-value of the overall model
                [p_exp] = coefTest(model_exp);
            catch
                error_count = error_count + 1;  %count number of errors
                error_par(error_count) = i;     %store parameter number that gives error
            end
            
            %safe plots of all regressions per parameter
            xlabel(char(cellstr(ParNames(1,i))),'FontSize', 16)
            ylabel([char(cellstr(ParNames(1,2))) ' in Millions ['  num2str(obj.DataSets.UserSettings.ListPriceDataYear) '  US$]'],'FontSize', 18)
            set(gca,'FontSize',12)
%             title({['Regression analysis of ' char(cellstr(ParNames(1,i))) ' vs ' char(cellstr(ParNames(1,2)))]})
            if isempty(xOutliers) == 1 %make legend, including regression equation and correlation coefficient
                h = legend( 'accepted data points', ...
                    ['y = a\cdotx + b  (R^2 = ' num2str(model_linear.Rsquared.Ordinary) ')'], ...
                    ['y = a\cdotx^2 + b\cdotx + c  (R^2 = ' num2str(model_quadratic.Rsquared.Ordinary) ')'], ...
                    ['y = a + b\cdotx^c  (R^2 = ' num2str(model_exp_add.Rsquared.Ordinary) ')'], ...
                    ['y = a\cdotx^b  (R^2 = ' num2str(model_exp.Rsquared.Ordinary) ')'], ...
                    'Location', 'SouthOutside');
                LEG = findobj(h,'type','text');
                set(LEG,'FontSize',16)
            else %if we have no outliers, different legend is needed
                h = legend( 'accepted data points','outliers', ...
                    ['y = a\cdotx + b  (R^2 = ' num2str(model_linear.Rsquared.Ordinary) ')'], ...
                    ['y = a\cdotx^2 + b\cdotx + c  (R^2 = ' num2str(model_quadratic.Rsquared.Ordinary) ')'], ...
                    ['y = a + b\cdotx^c  (R^2 = ' num2str(model_exp_add.Rsquared.Ordinary) ')'], ...
                    ['y = a\cdotx^b  (R^2 = ' num2str(model_exp.Rsquared.Ordinary) ')'], ...
                    'Location', 'SouthOutside');
                LEG = findobj(h,'type','text');
                set(LEG,'FontSize',16)
            end
            if obj.DataSets.UserSettings.Plots == 1
                saveas(f, [pwd '/Plots/CostEstimationOutputs/RegressionPlots/Parameter class ' className ' parameter ' num2str(i) '.'  format]);
                %matlab2tikz([pwd '/Plots/CostEstimationOutputs/RegressionPlots/Parameter class ' className ' parameter ' num2str(i) '.tikz'], ...
                %    'height', '\figureheight', 'width', '\figurewidth','showinfo',false);
            end
            hold off
            
            %select models with p-value < 0.05
            pValues = [p_linear p_quadratic p_exp_add p_exp];       %store all p-values in one array
            allModelsR2=[model_linear.Rsquared.Ordinary             %store all R2 in one array
                model_quadratic.Rsquared.Ordinary
                model_exp_add.Rsquared.Ordinary
                model_exp.Rsquared.Ordinary];
            [sortR2, number] = sort(allModelsR2);                   %sort all R2 from low to high
            if sortR2(4) > 0.8 && pValues(number(4))<0.05
                model_num = number(4);  %if highest R2 has good p-value this is the best model
            elseif sortR2(3) > 0.8 && pValues(number(3))<0.05
                model_num = number(3);  %if second highest R2 has good p-value this is the best model
            elseif sortR2(2) > 0.8 && pValues(number(2))<0.05
                model_num = number(2);  %if third highest R2 has good p-value this is the best model
            elseif sortR2(1) > 0.8 && pValues(number(1))<0.05
                model_num = number(1);  %if fourth highest R2 has good p-value this is the best model
            else    %if none has R2>0.8 and pValue smaller than 0.05 take max R2
                [R2_max, model_num] = max(allModelsR2);
            end
            
            %store best model
            if model_num == 1
                best_model = model_linear;
            elseif model_num == 2
                best_model = model_quadratic;
            elseif model_num == 3
                best_model = model_exp_add;
            else
                best_model = model_exp;
            end
            
            %Store model for parameter to correct part model struct
            modelsWing.(['model_par' num2str(i)]) = best_model;
            %store number of best model for parameter number
            par = find(reg_type(:,1) == i);
            reg_type(par,2) = model_num;
            %Store model data to array
%             RegressionModel.(modelDataName)(i,1) = i;                                          %first column is parameter number
            RegressionModel.(modelDataName)(i,2) = reg_type(par,2);                            %second column is regression function type number
            RegressionModel.(modelDataName)(i,3) = double(best_model.Rsquared.Ordinary);       %third column is R2
            RegressionModel.(modelDataName)(i,4) = double(best_model.RMSE);                    %fourth column is RMSE
            RegressionModel.(modelDataName)(i,5) = pValues(model_num);                         %fifth column is p-value of model
            RegressionModel.(modelDataName)(i,6) = double(best_model.Coefficients(1,1));       %sixth column is firt regression coefficient
            RegressionModel.(modelDataName)(i,7) = double(best_model.Coefficients(2,1));       %seventh column is second regression coefficient
            if (best_model.NumCoefficients) == 3 %if we have three coefficients for regression model
                RegressionModel.(modelDataName)(i,8) = double(best_model.Coefficients(3,1));   %eight column is third regression coefficient
            end
          
        end
        
    end
    % At this point we have the best model for every parameter in a parameter
    % class. Now we need to filter it for models that are not good enough:
    % Delete rows in modelData which:
    %-have R^2 smaller than 0.8
    %-don't exist
    %-too large p-value
    %-for which we don't know value for design aircraf
    tooSmallR2 = find(RegressionModel.(modelDataName)(:,3) < R2acc);                  %too small R^2
    
    if parClass == 1 && strcmp(obj.Aircraft.Type, 'Prandtl')        %wing
        noValueDesign = find(obj.DataSets.designFrontWing == -1);   %Use front wing, but same goes for rear wing
    elseif parClass == 1 %wing
        noValueDesign = find(obj.DataSets.designWing == -1);        %no value
    elseif parClass == 2 && strcmp(obj.Aircraft.Type, 'Canard')     %HT  
        noValueDesign = find(obj.DataSets.designCanard == -1);      %no value for design aircraft
    elseif parClass == 2 && strcmp(obj.Aircraft.Type, 'Prandtl') || strcmp(obj.Aircraft.Type, 'OvalBlendedWingBody') %if PP or BWB no HT or canard  %HT
        noValueDesign = [];                                         %no value for design aircraft
    elseif parClass == 2 %HT
        noValueDesign = find(obj.DataSets.designHT == -1);          %no value for design aircraft
    elseif parClass == 3 %VT
        noValueDesign = find(obj.DataSets.designVT == -1);              %no value for design aircraft
    elseif parClass == 4 %fuselage
        noValueDesign = find(obj.DataSets.designFuselage == -1);        %no value for design aircraft
    elseif parClass == 5 %engine
        noValueDesign = find(obj.DataSets.designEngine == -1);          %no value for design aircraft
    elseif parClass == 6 %landing gear
        noValueDesign = find(obj.DataSets.designMainGear == -1);        %no value for design aircraft, NB: I use designMainGear, but could have used designNoseGear
    else %other
        noValueDesign = find(obj.DataSets.designOther == -1);           %no value for design aircraft
    end
    tooLargeP = find(RegressionModel.(modelDataName)(:,5) > pValueAcc); %too large p-value
    notAccepted = unique([tooSmallR2; noValueDesign'; tooLargeP]);      %all parameters not accepted
    RegressionModel.(modelDataName)(notAccepted,:) = [];                %delete these parameters
end

%% Add regression models needed for unconventional parts
%FrontWing = Wing
RegressionModel.modelDataFrontWing = RegressionModel.modelDataWing;
%RearWing = Wing
RegressionModel.modelDataRearWing = RegressionModel.modelDataWing;
%Connector = VT
RegressionModel.modelDataConnector = RegressionModel.modelDataVT;
%Canard = HT
RegressionModel.modelDataCanard = RegressionModel.modelDataHT;

%% save 
%Save to struct and as .mat file
save('AnalysisModules/@CostEstimation/InputFiles/RegressionModel.mat','RegressionModel')
%Also save to obj.DataSets
obj.DataSets.RegressionModel = RegressionModel;




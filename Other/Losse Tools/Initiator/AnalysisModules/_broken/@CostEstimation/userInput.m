function userInput(obj)

%This file allows for a manual user input and help.
%NB: only the main parameters can be changed.

%% Check compatibility with the version of the user
%This is done since the Statistical Toobox needed for this module requires
%that the user has release r2013 installed
v = version('-release');
if strcmp(v,'2013b') == 0
    disp('This code was written for MATLAB r2013b.')
    disp('The Statistical Toolbox of previous releases may not be compatible with this release.')
end
clear v

%% Ask if the user needs help and if necessary, provide the required information
disp('You can also change the input in the file: CostData.xml.')
needHelp = input('Do you need help with the input? (1) Yes, please (0) No, I am an experienced user: ');

while needHelp == 1
    disp('(1) Run the cost estimation tool based on an initial list price.')
    disp('(2) Run the cost estimation tool based on a predefined quantity of aircraft to produce.')
    runType = input('How would you like to run the cost estimation module: ');
    
    switch runType
        case 1
            obj.DataSets.UserSettings.CostViaLP = 1;
        case 2
            obj.DataSets.UserSettings.CostViaLP = 0;
    end
    
    %Ask for specific input for each type of run
    if runType == 1
        %Ask for the coefficient of determination
        disp('The coefficient of determination (R^2) expresses the qualitity of the regression fit. Example: 0.8')
        R2 = input('What is the minimum acceptable R^2: ');
        obj.DataSets.RegressionSettings.AcceptableR2 = R2;
        %Ask for the pValue
        disp('The p-value shows if there is a valid relation between indepedent and depedent variables. Value should be below 0.10.')
        pValue = input('What is the maximum allowable pValue: ');
        obj.DataSets.RegressionSettings.AcceptablePvalue = pValue;
    else
        %Ask for the amount of aircraft to produce
        Qprod = input('How many aircraft would you like to produce: ');
        obj.DataSets.UserSettings.QuantityProduce = Qprod;
    end
    
    %Ask for input needed for program parameters
    programHelp = input('Do you need help with the program parameters input? (1) Yes, please (0) No, thank you: ');
    if programHelp == 1
        %Ask for the production rate
        if runType == 1
            disp('Example: 120')
            prodRate = input('What is the yearly production rate: ');
            obj.DataSets.UserSettings.ProductionRate = prodRate;
        else
            prodRate_run2 = Qprod/10;
            disp(['Your production rate should be smaller than ' prodRate_run2  '.'])
            prodRate = input('What is the yearly production rate: ');
            obj.DataSets.UserSettings.ProductionRate = prodRate;
        end
        
        %Ask for the earnings rate
        disp('Example: 0.10')
        earnRate = input('What is the earnings rate: ');
        obj.DataSets.UserSettings.EarningsRate = earnRate;
        %Ask for the discount rate
        disp('Example: 0.07')
        discountRate = input('What is the discount rate: ');
        obj.DataSets.UserSettings.DiscountRate = discountRate;
        %Ask for the earnings rate
        disp('Example: 0.05')
        interestRate = input('What is the interest rate: ');
        obj.DataSets.UserSettings.InterestRate = interestRate;
    end   
    
    %Ask if the user wants any plots
    plots = input('Do you want to have plots as an output? (1) Yes, please (0) No, thank you: ');
    obj.DataSets.UserSettings.Plots = plots;
    
    %Ask if the user wants a sensitivity analyis of design, production and operating
    %phase
    sensitivity = input('Do you want to perform a sensitivity analysis? (1) Yes, please (0) No, thank you: ');
    obj.DataSets.UserSettings.Sensitivity = sensitivity;
    
    needHelp = input('Do you still need help? (1) Yes, please (0) No, I am ready to start: ');
end
disp('Thank you for you input. The cost estimation module has started!')


end
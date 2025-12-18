%%% Description
%
% For the code description refer to Main.m. This script simply evaluates
% Main.m in a loop to perform an fmincon optmization
%
%%% Reynard de Vries
%%% TU Delft
%%% Date created: 21-08-19
%%% Last modified: 26-08-19

clc
clear all
close all
tic


%% Input settings

% Run 1: only CD0, e, eta_gt, R_div; design point in interior of WP-WS space
%{
% Variable names (main variable)    (also applied to)
ParaNames =  {'p.eta_GT';
              'a.CD0_clean';
              'a.e_clean';
              'MA_in.R_div'};

% Lower bound &         upper bound of variables
bounds = [0.9*0.26      1*0.26      % eta_GT
          0.024         0.029       % CD0
          0.6           0.8         % e
          150000        300000];    % R_div

% Initial point: select randomly to see if it leads to different local
% minima, or select based on previous runs
% x0 = rand(4,1);
x0 = [  0.301232326232297
        0.631052370964475
        0.789783908891685
        0.892142533059807];
%}

% Run 2: aero paramters, eta_gt, R_div; design point at edge of space
%{
% Variable names (main variable)    (also applied to)
ParaNames =  {'p.eta_GT';
              'a.CD0_clean';
              'a.e_clean';
              'MA_in.R_div';
              'a.dCD0_TO';
              'a.dCD0_L';
              'a.de_TO';
              'a.de_L';
              'a.dCL_minD_TO';
              'a.dCL_minD_L'};

% Lower bound &         upper bound of variables
bounds = [0.9*0.26      1*0.26      % eta_GT
          0.024         0.029       % CD0
          0.6           0.8         % e
          150000        300000      % R_div
          0.005         0.015       % dCD0 TO
          0.035         0.055       % dCD0 L
          0             0.1         % de TO
          0.1           0.15        % de L
          -0.1          0.1         % dCL_minD TO
          -0.1          0.1];       % dCL_minD L

% Initial point: select randomly to see if it leads to different local
% minima, or select based on previous runs
% x0 = rand(10,1);
x0 = [  0.373037415422676
        0.671161214846573
        0.322559844931196
        0.794008119635024
        0.527824652839701
        0.499822144185472
        0.455379237460288
        0.500271692153572
        0.416998205059730
        0.500594423249493];
%}

% Run 3: same but with felix's CFD aero fixed
%{
% Variable names (main variable)    (also applied to)
ParaNames =  {'p.eta_GT';
              'MA_in.R_div';
              'a.dCD0_TO';
              'a.dCD0_L';
              'a.de_TO';
              'a.de_L';
              'a.dCL_minD_TO';
              'a.dCL_minD_L'};

% Lower bound &         upper bound of variables
bounds = [0.9*0.26      1*0.26      % eta_GT
          200000        300000      % R_div
          0.005         0.015       % dCD0 TO
          0.035         0.055       % dCD0 L
          0             0.1         % de TO
          0.1           0.15        % de L
          -0.1          0.1         % dCL_minD TO
          -0.1          0.1];       % dCL_minD L

% Initial point: select randomly to see if it leads to different local
% minima, or select based on previous runs
% x0 = rand(8,1);
x0 = [  0.935658057115961
        0.679312259498992
        0.505968139420517
        0.493295772200531
        0.323156479329961
        0.452421873580228
        0.580008661796253
        0.446392249053204];
%}

% Run 4: same but with felix's CFD aero fixed, & no diversion (45 mins
% loiter at cruise altitude instead)
% Variable names (main variable)    (also applied to)
ParaNames =  {'p.eta_GT';
              'a.dCD0_TO';
              'a.dCD0_L';
              'a.de_TO';
              'a.de_L';
              'a.dCL_minD_TO';
              'a.dCL_minD_L'};

% Lower bound &         upper bound of variables
bounds = [0.8*0.26      1*0.26      % eta_GT
          0.005         0.015       % dCD0 TO
          0.035         0.055       % dCD0 L
          0             0.1         % de TO
          0.1           0.15        % de L
          -0.1          0.1         % dCL_minD TO
          -0.1          0.1];       % dCL_minD L

% Initial point: select randomly to see if it leads to different local
% minima, or select based on previous runs
% x0 = rand(7,1);
x0 = [  0.564377255348626
        0.544536368004485
        0.499914983334766
        0.419014882884537
        0.500008817522882
        0.365529410087120
        0.500112114314489];
    
% Payloard-range combinations to be evaluated
%      MA_in.PL     MA_in.R
PLR = [1960         396000;
       1325         1280000;
       547          2361000]; 

% Target fuel mass of each PL-R combination
Mftarget = [540; 1175; 1953];


%% Optimizer
      
% Solver settings
options = optimoptions('fmincon','Display','iter','PlotFcn',...
  {'optimplotfval','optimplotx','optimplotfirstorderopt','optimplotstepsize'},...
  'OptimalityTolerance',1e-4,'StepTolerance',1e-8,'UseParallel',1);

% Create anonymous function
fObj = @(x) SizeAircraft(x,ParaNames,bounds,PLR,Mftarget);

% Call solver
x = fmincon(fObj,x0,[],[],[],[],zeros(size(x0)),ones(size(x0)),[],options);

% Display results
disp('________________________________________')
disp('Results:')
Results = NaN(size(x0));
for i = 1:size(bounds,1)
    Results(i) = bounds(i,1) + x(i)*(bounds(i,2)-bounds(i,1));
    disp([ParaNames{i} ' = ' num2str(Results(i))]);
end

% Finished
disp('________________________________________')
disp(['Completed on ' datestr(clock) '. Total run time: ' ...
    num2str(toc/60,'%.0f') ' mins.'])

% Save optimization results
save('OptimizationResults.mat')


%% Main sizing function
function [J] = SizeAircraft(x,ParaNames,bounds,PLR,Mftarget)

% Number of variables 
nDims = size(ParaNames,1); 
nPLR = size(PLR,1);

% Objective function for each PL-R combination
Js = NaN(nPLR,1);

% Loop over payload-range combinations
for kk = 1:nPLR
    
    % Clear previously generated data
    if kk >1
        clearvars -except kk Js nPLR nDims PLR bounds ParaNames x Mftarget
    end
        
    % Assign input
    InputDo228NG;
    
    % Update program settings values
    s.plotWPWS = 0;
    s.plotMA = 0;
    s.plotPowertrain = 0;
    s.Polar.plot = 0;
    s.Env.plot = 0;
    s.LandingCheck.plot = 0;
    s.printMessages = 0;
    
    % Assign payload-range requirements
    MA_in.PL = PLR(kk,1);
    MA_in.R = PLR(kk,2);
    
    % Assign design parameters
    ParaVals = NaN(1,nDims);
    for i = 1:nDims
        
        % Un-scale design vector
        ParaVals(i) = bounds(i,1) + x(i)*(bounds(i,2)-bounds(i,1));
        
        % Assign
        eval([ParaNames{i,1} '= ParaVals(i);'])
    end
    
    % If an error is returned, ignore and save NaN's + warning
    try
        
        % Check input is consistent
        if s.printMessages == 1
            disp([s.levelString '> Checking powertrain input settings'])
        end
        CheckInput;
        
        % Generate wing-loading power-loading diagrams
        if s.printMessages == 1
            disp([s.levelString '> Evaluating W/S-W/P diagram'])
        end
        WP_WS_diagram;
        
        % Run mission analysis
        if s.printMessages == 1
            disp([s.levelString '> Starting Mission Analysis'])
        end
        MissionAnalysis;
        
        % Evaluation of multiple altitude
        %{
    % Iterate to obtain optimum altitude?
    OptimizeAltitude = 0;
    hBounds = [10000 40000]*0.3048; % Min/max altitude bounds [m]
    dh = 2500*0.3048;               % Max altitude reduction in case cruise altitude not reached [m]
    polyOrder = 4;                  % Order of polynomial fit for altitude optimum
    nFit = 5;                       % Number of altitudes sampled to generate fit
    
        % Evaluate once if altitude is fixed
        if OptimizeAltitude ~= 1
        else
        
        
            % Check if input is consistent
            disp([s.levelString '> Checking powertrain input settings'])
            CheckInput;
            
            % Display start of altitude optimization
            disp([s.levelString '> Creating altitude fit'])
            s.levelString = ['  ' s.levelString];
            
            % Evaluate different heights (in decreasing order)
            hArray = linspace(hBounds(2),hBounds(1),nFit);
            hPREE = NaN(size(hArray));
            idx = 1;
            while idx <= nFit
                
                % Assign altitude
                m.cr.h = hArray(idx);
                
                % Evaluate this altitude; if it is too high for the
                % AC to converge; reduce altitude
                try
                    
                    % Call sizing function
                    disp([s.levelString '> Evaluating W/S-W/P diagram, altitude '...
                        num2str(idx) ' of ' num2str(nFit)])
                    WP_WS_diagram;
                    disp([s.levelString '> Starting Mission Analysis, altitude '...
                        num2str(idx) ' of ' num2str(nFit)])
                    MissionAnalysis;
                    
                    % Compute minimization criterion: PREE
                    if isnan(M.bat_miss)
                        hE_miss = 0 + M.f_miss*p.SE.f;
                    else
                        hE_miss = M.bat_miss*p.SE.bat + M.f_miss*p.SE.f;
                    end
                    hPREE(idx) = MA_in.R*MA_in.PL*9.81/hE_miss;
                    
                    % Check what sort of error was returned
                catch hError
                    
                    % If nominal climb/descent required more than
                    % nominal mission range, reduce maximum
                    % altitude evaluated. Also set this as the new
                    % "upper" limit for the optimum
                    if strcmp(hError.message,...
                            'Climb and descent require more than the specified nominal mission range')
                        
                        % Reset altitude query array
                        hArray = linspace(hArray(1)-dh,hBounds(1),nFit);
                        
                        % Set counter to 1 for next loop
                        idx = 0;
                        disp([s.levelString '> Climb/descent take too long, reducing max altitude'])
                        
                        % Give error if new max altitude is lower
                        % than lower bound
                        if hArray(1) <= hBounds(1)
                            error('Maximum altitude is lower than minimum altitude')
                        end
                        
                        % If a different error is captured, pass on to
                        % outer try-catch and continue
                    else
                        error(hError.message)
                    end
                end
                
                % Update counter
                idx = idx + 1;
            end
            
            % Scale altitude array
            xScaled = (hArray-mean(hArray))/std(hArray);
            
            % Create polyfit
            pp = polyfit(xScaled,hPREE,polyOrder);
            
            % Evaluate fit on a fine grid
            hFit = linspace(min(hArray),max(hArray),1000);
            xFitScaled = (hFit-mean(hArray))/std(hArray);
            hPREEFit = polyval(pp,xFitScaled);
            
            % Determine optimum altitude
            [PREEMax,idxMax] = max(hPREEFit);
            hOpt = hFit(idxMax);
            
            % Save data related to optimum altitude
            Store.hOpt(ii) = hOpt;
            Store.hOptFit{ii}.hArray = hArray;
            Store.hOptFit{ii}.hPREE = hPREE;
            Store.hOptFit{ii}.hFit = hFit;
            Store.hOptFit{ii}.hPREEFit = hPREEFit;
            
            % Assign new altitude
            m.cr.h = hOpt;
            
            % Call sizing function
            s.levelString = s.levelString(3:end);
            disp([s.levelString '> Evaluating W/S-W/P diagram, optimum altitude'])
            WP_WS_diagram;
            disp([s.levelString '> Starting Mission Analysis, optimum altitude'])
            MissionAnalysis;
            
            %                     % Plot for checking altitude fit
            %                     figure(1000+ii)
            %                     hold on; grid on; box on;
            %                     plot(hArray,hPREE,'or')
            %                     plot(hFit,hPREEFit,'-b')
            %                     if isnan(M.bat_miss); aux = 0 + M.f_miss*p.SE.f;
            %                     else aux = M.bat_miss*p.SE.bat + M.f_miss*p.SE.f; end
            %                     PlotPREE = MA_in.R*MA_in.PL*9.81/aux;
            %                     plot(hOpt,PlotPREE,'xg')
            %                     legend('Evaluated','Fitted','Optimum')
            %                     drawnow
        end
        %}
        
        % Compute objective function
        err1 = abs((M.TOM-6400)/6400);
        err2 = abs((M.GT-349.2)/349.2);
        err3 = abs((M.f-Mftarget(kk))/Mftarget(kk));
        err4 = abs((aircraft.Sw-32)/32);
        w1 = 2;
        w2 = 1;
        w3 = 1;
        w4 = 1;
        Js(kk) = (w1*err1 + w2*err2 + w3*err3 + w4*err4)/(w1+w2+w3+w4);
        
    % In case of error, return NaN
    % If this happens in the first iteration, fmincon will crash because 
    % the initial point is not valid. 
    catch ME
        Js(kk) = NaN;
        if s.printMessages == 1
            disp([s.levelString '> Code has encountered an error'])
            disp(ME.message)
        end
    end
end

% Compute average objective function
J = mean(Js);

% End of function
end








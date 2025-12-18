%%% Description
%
% For the code description refer to Main.m. This script simply evaluates
% Main.m in a loop to obtain parameter sweeps
%
%%% Reynard de Vries
%%% TU Delft
%%% Date created: 15-11-18
%%% Last modified: 23-05-19


%% Input settings

% Initialize code
clc
clear all
close all
tic

% Reset seed
c = clock;
rng(c(6));
clear c;


%% Create LHS design space

% Variable names (main variable)    (also applied to)
ParaNames =  {'m.cr.M',        '';
              'MA_in.R',       '';
              'MA_in.PL',      '';
              'p.SP.EM',       '';
              'etaEMFactor',   '';
              'LDFactor',      '';
              'ShaftRatio',    ''};

% Vary all parameters          
% Lower bound &         upper bound of variables
Bounds = [0.4           0.65        % M
          250*1852      2000*1852   % R
          5000          20000       % PL
          4000/1.3      15000/1.3   % SP_EM
          -1            1           % eta_EM factor (linear scaling till 100%)
          0.5           1.5         % L/D fraction
          0             1.0];       % shaft power ratio

% Iterate to obtain optimum altitude?
OptimizeAltitude = 1;

% Min/max altitude bounds [m]
hBounds = [10000 40000]*0.3048;

% Max altitude reduction in case cruise altitude not reached [m]
dh = 2500*0.3048;

% Order of polynomial fit for altitude optimum 
polyOrder = 4;

% Number of altitudes sampled to generate fit
nFit = 5;
      
% Number of points to sample
nPoints = 120;          
% NB: average run time per point without aero-propulsive model: 13s (approx
% 3.6h per 1000 points). "Store" array needs around 25 kB per point,
% depending on the variables that are saved, so approx 25 MB per 1000
% points. If altitude is optimized, multiply expected run time by nFit+1(!)
% -> Now: approx 1 min per point for HEP with hOpt

% Number of dimensions
nDims = size(ParaNames,1);              

% Generate LHS space
X_norm = lhsdesign(nPoints,nDims,'criterion','correlation');

% Scale to dimensional range 
X = bsxfun(@plus,Bounds(:,1)',bsxfun(@times,X_norm,...
                        (Bounds(:,2)'-Bounds(:,1)')));

% Save filename
SaveFn = 'PTE_case5_run1_TEST';


%% Main loop

% Check that X-array is ok (distinct) before continuing: if multiple Matlab
% instances are opened, they might share the same seed of the random
% function generator, so then X will be the same
disp(X_norm(end,:))
disp('Check that last row of X_norm is correct, then press F5 to continue')
keyboard

% Initialize loop counters
Store.ErrorLog = cell(nPoints,1);

% Loop over all combinations of the hyperspace
for ii = 1:nPoints
    
    % Display progress
    if ii == 1
        disp(['> Starting run ' num2str(ii) ' of '...
            num2str(nPoints) '. Run time: ' num2str(toc,'%.1f') ...
            ' seconds. It is now ' datestr(clock)])
    else
        Tused = toc;
        deltaT = Tused/(ii-1);
        SecsLeft = deltaT*(nPoints-ii+1);
        disp(['> Starting run ' num2str(ii) ' of ' num2str(nPoints) ...
            '. Run time: ' num2str(toc,'%.1f') ...
            ' seconds. Estimated time remaining: '...
            datestr(seconds(SecsLeft),'HH:MM:SS')])
    end
    
    % Clear previously generated data
    clearvars -except ii Store Bounds ParaNames nPoints X ...
        X_norm nDims SaveFn polyOrder nFit hBounds OptimizeAltitude dh
    
    % Reset default input
    Input;
    
    % Update program settings values
    s.plotWPWS = 0;
    s.plotMA = 0;
    s.plotPowertrain = 0;
    s.plotTc = 0;
    s.Polar.plot = 0;
    s.Env.plot = 0;
    s.LandingCheck.plot = 0;
    s.levelString = ['  ' s.levelString];
    s.SaveFn = SaveFn;
    
    % Assign parameters
    for jj = 1:nDims
        eval([ParaNames{jj,1} '= X(ii,jj);'])
        if ~isempty(ParaNames{jj,2})
            eval([ParaNames{jj,2} '= X(ii,jj);'])
        end
    end
    
    % Use MA controls of cruise segment for WP/WS too
    s.UseMAControls = 0;
    
    % Manual modification of variables (will only work with corresponding
    % input variables) (skip landing!)
    p.eta_EM1 = p.eta_EM1 + (1-p.eta_EM1)*etaEMFactor;
    p.eta_EM2 = p.eta_EM2 + (1-p.eta_EM2)*etaEMFactor;
    p.eta_PM = p.eta_PM + (1-p.eta_PM)*etaEMFactor;
    m.cr.Phi = ShaftRatio;
    m.ss.Phi = ShaftRatio;
    m.cI.Phi = ShaftRatio;
    m.TO.Phi = ShaftRatio;
    MA_in.cl.Phi = [ShaftRatio ShaftRatio];
    MA_in.cr.Phi = [ShaftRatio ShaftRatio];
    MA_in.de.Phi = [ShaftRatio ShaftRatio];
    MA_in.Dcl.Phi = [ShaftRatio ShaftRatio];
    MA_in.Dcr.Phi = [ShaftRatio ShaftRatio];
    MA_in.Dde.Phi = [ShaftRatio ShaftRatio];
    a.de_L = a.de_L + a.e_clean*(1-LDFactor);
    a.de_TO = a.de_TO*LDFactor;
    a.e_clean = a.e_clean*LDFactor;
    a.dCD0_L = a.dCD0_L + (a.CD0_clean + a.dCD0_LG)*(1-1/LDFactor);
    a.dCD0_TO = a.dCD0_TO/LDFactor;
    a.dCD0_LG = a.dCD0_LG/LDFactor;
    a.CD0_clean = a.CD0_clean/LDFactor;
    f.W.EM = @(P) P/p.SP.EM;
    
    % If an error is returned, ignore and save NaN's + warning
    try
        
        % Evaluate once if altitude is fixed
        if OptimizeAltitude ~= 1
            
            % Check input is consistent
            disp([s.levelString '> Checking powertrain input settings'])
            CheckInput;
            
            % Generate wing-loading power-loading diagrams
            disp([s.levelString '> Evaluating W/S-W/P diagram'])
            WP_WS_diagram;
            
            % Run mission analysis
            disp([s.levelString '> Starting Mission Analysis'])
            MissionAnalysis;
            
        % Optimize cruise altitude if required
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
        
        % Generate additional plots if desired
        % I. Powertrain plots
        if s.plotPowertrain == 1
            disp([s.levelString '> Generating powertrain plots'])
            P_path.cr = structfun(@(x) 1./x/m.cr.f*M.TOM*c.g/1e6,...
                WP_path.cr,'UniformOutput',0);
            P_path.TO = structfun(@(x) 1./x/m.TO.f*M.TOM*c.g/1e6,...
                WP_path.TO,'UniformOutput',0);
            P_path.L = structfun(@(x) 1./x/m.L.f*M.TOM*c.g/1e6,...
                WP_path.L,'UniformOutput',0);
            [s.figs(end+1)] = PlotPowertrain(P_path.cr,WS.cr,...
                WSdes.(s.SelDes),s.figStart+size(s.figs,2),'%6.2f',...
                'Cruise constraint [MW]');
            [s.figs(end+1)] = PlotPowertrain(P_path.TO,WS.TO,...
                WSdes.(s.SelDes),s.figStart+size(s.figs,2),'%6.2f',...
                'Take-off constraint [MW]');
            [s.figs(end+1)] = PlotPowertrain(P_path.L,NaN,...
                NaN,s.figStart+size(s.figs,2),'%6.2f',...
                'Landing constraint [MW]');
            clear('P_path')
        end
        
        % II. Aerodynamic polar in cruise conditions
        if s.Polar.plot == 1
            disp([s.levelString '> Generating cruise polar'])
            [~,~,~,~,~] = CreateLiftDragPolarMap(WSdes.(s.SelDes),'cr',a,p,f,s,1);
        end
        
        % III. Power-control envelopes
        if s.Env.plot == 1
            disp([s.levelString '> Generating power-control envelope(s)'])
            [s] = CreatePowerControlEnvelope(p,s,f,c,WPdes,AEROdes,MA,M);
        end
        
        % IV. Add drag requirements to stall constraint
        if s.LandingCheck.plot == 1
            disp([s.levelString '> Adding landing drag requirements'])
            [s,AEROdes] = CreateLandingDragRequirements_v2(a,m,p,f,s,c,WSdes,WPdes,AEROdes);
        end
        
        % Check warnings: Thust coefficient exceeded in constraint x.
        % The index x corresponds to the constraint shown in the Tc
        % figure, in subplot x.
        TcExceeded = NaN(1,length(warnings));
        for x = 1:length(warnings)
            if any(warnings{x}==2)
                TcExceeded(x) = 1;
            else
                TcExceeded(x) = 0;
            end
        end
        
        % Check warnings: Installed PT component power exceeded in
        % mission segment x. Mission segments given in the variable
        % "names".
        PavailExceeded = NaN(1,length(names));
        for x = 1:length(names)
            if any(MA.(names{x}).limits > 0)
                PavailExceeded(x) = 1;
            else
                PavailExceeded(x) = 0;
            end
        end
        
        % If the code crashed, provide NaNs as output and issue a
        % warning
        OEM1 = M.OEM;
        errorEncountered = 0;
        
    catch ME
        M.f = NaN; M.f_miss = NaN; M.bat = NaN; M.bat_miss = NaN;
        M.bat_e = NaN; M.bat_p = NaN; M.EM1 = NaN; M.EM2 = NaN;
        M.GT = NaN; M.w = NaN; M.OEM = NaN; M.TOM = NaN; M.PL =NaN;
        TcExceeded = NaN;
        PavailExceeded = NaN;
        MA.FF_tot = MA_in.FF_tot0;
        MA.FF_miss = MA_in.FF_miss0;
        MA.DOH_tot =MA_in.DOH_tot0;
        MA.DOH_miss = MA_in.DOH_miss0;
        OEM1 = MA_in.OEM;
        disp([s.levelString '> Code has encountered an error'])
        Store.ErrorLog{ii} = ME;
        errorEncountered = 1;
    end
    
    % Store results
    Store.M{ii} = M;
    Store.TcExceeded{ii} = TcExceeded;
    Store.PavailExceeded{ii} = PavailExceeded;
    Store.MA_in{ii} = MA_in;
    Store.WSdes{ii} = WSdes.(s.SelDes);
    Store.WPdes{ii} = WPdes.(s.SelDes);
    Store.hCr(ii) = m.cr.h;
    
    % Store aerodynamic characteristics
    if errorEncountered == 1
        Store.AvgLDCruise(ii) = NaN;
        Store.AvgEtapCruise(ii) = NaN;
        Store.AvgLD(ii) = NaN;
        Store.AvgEtap(ii) = NaN;
    else
        Store.AvgLDCruise(ii) = nanmean(MA.cr.aero.LD);
        Store.AvgEtapCruise(ii) = nanmean(MA.cr.aero.etapAvg);
        Store.AvgLD(ii) = (nanmean(MA.cl.aero.LD)*(MA.cl.t(end)-MA.cl.t(1)) + ...
                           nanmean(MA.cr.aero.LD)*(MA.cr.t(end)-MA.cr.t(1)) + ...
                           nanmean(MA.de.aero.LD)*(MA.de.t(end)-MA.de.t(1))) /...
                          (MA.de.t(end)-MA.cl.t(1));
        Store.AvgEtap(ii) = (nanmean(MA.cl.aero.etapAvg)*(MA.cl.t(end)-MA.cl.t(1)) + ...
                             nanmean(MA.cr.aero.etapAvg)*(MA.cr.t(end)-MA.cr.t(1)) + ...
                             nanmean(MA.de.aero.etapAvg)*(MA.de.t(end)-MA.de.t(1))) /...
                            (MA.de.t(end)-MA.cl.t(1));
    end
    
    % Compute FoM's and store separately in array for ease. NB:
    % specific energy consumption calculated based on nominal
    % mission energy, not on total energy!
    Store.MTOM(ii) = Store.M{ii}.TOM;
    if isnan(Store.M{ii}.bat_miss)
        Store.E_miss(ii) = 0+ Store.M{ii}.f_miss*p.SE.f;
    else
        Store.E_miss(ii) = Store.M{ii}.bat_miss*p.SE.bat + ...
            Store.M{ii}.f_miss*p.SE.f;
    end
   	Store.PREE(ii) = Store.MA_in{ii}.R*Store.MA_in{ii}.PL*9.81/Store.E_miss(ii);
    Store.DOH(ii) = (p.SE.bat*Store.M{ii}.bat)/(p.SE.bat*Store.M{ii}.bat ...
            + p.SE.f*Store.M{ii}.f);
end


%% Post-processing

% Display progress
disp(['> Plotting and/or saving results. Run time: ' num2str(toc/60,'%.1f') ' min.'])

% Pareto front of MTOM and e, with color indicating the DOH
figure
cmap = colormap(parula);
hold on; grid on; box on;
for ii = 1:nPoints
    if max(Store.DOH) > 0
        if isnan(Store.DOH(ii)); DOHplot = 0; else DOHplot = Store.DOH(ii); end
        for k = 1:3
            cols(1,k) = interp1(linspace(0,max(Store.DOH),size(cmap,1)),...
                cmap(:,k),DOHplot);
        end
    else
        cols = 'k';
    end
    plot(Store.MTOM(ii)/1000,Store.PREE(ii),'.','markeredgecolor',cols)
end
cb = colorbar; caxis([0 max(Store.DOH)]); cb.Label.String='DOH [-]'; 
xlabel('MTOM [t]'); ylabel('PREE')
clear cb cols DOHplot


%% Save results
if s.Save == 1
    
    % Clear loop variables (can be commented for debugging)
    clear('FF_tot0','FF_miss0','DOH_tot0','DOH_miss0','DOHmiss',...
        'FF_tot1','FF_miss1','DOH_tot1','DOH_miss1','DOHtot',...
        'electric','count','err','TOM0','TOM1','i','conv',...
        'Ebat_miss1','Ebat_tot1','EbatMiss','EbatTot',...
        'Ef_miss1','Ef_tot1','Mbat_div','Mbat_miss0','Mbat_miss1',...
        'Mbat_tot0','Mbat_tot1','Mf_div','Mf_miss0','Mf_miss1',...
        'Mf_tot0','Mf_tot1','Ncon','R_climb','R_cruise',...
        'R_Dclimb','R_Dcruise','R_descent','R_Ddescent','j','k',...
        'Ebat_div','Ebat_end','Ebat_miss0','Ebat_tot0','aa','phiStatus',...
        'PhiStatus','xiStatus','names','DOH_miss','warnings',...
        'DOH_missref','DOH_totref','Pavail','Pnames','Preq','Pstrings',...
        'rho','Sstring','Ratiobat','Ratiobat0','RatioEM1','RatioEM10',...
        'RatioEM2','RatioEM20','RatioGTM','RatioGTM0','Ratios1','Ratios10',...
        'ScalingError');
    
    % Clear additional outer-loop variables
    clear('counter','Etot','ii','jj','OEM1',...
          'PavailExceeded','TcExceeded','x','h1','h2','h3','cols',...
          'fig','H1','H2','H3','LString','MTOM','OverallEta','ErrorLog')


    % Hide figures
    for ii = 1:length(s.figs)
        if isgraphics(s.figs(ii))
            set(s.figs(ii),'Visible','Off')
        end
    end
    clear('ii')
    
    % Generate .mat file with figures hidden. Add timestamp to avoid
    % over-writing
    cl = clock;
    clString = [num2str(cl(3)) '-' num2str(cl(2)) '-' num2str(cl(1)) '_' ...
                num2str(cl(4)) '.' num2str(cl(5))];
    save([s.SavePath '\LHS_' s.SaveFn '_' clString '.mat'])
    
    % Re-show figures
    for ii = 1:length(s.figs)
        if isgraphics(s.figs(ii))
            set(s.figs(ii),'Visible','On')
        end
    end
    clear('ii')
end

% End
disp([s.levelString '> Completed on ' datestr(clock) '. Total run time: ' ...
    num2str(toc,'%.1f') ' seconds.'])



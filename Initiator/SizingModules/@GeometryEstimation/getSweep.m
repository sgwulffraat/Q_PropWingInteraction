function [wingSweepLE,wingSweepQC] = getSweep(obj,cruiseMach,CLcruise,avgTC,halfSpan,wingArea)
% Calculate sweep angles
dM = obj.Controller.getSetting('DesignToDivergenceMachIncrease');

divergenceMach = cruiseMach + dM;

% Determine sweep based by simple sweep theory (ESDU 00.03.01)
esdu = load('ESDU_00.03.01_data.mat'); % Loads dbTC, dbCL and dbData
[xSweep,ySweep,zSweep] = prepareSurfaceData(esdu.dbTC,esdu.dbCL,esdu.dbData);
ft = fit([xSweep,ySweep],zSweep,'poly31');

criticalMach = ft(avgTC,CLcruise);

% Technology correction factor
if isfield(obj.Aircraft.ConfigurationParameters,'SupercriticalAirfoil')
    if obj.Aircraft.ConfigurationParameters.SupercriticalAirfoil
        K_tech = obj.Aircraft.ConfigurationParameters.SupercriticalAirfoil;
    else
        K_tech = 1;
    end
else
    K_tech = 1;
end

% Simple sweep theory QUARTER CHORD
if K_tech*criticalMach < divergenceMach
    wingSweepQC = acosd( K_tech * criticalMach / divergenceMach);
else
    wingSweepQC = 0;
end


%% Convert to LEADING EDGE sweep

wingTaper = obj.getTaper(wingSweepQC);

equivalentRootChord = wingArea/(halfSpan*(1+wingTaper));

wingSweepLE = atand(tand(wingSweepQC) + 0.25 * equivalentRootChord/halfSpan * (1-wingTaper));

%% refine sweep with Korn equation

if ismember(obj.Aircraft.Type,{'Conventional','Canard','ThreeSurface','Prandtl','Bizjet'})
    
    % Get technology factor
    if isfield(obj.Aircraft.ConfigurationParameters,'SupercriticalAirfoil')
        if obj.Aircraft.ConfigurationParameters.SupercriticalAirfoil
            kA = 0.95;
        else
            kA = 0.87;
        end
    elseif obj.Aircraft.Requirements.CruiseMach < 0.7
        kA = 0.87;
    else
        kA = 0.95;
    end
    
    % solve korn equation for sweep angle
    options = optimoptions(@fsolve,'Display','off');
    kornWingSweep = fsolve(@(sweep) divergenceMach*cosd(sweep) + avgTC/cosd(sweep) + 0.1*(CLcruise/(cosd(sweep)^2))^1.5 - kA, wingSweepLE,options);
    
    if kornWingSweep > wingSweepLE
        wingSweepLE = kornWingSweep;
    end
end

%% Overwrite if given as module input

if isfield(obj.ModuleInput,'WingSweep')
    wingSweepLE = obj.ModuleInput.WingSweep;
end

%% Convert to QUARTER CHORD sweep
% To ensure consistency with LE Sweep after possible Korn or Input change

wingTaperConvergence = Inf;

while wingTaperConvergence > 1e-3
    equivalentRootChord = wingArea/(halfSpan*(1+wingTaper));
    wingSweepQC = atand(tand(wingSweepLE) - 0.25 * equivalentRootChord/halfSpan * (1-wingTaper));
    newWingTaper = obj.getTaper(wingSweepQC);
    wingTaperConvergence = abs(wingTaper-newWingTaper);
    wingTaper = newWingTaper;
end

end
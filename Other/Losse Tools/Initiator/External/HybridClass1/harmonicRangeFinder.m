function [MTOM,res] = harmonicRangeFinder(PLM,Range,cruiseAlt,cruiseMach,FF_tot0,FF_miss0,DOH_tot0,MLMratio,a,p,m,const,s,f,MA_in,WPdes,WSdes,AEROdes)
% Mission characteristics
MA_in.PL = PLM;                                % Payload [kg]  SR
MA_in.R = Range;                               % Range [m]     SR
MA_in.h = cruiseAlt;
MA_in.M = cruiseMach;

%initial guessses
MA_in.FF_tot0 = FF_tot0;
MA_in.FF_miss0 = FF_miss0;
MA_in.DOH_tot0 = DOH_tot0;

% calculate fuel/battery required for given range
[M,MA,s,aircraft] = MissionAnalysisClass1Hybrid(a,p,m,const,s,f,MA_in,WPdes,WSdes,AEROdes);

MTOM  =M.TOM;
WfStart = MA.EF.E_f_TaxiOut/p.SE.f*const.g;

%%  Calculate Masses
TOM = M.TOM; 
totalFuel    = M.f ;                             % Total fuel mass (Mission + Reserve)
missionFuel  = M.f_miss;                            % Mission fuel mass, without reserves
reserveFuel  = totalFuel - missionFuel;             % Reserve fuel mass
zeroFuelMass = M.ZFM;
rampMass     = TOM + WfStart;
resFF = reserveFuel/zeroFuelMass;
resFF_missionFuel = reserveFuel/missionFuel;
DesignLandingMass = TOM - missionFuel;

if isnan(MLMratio)
    MaxLandingMass    = (0.2 + 0.9 * exp(-Range /1854e3)) ...   % Torenbeek, p.275
        * (TOM - zeroFuelMass) + zeroFuelMass;
else
    MaxLandingMass = MLMratio*TOM;
end



%% Write Results
res.hybridData.M = M;
res.hybridData.MA = MA;
res.hybridData.s = s;
res.hybridData.aircraft = aircraft;
res.TOM = M.TOM;
res.PLM = PLM;
res.FM   = M.f;
res.MRM = rampMass;
res.ZFM  = M.ZFM; %Should also include the battery mass
res.DLM = DesignLandingMass;
res.MLM = MaxLandingMass;
res.ReserveFuel = reserveFuel;
res.WfStart = WfStart;
res.FFMission = M.f_miss/M.TOM;
res.FFReserve = resFF;
res.resFF_missionFuel = resFF_missionFuel;

res.FFTotal = MA.FF_tot;
res.DOH_miss = MA.DOH_miss;
res.DOH_tot = MA.DOH_tot; % NB: also includes extra energy available if battery is sized for power, not only the energy used during the nominal+diversion mission & reserves
res.FFbat = M.bat/M.TOM;
res.FFfuel = M.f/M.TOM;
res.FFbat_exdiv = M.bat_miss/M.TOM;
res.FFfuel_exdiv = M.f_miss/M.TOM;
res.MBat = M.bat;
res.MFuell = M.f;
res.MBat_exdiv = M.bat_miss;
res.MFuell_exdiv = M.f_miss;
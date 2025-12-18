function [M,MA,DOHmiss,DOHtot] = ComputeWeights(obj,a,m,p,f,s,c,aircraft,PL,MA,OEM_in)
%%% Description
% This function estimates the "Class-1.5" weight breakdown of the aircraft
% for a given output of the WP-WS diagram and a determined battery and fuel
% energy required to complete the mission. A reference OEM is estimated
% as a function of TOM using Roskam's method. The weight of a reference
% (conventional aircraft) wing and gas turbine is subtracted to obtain an
% OEM which excludes wing and powerplant. The actual wing weight and
% powerplant weight are then computed using Roskam/Torenbeek methods.
% For now gearbox, PMAD and propulsor weight are neglected.
%
% Input:
%   - a,m,p,f,s,c: structures containing aircraft and program data (see
%       main input file)
%   - aircraft: structure containing:
%       - Pdes: installed power of the powerplant components on the
%           aircraft, as obtained from WPdes in the WP-WS diagram [W]
%       - TOM: initial guess of the take-off mass of the aircraft [kg]
%       - Sw: wing area [m2]
%   - PL: payload [kg]
%   - MA: structure generated in MissionAnalysis.m
%
% Output:
%   - M: structure containing masses in [kg] of:
%       - f: fuel mass
%       - bat: installed battery mass
%       - bat_miss: battery mass required for nominal mission
%       - bat_E: battery mass required for total mission energy(incl. div.)
%       - bat_P: battery mass required to meet power requirements
%       - EM1: primary electrical machines (total) mass
%       - EM2: secondary electrical machines (total) mass
%       - GT: gas turbines (total) mass
%       - w: wing mass
%       - OEM: operative empty mass EXCLUDING wing and powertrain
%       - TOM: total take-off mass
%       - PL: payload (same as input)
%   - MA: update MA structure, containing the corrected mission energy
%       profiles.
%   - DOHmiss: degree-of-hybridization of nominal mission, i.e. ratio
%       between battery energy spent during nominal mission and the total
%       energy spent during the nominal mission [-]
%   - DOHtot: degree-of-hybridization of complete mission, i.e. ratio
%       between battery energy spent during complete mission and the total
%       energy spent during the complete (= incl. diversion) mission [-]
%
%
%%% Reynard de Vries
%%% TU Delft
%%% Date created: 04-04-18
%%% Last modified: 10-08-19


%% Rearrange Input

% Structure containing installed power of GT and EM's
P = aircraft.Pdes;

% Initial guess for TOM
TOM0 = aircraft.TOM;

% Check if powertrain is fully electric
if strcmp(p.config,'e-1') || strcmp(p.config,'e-2') ...
                          || strcmp(p.config,'dual-e')
    electric = 1;
else
    electric = 0;
end

% Energy required at start and end of mission
% EbatStart = MA.EF.E_bat_TaxiOut + MA.EF.E_bat_TakeOff;
% EbatEnd =   MA.EF.E_bat_Landing + MA.EF.E_bat_TaxiIn;
EfStart = MA.EF.E_f_TaxiOut + MA.EF.E_f_TakeOff;
EfEnd =   MA.EF.E_f_Landing + MA.EF.E_f_TaxiIn;


%% Compute battery weight
            
% Shift battery energy consumption line to get a
% continuous curve along the missions
MA.Dde.Ebat = MA.Dde.Ebat + (MA.Loiter.Ebat(1) - MA.Dde.Ebat(end));
MA.Dcr.Ebat = MA.Dcr.Ebat + (MA.Dde.Ebat(1) - MA.Dcr.Ebat(end));
MA.Dcl.Ebat = MA.Dcl.Ebat + (MA.Dcr.Ebat(1) - MA.Dcl.Ebat(end));
MA.de.Ebat = MA.de.Ebat + (MA.Dcl.Ebat(1) - MA.de.Ebat(end));
MA.cr.Ebat = MA.cr.Ebat + (MA.de.Ebat(1) - MA.cr.Ebat(end));
MA.cl.Ebat = MA.cl.Ebat + (MA.cr.Ebat(1) - MA.cl.Ebat(end));

% Append arrays
EbatTot = [MA.cl.Ebat MA.cr.Ebat MA.de.Ebat ...
           MA.Dcl.Ebat MA.Dcr.Ebat MA.Dde.Ebat MA.Loiter.Ebat];

% Add start-up and shutdown            
EbatTot = [(EbatTot(1) + MA.EF.E_bat_TakeOff) EbatTot];
EbatTot = [(EbatTot(1) + MA.EF.E_bat_TaxiOut) EbatTot];
EbatTot = [EbatTot (EbatTot(end) - MA.EF.E_bat_Landing)];
EbatTot = [EbatTot (EbatTot(end) - MA.EF.E_bat_TaxiIn)];

% Compute difference between maximum energy level and minimum energy level
% along mission, which should be equal to (1-SOCmargin)*100% of the total
% battery capacity
DeltaEBat = max(EbatTot) - min(EbatTot);

% Calculate what the minimum energy at any point along the mission would be
% if the minimum value is such that the minSOC is not exceeded 
EMin = p.minSOC/(1-p.minSOC)*DeltaEBat;

% Offset all mission segments such that EMin is not exceeded, and that
% there is energy left for landing/taxiing in (for function output). NB:
% this does NOT include any possible excess energy when sized for power.
names = fieldnames(MA);
names(contains(names,'EF')) = [];
Ncon = size(names,1);
for i = 1:Ncon
    MA.(names{i}).Ebat = MA.(names{i}).Ebat - min(EbatTot) + EMin;
end

% Compute battery mass required to provide maximum energy along mission
M_bat_E = (DeltaEBat + EMin)/p.SE.bat;

% Compute battery mass required to provide maximum power
M_bat_P = aircraft.Pdes.bat/p.SP.bat;

% Select maximum
M_bat = max([M_bat_E M_bat_P]);

% Compute energy consumed during nominal mission, for output
EbatMiss = [MA.cl.Ebat MA.cr.Ebat MA.de.Ebat];
DeltaEbatMiss = max(EbatMiss) - min(EbatMiss);
DeltaEbatMiss = DeltaEbatMiss + MA.EF.E_bat_TakeOff + MA.EF.E_bat_TaxiOut +...
                                MA.EF.E_bat_Landing + MA.EF.E_bat_TaxiIn;


%% Calculate remaining masses which do not depend on TOM
% Note: TOM is updated in a loop outside this function!

% Fuel mass [kg]
if electric == 1
    M_f_miss = 0;
    M_f_tot = 0;
    Ef_miss = 0;
    Ef_tot = 0;
else
    
    % Shift fuel energy consumption line during descent to get a
    % continuous curve along the missions
    MA.Dde.Ef = MA.Dde.Ef + (MA.Loiter.Ef(1) - MA.Dde.Ef(end));
    MA.Dcr.Ef = MA.Dcr.Ef + (MA.Dde.Ef(1) - MA.Dcr.Ef(end));
    MA.Dcl.Ef = MA.Dcl.Ef + (MA.Dcr.Ef(1) - MA.Dcl.Ef(end));
    MA.de.Ef = MA.de.Ef + (MA.Dcl.Ef(1) - MA.de.Ef(end));
    MA.cr.Ef = MA.cr.Ef + (MA.de.Ef(1) - MA.cr.Ef(end));
    MA.cl.Ef = MA.cl.Ef + (MA.cr.Ef(1) - MA.cl.Ef(end));
    
    Ef_miss = MA.cl.Ef(1)-MA.de.Ef(end) + EfStart + EfEnd;
    Ef_tot = Ef_miss + (MA.Dcl.Ef(1) - MA.Loiter.Ef(end));
    M_f_tot = Ef_tot/p.SE.f;
    M_f_miss = Ef_miss/p.SE.f;
end

% Mass of reference gas turbines [kg]. Select TP or TF weight correlation
% depending on reference configuration. For fully electric architectures
% assume the reference aircraft is twin-engined
if electric == 1; N = 2; else; N = p.N1; end
if isnan(P.s1) && ~isnan(P.s2)
    P_ref = P.s2/N;
elseif ~isnan(P.s1) && isnan(P.s2)
    P_ref = P.s1/N;
else
    P_ref = (P.s1 + P.s2)/N;
end
    P_ref = P_ref/p.eta_GB;
if strcmp(s.RefConfig,'TP')
    M_GT_ref = N*f.W.GT(P_ref);
elseif strcmp(s.RefConfig,'TF')
    
    %get design point
    
    
    % Estimate engine thrust by dividing installed power by velocity at
    % take-off. Not totally correct since thrust varies with speed.
    % If the design is limited by the TO constraint, then the thrust 
    % estimated here is correct, since for RefConfig = 'TF', the TOP is
    % used in terms of thrust, and therefore the TW obtained at the design
    % point is the correct value, while the WP is estimated using the
    % velocity at take-off.
    T_ref = P_ref/aircraft.v_TO*aircraft.etap1; % GT connected to P1 only
    M_GT_ref = N*f.W.TF(T_ref);
else
    error('Incorrect reference configuration specified')
end

% Actual mass of gas turbines [kg]
if electric == 1
    M_GT = 0;
else
    
    % For the conventional configuration, use TF weight estimation instead.
    % If we want a TF-like aircraft
    % In that case, gearbox and fan weight should be 0!
    if strcmp(p.config,'conventional') && strcmp(s.RefConfig,'TF')
        M_GT = p.N1*f.W.TF(T_ref);
    elseif strcmp(p.config,'conventional') && strcmp(s.RefConfig,'TP')
        M_GT = p.N1*f.W.GT(P_ref);
    else    
        M_GT = p.N1*f.W.GT(P.GTM/p.N1);
    end
end

% Weight of electrical machines [kg]
if ~isnan(P.EM1); M_EM1 = p.N1*f.W.EM(P.EM1/p.N1); else; M_EM1 = 0; end
if ~isnan(P.EM2); M_EM2 = p.N2*f.W.EM(P.EM2/p.N2); else; M_EM2 = 0; end

% Estimate DOH of nominal mission and total mission (to save in output MA
% structure). Note: DOH based on battery energy USED, not on the energy on
% board (which may be higher if the batteries are sized by power + SOC 
% limit). Includes energy for taxi/TO/landing
DOHmiss = DeltaEbatMiss/(DeltaEbatMiss + Ef_miss);
DOHtot = (max(EbatTot)-min(EbatTot))/...
         (max(EbatTot)-min(EbatTot) + Ef_tot);


%% Loop till TOM convergence
if isempty(aircraft.WeightResults)
    err = 1;
    iter = 0;
    while err > s.errmax

        % Update counter
        iter = iter + 1;

        % Estimate operative empty mass (incl. wing and conventional power
        % plant)
        OEM_ref = OEM_in;

        % Compute zero fuel weight
        ZFM = TOM0-M_f_tot;

        % Compute reference aircraft (no-DP) wing weight. For this assume the
        % wing loading to be determined by stall speed in unpowered landing
        % conditions
        % Estimate wing geometry of reference "conventional" aircraft
        q = 0.5*m.L.rho*m.L.vs^2;                   % Dynamic pressure [Pa]
        WS_ref = a.L.CLmax*q/m.L.f;                 % Wing loading [N/m2]
        Sw_ref = TOM0*c.g/WS_ref;                   % Wing area [m2]
        b_ref = (Sw_ref*a.AR)^0.5;                  % Wing span [m]
        tr_ref = a.tc*(Sw_ref/a.AR)^0.5*2/(1+a.TR); % Root thickness [m]
        bs_ref = b_ref/cosd(a.Lambda);              % Corrected span [m]

        % Reference wing mass (Torenbeek S. 8.4.1b, p.280). Ignoring weight
        % reduction due to wing-mounted engines (would require specifying
        % whether engines are or not on wing, and probably not accurate for 
        % e.g. tip-mounted engines and DP).
        %MH fix for bending relief
        Engines = aircraft.Engines;
        Ne = length(Engines);                                                       % Determine amount of engines
        A = zeros(Ne,1);
        for i = 1:Ne
            A(i,1) = strcmp(Engines{1,i}.Location,'Main Wing');
        end
        Nnw = sum(A);                                                               % Number of wing mounted nacelles
        if Nnw == 2
            Kn = -0.05;                                                             % Reduction factor for number of engines
        elseif Nnw == 4
            Kn = -0.10;
        elseif Nnw > 4
            Kn = -0.15;     % M. Brown - Own assumption of 5% extra mass reduction due to more engines
        else
            Kn = 0;
        end

        % Correction for fowler flaps (0 if regular flaps, 0.02 if fowler flaps)
        Kf = 0;
        %Hardcoded correction factors for Torenbeek wing weight estimation
        Ks = 0.02;                                                                  % Correction for spoilers (0 if not included, 0.02 if installed)
        Kcomp = aircraft.Kcomp;
        Klg = aircraft.Klg;   

        M_w_ref = Kcomp*(1 + (Ks+Kn+Klg+Kf))*(ZFM*6.67e-3*bs_ref^0.75*(1+(1.905/bs_ref)^0.5)*...
                    a.nUlt^0.55*((bs_ref/tr_ref)/(ZFM/Sw_ref))^0.3);

        % OEM excl. wing and conventional powerplant
        OEM = OEM_ref - M_w_ref - M_GT_ref;

        % Actual wing mass 
        bs = (aircraft.Sw*a.AR)^0.5/cosd(a.Lambda);
        tr = a.tc*(aircraft.Sw/a.AR)^0.5*2/(1+a.TR);
        M_w = Kcomp*(1 + (Ks+Kn+Klg+Kf))*(ZFM*6.67e-3*bs^0.75*(1+(1.905/bs)^0.5)*...
                    a.nUlt^0.55*((bs/tr)/(ZFM/aircraft.Sw))^0.3);

        % Recompute TOM
        TOM1 = OEM + PL + M_bat + M_f_tot + M_w + M_GT + M_EM1 + M_EM2;

        % Check error and update
        err = abs((TOM1-TOM0)/TOM0);
        TOM0 = TOM1;

        if iter > s.itermax
            if s.printMessages == 1
                disp([s.levelString '    > TOM did not converge!'])
            end
            TOM1 = NaN;
            break
        end
    end
else
    %better results available, re use
    %OEM min power train   
    engineMass = 0;
    for idx = 1:length(aircraft.Engines)
        enginestring = strcat('Engine',num2str(idx));
        engineMass = engineMass + aircraft.WeightResults.Parts.(enginestring).DryEngineMass.Mass;
        if isfield(aircraft.WeightResults.Parts.(enginestring),'GeneratorMass')
            engineMass = engineMass + aircraft.WeightResults.Parts.(enginestring).GeneratorMass.Mass;
        end
        if isfield(aircraft.WeightResults.Parts.(enginestring),'Nacelle') && isfield(aircraft.WeightResults.Parts.(enginestring),'Pylon') %%duuc add pylon for convergence
            engineMass = engineMass + aircraft.WeightResults.Parts.(enginestring).Pylon.Mass;
        end
    end
    if strcmp(p.config,'conventional') && strcmp(s.RefConfig,'TF')
        %scale engine mass of turbofan in case TO is not sizing!
        enginestring = strcat('Engine',num2str(1));
        T_in = obj.Aircraft.Parts.(enginestring).Thrust;
        P_in = obj.Aircraft.Parts.(enginestring).Power;
        M_GT = p.N1*f.W.TF(T_in*(P.GTM/p.N1/P_in));
    end

    powertrain = engineMass + aircraft.WeightResults.HarmonicMission.MBat;
    OEM_minp = aircraft.WeightResults.OEM - powertrain;
    
    TOM1 = OEM_minp + M_f_tot + M_bat + M_GT + M_EM1 + M_EM2 + PL;
    M_w = aircraft.WeightResults.Parts.MainWing.Mass;
    OEM = OEM_minp - M_w;

    ZFM = TOM1 - M_f_tot;
end
%% Output

% Collect function output structure
M.f = M_f_tot;
M.f_miss = M_f_miss;
M.bat = M_bat;
M.bat_miss = DeltaEbatMiss/p.SE.bat;
M.bat_E = M_bat_E;
M.bat_P = M_bat_P;
M.EM1 = M_EM1;
M.EM2 = M_EM2;
M.GT = M_GT;
M.Pref = P_ref;
M.w = M_w;
M.OEM_minW_minP = OEM;
M.TOM = TOM1;
M.ZFM = ZFM;
M.PL = PL;



% --------------------------------------------------------------------
% function OFFD_performance_model(FCONDATA, MODELDATA, POINTDATA,
%                                       GUESSDATA, MAPDATA, LIMITERSDATA)
% purpose: performs off-design point performance calculation of a three-spool,  
%          seperated exhaust turbofan engine.
% requires: This model needs a Newton-Raphson iteration method to converge
%           fair-function
%           rgcompr-function
%           maps-function
%           burner_map-function
% inputs: FCONDATA (contains flight condition data)
%         MODELDATA (contains parameter data on turbofan)
%         POINTDATA (contains design point data)
%         GUESSDATA (contains initial guess for estimated parameters)
%         LIMITERSDATA (optional, contains data for Engine Control Limiters)
% outputs: OFFPOINTDATA (contains off-design point data)
%          ERRORDATA (contains data from convergence errors)
% author:  Erwin Kok
% --------------------------------------------------------------------
% Station numbering:
%     0   ambient
%     1   inlet entry
%     2   fan (first compressor) entry
%     13  outer stream fan exit
%     21  inner stream fan exit
%     16  bypass duct exit
%     18  bypass nozzle throat (and exit)
%     24  intermediate compressor exit
%     25  high-pressure compressor entry
%     3   high-pressure compressor exit
%     31  burner entry
%     4   burner exit
%     41  first turbine nozzle guide vanes exit = rotor entry
%     42  high-pressure turbine exit before addition of cooling air
%     43  high-pressure turbine exit after addition of cooling air
%     44  intermediate turbine entry
%     45  intermediate turbine stator exit
%     46  intermediate turbine exit before addition of cooling air
%     47  intermediate turbine exit after addition of cooling air
%     48  low-pressure turbine entry
%     49  low-pressure turbine exit before addition of cooling air
%     5   low-pressure turbine exit after addition of cooling air
%     7   core exhaust nozzle entry
%     8   core exhaust nozzle throat (and exit)
%
% Error functions:
% Wstd.s21 ~= Wstd.s21map
% Wstd.s25 ~= Wstd.s25map
% Wstd.s41 ~= Wstd.s41map
% Wstd.s45 ~= Wstd.s45map
% Wstd.s48 ~= Wstd.s48map
% W.s48*(ht.s48-ht.s49) ~= W.s13*(ht.s13-ht.s2) + W.s21*(ht.s21-ht.s2) + MODELDATA.poweroff.lpc/MODELDATA.poweroff.eta_lpc
% W.s45*(ht.s45-ht.s46) ~= W.s24*(ht.s25-ht.s24) + MODELDATA.poweroff.ipc/MODELDATA.poweroff.eta_ipc
% W.s41*(ht.s41-ht.s42) ~= W.s25*(ht.s3-ht.s25) + W.cooling_hptngv*dH.cooling_hptngv + W.cooling_hpt*dH.cooling_hpt + ...
%                               W.cooling_iptngv*dH.cooling_iptngv + W.cooling_ipt*dH.cooling_ipt + ...
%                               W.cooling_lpt*dH.cooling_lpt + W.bleed_overboard*dH.bleed_overboard + ...
%                               MODELDATA.poweroff.hpc/MODELDATA.poweroff.eta_hpc
% P8  ~= P8_req
% P18 ~= P18_req
% --------------------------------------------------------------------

function [OFFPOINTDATA, error] = OFFD_performance_model(FCONDATA, MODELDATA, POINTDATA, GUESSDATA, LIMITERSDATA)
global GASDATA

try %intercept errors to keep GA running

    %Get ISA atmosphere data
    T.s0 = get_ISAdata(FCONDATA.off_altitude, FCONDATA.off_dtemperature, 'temperature');
    Pamb = get_ISAdata(FCONDATA.off_altitude, FCONDATA.off_dtemperature, 'pressure');
    a.s0 = get_ISAdata(FCONDATA.off_altitude, FCONDATA.off_dtemperature, 'speedofsound');

    Rstd = get_ISAdata(0, 0, 'gasconstant');
    Tstd = get_ISAdata(0, 0, 'temperature');
    Pstd = get_ISAdata(0, 0, 'pressure');

    V.s0 = FCONDATA.off_mach*a.s0;
    
    
    % --------------------------------------------------------------------
    % Gas Turbine performance calculations

    % Freestream ram recovery 
    % [station 0-1]
    [T.s0, h.s0, Pr.s0, cp.s0, R.s0, gamma.s0, a.s0] = fair(1,0,T.s0,0,0);      %no `total' properties 
    ht.s0 = h.s0 + (V.s0)^2/2;

    [Tt.s0, ht.s0, Prt.s0, cpt.s0, Rt.s0, gammat.s0, at.s0] = fair(2,0,0,ht.s0,0);
    tau.ram_recovery = ht.s0/h.s0;     % = enthalpy recovery (ht0_h0)
    pi.ram_recovery = Prt.s0/Pr.s0;    % = pressure recovery (Pt0_P0)
    Pt.s0 = pi.ram_recovery*Pamb;


    % Inlet 
    % [station 1-2]
    pi.intake = MODELDATA.pi.intake;
    ht.s2 = ht.s0 * MODELDATA.tau.intake;
    [Tt.s2, ht.s2, Prt.s2, cpt.s2, Rt.s2, gammat.s2, at.s2] = fair(2,0,0,ht.s2,0);
    Prt.s2 = Prt.s0 * pi.intake;     %reduced total pressure
    Pt.s2 = Pt.s0 * pi.intake;       %total pressure


    % Low-pressure compressor
    % [station 2-21]
    [isen_eff.fan, pi.fan, Wstd.s2map] = eval_map('lpc', GUESSDATA.speed_lpc, GUESSDATA.beta_lpc);  %get efficiency, pressure ratio and corrected massflow
    isen_eff.lpc = isen_eff.fan*(POINTDATA.isen_eff.lpc/POINTDATA.isen_eff.fan);    % compute lpc efficiency
    pi.lpc = 1 + (pi.fan-1)*((POINTDATA.pi.lpc-1)/(POINTDATA.pi.fan-1));             % compute lpc pressure ratio
    Pt.s21 = Pt.s2*pi.lpc;                       % total pressure

    Prt.s21i = Prt.s2*pi.lpc; 
    [Tt.s21i, ht.s21i, Prt.s21i, cpt.s21i, Rt.s21i, gammat.s21i, at.s21i] = fair(3,0,0,0,Prt.s21i);% get isentropic properties
    ht.s21 = ht.s2 + (ht.s21i - ht.s2)/isen_eff.lpc;    
    [Tt.s21, ht.s21, Prt.s21, cpt.s21, Rt.s21, gammat.s21, at.s21] = fair(2,0,0,ht.s21,0);%get actual properties

    W.s2 = Wstd.s2map/(sqrt((Rt.s2*Tt.s2)/(Rstd*Tstd))/(Pt.s2/Pstd));     %massflow based on Wstd.s2map
    W.s21 = W.s2/(1+GUESSDATA.bypass_ratio);                            %massflow based on Wstd.s2map
    Wstd.s21 = W.s21*sqrt((Rt.s21*Tt.s21)/(Rstd*Tstd))/(Pt.s21/Pstd);    %corrected massflow based on Wstd.s2map
    W.s0 = W.s2;


    % Outer stream fan 
    % [station 2-13]
    Pt.s13 = Pt.s2*pi.fan;  %total pressure

    Prt.s13i = Prt.s2*pi.fan;
    [Tt.s13i, ht.s13i, Prt.s13i, cpt.s13i, Rt.s13i, gammat.s13i, at.s13i] = fair(3,0,0,0,Prt.s13i);% get isentropic properties
    ht.s13 = ht.s2 + (ht.s13i-ht.s2)/isen_eff.fan;
    [Tt.s13, ht.s13, Prt.s13, cpt.s13, Rt.s13, gammat.s13, at.s13] = fair(2,0,0,ht.s13,0); % get actual properties at s13

    W.s13 = W.s2 - W.s21;                                               %massflow based on Wstd.s2map
    Wstd.s13 = W.s13*sqrt((Rt.s13*Tt.s13)/(Rstd*Tstd))/(Pt.s13/Pstd);   %corrected massflow based on Wstd.s2map


    % Intermediate compressor
    % [station 21-24]
    [isen_eff.ipc, pi.ipc, Wstd.s21map] = eval_map('ipc', GUESSDATA.speed_ipc, GUESSDATA.beta_ipc);  %get efficiency, pressure ratio and corrected massflow
    Pt.s24 = pi.ipc*Pt.s21;     %total pressure

    Prt.s24i = Prt.s21*pi.ipc;
    [Tt.s24i, ht.s24i, Prt.s24i, cpt.s24i, Rt.s24i, gammat.s24i, at.s24i] = fair(3,0,0,0,Prt.s24i);
    ht.s24 = ht.s21 + (ht.s24i-ht.s21)/isen_eff.ipc;
    [Tt.s24, ht.s24, Prt.s24, cpt.s24, Rt.s24, gammat.s24, at.s24] = fair(2,0,0,ht.s24,0);  % get other properties at s24

    W.s21map = Wstd.s21/(sqrt((Rt.s21*Tt.s21)/(Rstd*Tstd))/(Pt.s21/Pstd));  
    W.s24 = W.s21map;
    Wstd.s24 = W.s24*(sqrt((Rt.s24*Tt.s24)/(Rstd*Tstd))/(Pt.s24/Pstd));   % massflow based on Wstd.s21map


    % Handling bleed offtake
    % [station 24-25]
    Pt.s25 = Pt.s24*MODELDATA.pi.handling_bleed_offtake;
    ht.s25 = ht.s24*MODELDATA.tau.handling_bleed_offtake;
    [Tt.s25, ht.s25, Prt.s25, cpt.s25, Rt.s25, gammat.s25, at.s25] = fair(2,0,0,ht.s25,0);
    W.bleed_handling = MODELDATA.bleed.handling*W.s24;
    W.s25 = W.s24 - W.bleed_handling;
    Wstd.s25 = W.s25*sqrt((Rt.s25*Tt.s25)/(Rstd*Tstd))/(Pt.s25/Pstd);


    % High Pressure Compressor 
    % [station 25-3]
    [isen_eff.hpc, pi.hpc, Wstd.s25map] = eval_map('hpc', GUESSDATA.speed_hpc, GUESSDATA.beta_hpc);  %get efficiency, pressure ratio and corrected massflow
    Pt.s3 = Pt.s25*pi.hpc;                        % total pressure

    Prt.s3i = Prt.s25*pi.hpc;
    [Tt.s3i, ht.s3i, Prt.s3i, cpt.s3i, Rt.s3i, gammat.s3i, at.s3i] = fair(3,0,0,0,Prt.s3i);
    ht.s3 = ht.s25 + (ht.s3i-ht.s25)/isen_eff.hpc;
    [Tt.s3, ht.s3, Prt.s3, cpt.s3, Rt.s3, gammat.s3, at.s3] = fair(2,0,0,ht.s3,0); %get other properties at s3
    dH.s25_3 = ht.s3-ht.s25;    % enthalpy increase by high pressure compressor (needed for cooling and bleed flows)

    W.s25map = Wstd.s25map/(sqrt((Rt.s25*Tt.s25)/(Rstd*Tstd))/(Pt.s25/Pstd));
    W.s3 = W.s25map;
    Wstd.s3 = W.s3*(sqrt((Rt.s3*Tt.s3)/(Rstd*Tstd))/(Pt.s3/Pstd));   % massflow based on Wstd.s25map


    % Bleed flow off take 
    % [station 3-3.1]
    ht.s31 = ht.s3 * MODELDATA.tau.other_offtake;
    Pt.s31 = Pt.s3 * MODELDATA.pi.other_offtake;
    [Tt.s31, ht.s31, Prt.s31, cpt.s31, Rt.s31, gammat.s31, at.s31] = fair(2,0,0,ht.s31,0); %get other properties at s31

    W.bleed_overboard = MODELDATA.bleed.overboard*W.s25;  % Determine bleed and cooling massflows
    W.cooling_hptngv = MODELDATA.cooling.hptngv*W.s25;
    W.cooling_hpt = MODELDATA.cooling.hpt*W.s25;
    W.cooling_iptngv = MODELDATA.cooling.iptngv*W.s25;
    W.cooling_ipt = MODELDATA.cooling.ipt*W.s25;
    W.cooling_lpt = MODELDATA.cooling.lpt*W.s25;

    dH.bleed_overboard = MODELDATA.bleed.hrel_overboard*dH.s25_3; % Set enthalpy fractions for bleed and cooling flows
    dH.cooling_hptngv = MODELDATA.cooling.hrel_hptngv*dH.s25_3;
    dH.cooling_hpt = MODELDATA.cooling.hrel_hpt*dH.s25_3;
    dH.cooling_iptngv = MODELDATA.cooling.hrel_iptngv*dH.s25_3;
    dH.cooling_ipt = MODELDATA.cooling.hrel_ipt*dH.s25_3;
    dH.cooling_lpt = MODELDATA.cooling.hrel_lpt*dH.s25_3;
    W.s31 = W.s3 - W.bleed_overboard - W.cooling_hptngv - W.cooling_hpt - ...
        W.cooling_iptngv - W.cooling_ipt - W.cooling_lpt;
    Wstd.s31 = W.s31*sqrt((Rt.s31*Tt.s31)/(Rstd*Tstd))/(Pt.s31/Pstd);    % corrected massflow


    % Burner 
    % [station 3.1-4]
    burner_loading = W.s31/((Pt.s3/Pstd)^1.8*exp(Tt.s3/300));        %burner loading (burner volume not needed because only relative burner loading will be used)
    eta.burner = burner_map(burner_loading/POINTDATA.burner_loading, MODELDATA.burner_pl, MODELDATA.eta.burner);

    f_1 = 0.10118 + 2.00376e-5*(700-Tt.s31);
    f_2 = 3.7078e-3 - 5.2368e-6*(700-Tt.s31) - 5.2632e-6*GUESSDATA.T04;
    f_3 = 8.889e-8*abs(GUESSDATA.T04-950);
    f.s4 = (f_1 - sqrt(f_1^2 + f_2) - f_3)/eta.burner;
    f.s4 = f.s4*4.3124e7/MODELDATA.h_pr;

    clear f_1 f_2 f_3;
    [Tt.s4, ht.s4, Prt.s4, cpt.s4, Rt.s4, gammat.s4, at.s4] = fair(1,f.s4,GUESSDATA.T04,0,0);
    
    Pt.s4 = Pt.s31*MODELDATA.pi.burner;
    W.fuel = f.s4*W.s31;        %definition of f (f.si = W.fuel/W.si)
    W.s4 = W.s31 + W.fuel;
    Wstd.s4 = W.s4*sqrt((Rt.s4*Tt.s4)/(Rstd*Tstd))/(Pt.s4/Pstd);


    % HPT NGV cooling
    % [station 4-4.1]
    tau.cooling_hptngv = ((W.s4*ht.s4 + W.cooling_hptngv*(ht.s25+dH.cooling_hptngv))/(W.s4+W.cooling_hptngv))/(ht.s4);
    ht.s41 = ht.s4*tau.cooling_hptngv;
    Pt.s41 = Pt.s4*MODELDATA.pi.coolingadd_hptngv;
    W.s41 = W.s4 + W.cooling_hptngv;    %massflow
    f.s41 = f.s4*W.s4/W.s41;        %fuel-air ratio
    [Tt.s41, ht.s41, Prt.s41, cpt.s41, Rt.s41, gammat.s41, at.s41] = fair(2,f.s41,0,ht.s41,0);   %get other properties
    Wstd.s41 = W.s41*sqrt((Rt.s41*Tt.s41)/(Rstd*Tstd))/(Pt.s41/Pstd);           %corrected massflow


    % High Pressure Turbine 
    % [station 41-42]
    [isen_eff.hpt, pi.hpt, Wstd.s41map] = eval_map('hpt', 0, GUESSDATA.beta_hpt);  %get efficiency, pressure ratio and corrected massflow
    Pt.s42 = Pt.s41*pi.hpt;
    f.s42 = f.s41;

    Prt.s42i = pi.hpt*Prt.s41;
    [Tt.s42i, ht.s42i, Prt.s42i, cpt.s42i, Rt.s42i, gammat.s42i, at.s42i] = fair(3,f.s42,0,0,Prt.s42i);
    ht.s42 = ht.s41 - (ht.s41 - ht.s42i)*isen_eff.hpt;
    [Tt.s42, ht.s42, Prt.s42, cpt.s42, Rt.s42, gammat.s42, at.s42] = fair(2,f.s42,0,ht.s42,0);

    W.s41map = Wstd.s41map/(sqrt((Rt.s41*Tt.s41)/(Rstd*Tstd))/(Pt.s41/Pstd));
    W.s42 = W.s41map;
    Wstd.s42 = W.s42*(sqrt((Rt.s42*Tt.s42)/(Rstd*Tstd))/(Pt.s42/Pstd)); % corrected massflow based on Wstd.s41map


    % HPT cooling 
    % [station 42-43]
    tau.cooling_hpt =((W.s42*ht.s42 + W.cooling_hpt*(ht.s25+dH.cooling_hpt))/(W.s42+W.cooling_hpt))/(ht.s42);
    ht.s43 = ht.s42*tau.cooling_hpt;        
    Pt.s43 = Pt.s42*MODELDATA.pi.coolingadd_hpt;
    W.s43 = W.s42 + W.cooling_hpt;          % massflow
    f.s43 = (W.s42*f.s42)/W.s43;        % fuel-air ratio
    [Tt.s43, ht.s43, Prt.s43, cpt.s43, Rt.s43, gammat.s43, at.s43] = fair(2,f.s43,0,ht.s43,0);  %get other properties
    Wstd.s43 = W.s43*sqrt((Rt.s43*Tt.s43)/(Rstd*Tstd))/(Pt.s43/Pstd); 


    % Duct (no losses)
    % [station 43-44]
    [Tt.s44, ht.s44, Prt.s44, cpt.s44, Rt.s44, gammat.s44, at.s44] = fair(2,f.s43,0,ht.s43,0);  %no losses --> ht.s44 = ht.s43
    Pt.s44 = Pt.s43;
    f.s44 = f.s43;
    W.s44 = W.s43;
    Wstd.s44 = Wstd.s43;


    % IPT NGV cooling 
    % [station 44-45]
    tau.cooling_iptngv = ((W.s44*ht.s44 + W.cooling_iptngv*(ht.s25+dH.cooling_iptngv))/(W.s44+W.cooling_iptngv))/(ht.s44);
    ht.s45 = ht.s44*tau.cooling_iptngv;        
    Pt.s45 = Pt.s44*MODELDATA.pi.coolingadd_iptngv;
    W.s45 = W.s44 + W.cooling_iptngv;          % massflow
    f.s45 = (W.s44*f.s44)/W.s45;        % fuel-air ratio
    [Tt.s45, ht.s45, Prt.s45, cpt.s45, Rt.s45, gammat.s45, at.s45] = fair(2,f.s45,0,ht.s45,0);  %get other properties
    Wstd.s45 = W.s45*sqrt((Rt.s45*Tt.s45)/(Rstd*Tstd))/(Pt.s45/Pstd); 


    % Intermediate Turbine 
    % [station 45-46]
    [isen_eff.ipt, pi.ipt, Wstd.s45map] = eval_map('ipt', 0, GUESSDATA.beta_ipt);  %get efficiency, pressure ratio and corrected massflow
    Pt.s46 = pi.ipt*Pt.s45;
    f.s46 = f.s45;

    Prt.s46i = pi.ipt*Prt.s45;
    [Tt.s46i, ht.s46i, Pt.s46i, cpt.s46i, Rt.s46i, gammat.s46i, at.s46i] = fair(3,f.s46,0,0,Prt.s46i);
    ht.s46 = ht.s45 - (ht.s45 - ht.s46i)*isen_eff.ipt;
    [Tt.s46, ht.s46, Prt.s46, cpt.s46, Rt.s46, gammat.s46, at.s46] = fair(2,f.s46,0,ht.s46,0);

    W.s45map = Wstd.s45map/(sqrt((Rt.s45*Tt.s45)/(Rstd*Tstd))/(Pt.s45/Pstd));
    W.s46 = W.s45map;
    Wstd.s46 = W.s46*(sqrt((Rt.s46*Tt.s46)/(Rstd*Tstd))/(Pt.s46/Pstd));     % corrected massflow based on Wstd.s45map


    % IPT cooling
    % [station 46-47]
    tau.cooling_ipt = ((W.s46*ht.s46 + W.cooling_ipt*(ht.s25+dH.cooling_ipt))/(W.s46+W.cooling_ipt))/(ht.s46);
    ht.s47 = ht.s46*tau.cooling_ipt;        
    Pt.s47 = Pt.s46*MODELDATA.pi.coolingadd_ipt;
    W.s47 = W.s46 + W.cooling_ipt;          % massflow
    f.s47 = (W.s46*f.s46)/W.s47;        % fuel-air ratio
    [Tt.s47, ht.s47, Prt.s47, cpt.s47, Rt.s47, gammat.s47, at.s47] = fair(2,f.s47,0,ht.s47,0);  %get other properties
    Wstd.s47 = W.s47*sqrt((Rt.s47*Tt.s47)/(Rstd*Tstd))/(Pt.s47/Pstd); 


    % Duct (no losses)
    % [station 47-48]
    [Tt.s48, ht.s48, Prt.s48, cpt.s48, Rt.s48, gammat.s48, at.s48] = fair(2,f.s47,0,ht.s47,0);  %no losses --> ht.s48 = ht.s47
    Pt.s48 = Pt.s47;
    f.s48 = f.s47;
    W.s48 = W.s47;
    Wstd.s48 = Wstd.s47;


    % Low Pressure Turbine
    % [station 48-49]
    [isen_eff.lpt, pi.lpt, Wstd.s48map] = eval_map('lpt', 0, GUESSDATA.beta_lpt);  %get efficiency, pressure ratio and corrected massflow
    Pt.s49 = pi.lpt*Pt.s48;
    f.s49 = f.s48;

    Prt.s49i = pi.lpt*Prt.s48;
    [Tt.s49i, ht.s49i, Pt.s49i, cpt.s49i, Rt.s49i, gammat.s49i, at.s49i] = fair(3,f.s49,0,0,Prt.s49i);
    ht.s49 = ht.s48 - (ht.s48 - ht.s49i)*isen_eff.lpt;
    [Tt.s49, ht.s49, Prt.s49, cpt.s49, Rt.s49, gammat.s49, at.s49] = fair(2,f.s49,0,ht.s49,0);

    W.s48map = Wstd.s48map/(sqrt((Rt.s48*Tt.s48)/(Rstd*Tstd))/(Pt.s48/Pstd));
    W.s49 = W.s48map;
    Wstd.s49 = W.s49*(sqrt((Rt.s49*Tt.s49)/(Rstd*Tstd))/(Pt.s49/Pstd));


    % LPT cooling
    % [station 49-5]
    tau.cooling_lpt = ((W.s49*ht.s49 + W.cooling_lpt*(ht.s25+dH.cooling_lpt))/(W.s49+W.cooling_lpt))/(ht.s49);
    ht.s5 = ht.s49*tau.cooling_lpt;        
    Pt.s5 = Pt.s49*MODELDATA.pi.coolingadd_lpt;
    W.s5 = W.s49 + W.cooling_lpt;          % massflow
    f.s5 = (W.s49*f.s49)/W.s5;        % fuel-air ratio
    [Tt.s5, ht.s5, Prt.s5, cpt.s5, Rt.s5, gammat.s5, at.s5] = fair(2,f.s5,0,ht.s5,0);  %get other properties
    Wstd.s5 = W.s5*sqrt((Rt.s5*Tt.s5)/(Rstd*Tstd))/(Pt.s5/Pstd);


    % Core exhaust nozzle (isentropic efficiency = 1)
    % [station 5-8]
    ht.s8 = ht.s5;
    Tt.s8 = Tt.s5;
    Pt.s8 = Pt.s5;
    f.s8 = f.s45;
    W.s8 = W.s5;

    % Calculate Pt.s8req via an iteration of M.s8
    M.s8r = 1;       %assume choked flow
    [Tt.s8, f.s8, M.s8r, Tt8_T8, Pt8_P8, MFP.s8, V_sqTt.s8] = rgcompr(1,Tt.s8,f.s8,M.s8r,0,0,0,0);
    T.s8 = Tt.s8/Tt8_T8;
    [T.s8, h.s8, Pr.s8, cp.s8, R.s8, gamma.s8, a.s8] = fair(1,f.s8,T.s8,0,0);
    V.s8 = sqrt(2*(ht.s8-h.s8));
    M.s8 = V.s8/a.s8;

    while (abs(M.s8r-M.s8)) > 0.001
        M.s8r = M.s8;
        [Tt.s8, f.s8, M.s8r, Tt8_T8, Pt8_P8, MFP.s8, V_sqTt.s8] = rgcompr(1,Tt.s8,f.s8,M.s8r,0,0,0,0);
        T.s8 = Tt.s8/Tt8_T8;
        [T.s8, h.s8, Pr.s8, cp.s8, R.s8, gamma.s8, a.s8] = fair(1,f.s8,T.s8,0,0);
        V.s8 = sqrt(2*(ht.s8-h.s8));
        M.s8 = V.s8/a.s8;
    end

    rho.s8 = W.s8/(POINTDATA.A.s8*V.s8);
    P.s8 = rho.s8*R.s8*T.s8;
    Pt.s8req = Pt8_P8*P.s8;


    % Bypass duct (handling bleed intake)
    % [station 13-16]
    tau.bypassduct = (W.s13*ht.s13 + W.bleed_handling*ht.s24)/(W.s13*ht.s13);
    ht.s16 = ht.s13*tau.bypassduct;
    Pt.s16 = Pt.s13*MODELDATA.pi.bypassduct;
    [Tt.s16, ht.s16, Prt.s16, cpt.s16, Rt.s16, gammat.s16, at.s16] = fair(2,0,0,ht.s16,0);  %get other properties
    W.s16 = W.s13 + W.bleed_handling;
    Wstd.s16 = W.s16*sqrt((Rt.s16*Tt.s16)/(Rstd*Tstd))/(Pt.s16/Pstd);


    % Bypass exhaust nozzle (isentropic efficiency = 1)
    % [station 16-18]
    ht.s18 = ht.s16;
    Tt.s18 = Tt.s16;
    Pt.s18 = Pt.s16;
    f.s18 = 0;
    W.s18 = W.s16;

    % Calculate Pt.s18req via an iteration of M.s18
    M.s18r = 1;      %assume choked flow
    [Tt.s18, f.s18, M.s18r, Tt18_T18, Pt18_P18, MFP.s18, V_sqTt.s18] = rgcompr(1,Tt.s18,f.s18,M.s18r,0,0,0,0);
    T.s18 = Tt.s18/(Tt18_T18);
    [T.s18, h.s18, Pr.s18, cp.s18, R.s18, gamma.s18, a.s18] = fair(1,f.s18,T.s18,0,0);
    V.s18 = sqrt(2*(ht.s18-h.s18));
    M.s18 = V.s18/a.s18;

    while (abs(M.s18r-M.s18)) > 0.001
        M.s18r = M.s18;
        [Tt.s18, f.s18, M.s18r, Tt18_T18, Pt18_P18, MFP.s18, V_sqTt.s18] = rgcompr(1,Tt.s18,f.s18,M.s18r,0,0,0,0);
        T.s18 = Tt.s18/(Tt18_T18);
        [T.s18, h.s18, Pr.s18, cp.s18, R.s18, gamma.s18, a.s18] = fair(1,f.s18,T.s18,0,0);
        V.s18 = sqrt(2*(ht.s18-h.s18));
        M.s18 = V.s18/a.s18;
    end

    rho.s18 = W.s18/(POINTDATA.A.s18*V.s18);
    P.s18 = rho.s18*R.s18*T.s18;
    Pt.s18req = Pt18_P18*P.s18;

    
    % --------------------------------------------------------------------
    % Overall performance calculations
    FG = W.s8*V.s8 + POINTDATA.A.s8*(P.s8-Pamb) + W.s18*V.s18 + POINTDATA.A.s18*(P.s18-Pamb);
    FN = FG - W.s0*V.s0;
    BPR = W.s13/W.s21;
    eta_prop = 2/(1+FG/((W.s8+W.s18)*V.s0));
    F_m0 = FN/W.s0;
    SFC = W.fuel*9.81/FN;    % [1/s]

    
    % --------------------------------------------------------------------
    % Calculate enthalpy increases
    dH.lpt = W.s48*(ht.s48-ht.s49)*MODELDATA.eta.lspool;
    dH.ipt = W.s45*(ht.s45-ht.s46)*MODELDATA.eta.ispool;
    dH.hpt = W.s41*(ht.s41-ht.s42)*MODELDATA.eta.hspool;
    dH.lpc = W.s13*(ht.s13-ht.s2) + W.s21*(ht.s21-ht.s2) + MODELDATA.poweroff.lpc/MODELDATA.poweroff.eta_lpc;
    dH.ipc = W.s21*(ht.s24-ht.s21) + MODELDATA.poweroff.ipc/MODELDATA.poweroff.eta_ipc;
    dH.hpc = W.s31*(ht.s3-ht.s25) + W.cooling_hptngv*dH.cooling_hptngv + W.cooling_hpt*dH.cooling_hpt + ...
        W.cooling_iptngv*dH.cooling_iptngv + W.cooling_ipt*dH.cooling_ipt + W.cooling_lpt*dH.cooling_lpt + ...
        W.bleed_overboard*dH.bleed_overboard + MODELDATA.poweroff.hpc/MODELDATA.poweroff.eta_hpc;
    
    
    % --------------------------------------------------------------------
    % Create ERRORDATA
    error(1) = (Wstd.s21 - Wstd.s21map)/abs(Wstd.s21);
    error(2) = (Wstd.s25 - Wstd.s25map)/abs(Wstd.s25);
    error(3) = (Wstd.s41 - Wstd.s41map)/abs(Wstd.s41);
    error(4) = (Wstd.s45 - Wstd.s45map)/abs(Wstd.s45);
    error(5) = (Wstd.s48 - Wstd.s48map)/abs(Wstd.s48);
    error(6) = (dH.lpt - dH.lpc)/abs(dH.lpt);
    error(7) = (dH.ipt - dH.ipc)/abs(dH.ipt);
    error(8) = (dH.hpt - dH.hpc)/abs(dH.hpt);
    error(9) = (Pt.s8 - Pt.s8req)/abs(Pt.s8);
    error(10) = (Pt.s18 - Pt.s18req)/abs(Pt.s18);
    
    % --------------------------------------------------------------------
    % Limiter calculations - evaluate only when LIMITERDATA is given as input
    if nargin == 5
        Q = length(LIMITERSDATA);
        limiter_error = 0;
        for i=1:Q   %for every limiter
            eval(['limiter_error(i) = ',LIMITERSDATA(i).name,'-',num2str(LIMITERSDATA(i).value) ';']) %evaluate limiter, positive number means violation
        end
        error(11) = max(limiter_error);     %maximum error is used as limiter
    end                                             %this way convergence to most critical limiter is ensured
    
    
    % --------------------------------------------------------------------
    % Write variables to OFFPOINTDATA and remove duplicate data
    var = whos;
    for i=1:length(var)
        if ~strcmpi(var(i).class,'(unassigned)')
            data = eval([var(i).name]);
            eval(['OFFPOINTDATA.', var(i).name, ' = data;'])
        end
    end
    OFFPOINTDATA.feasible = true;                   %off-design point is feasible
    
    OFFPOINTDATA = rmfield(OFFPOINTDATA, 'GASDATA');
    OFFPOINTDATA = rmfield(OFFPOINTDATA, 'MODELDATA');
    OFFPOINTDATA = rmfield(OFFPOINTDATA, 'POINTDATA');
    OFFPOINTDATA = rmfield(OFFPOINTDATA, 'GUESSDATA');
catch   %catch error 
    OFFPOINTDATA.feasible = false;
    OFFPOINTDATA.error = lasterror();
end


% --------------------------------------------------------------------
% function eval_map(choice, Ncorr_rel, beta)
% purpose: performs (ideal/real) compressor/turbine map lookup 
% inputs:   choice (determines compressor type)
%           Ncorr_rel (corrected relative spool speed)
%           beta (beta value)
% outputs:  isen_eff (isentropic efficiency)
%           pi (pressure ratio)
%           Wstd (corrected mass flow)
% author:  Erwin Kok
% -------------------------------------------------------------------
function [isen_eff, pi, Wstd] = eval_map(choice, speed, beta)

    switch choice
        case 'lpc'
%             Wstd = interp2(MAPDATA.lpc.speed, MAPDATA.lpc.beta, MAPDATA.lpc.mass_flow, speed, beta, 'spline');
%             pi = interp2(MAPDATA.lpc.speed, MAPDATA.lpc.beta, MAPDATA.lpc.pi, speed, beta, 'spline');            
%             isen_eff = interp2(MAPDATA.lpc.speed, MAPDATA.lpc.beta, MAPDATA.lpc.efficiency, speed, beta, 'spline');
%             
            isen_eff = POINTDATA.isen_eff.fan;
            Wstd = speed*POINTDATA.Wstd.s2;
            pi = beta*MODELDATA.pi.fan;
        case 'ipc'
            isen_eff = POINTDATA.isen_eff.ipc;
            Wstd = speed*POINTDATA.Wstd.s21;
            pi = beta*MODELDATA.pi.ipc;        
        case 'hpc'
            isen_eff = POINTDATA.isen_eff.hpc;
            Wstd = speed*POINTDATA.Wstd.s25;
            pi = beta*MODELDATA.pi.hpc;
            
        case 'hpt'
            Wstd = POINTDATA.Wnond.s41*1*Pt.s41/sqrt(ht.s41)*sqrt((Rt.s41*Tt.s41)/(Rstd*Tstd))/(Pt.s41/Pstd); %obtain new std corr mass flow from constant non dimensional mass flow
            isen_eff = POINTDATA.isen_eff.hpt;
            pi = beta*POINTDATA.pi.hpt;
        case 'ipt'
            Wstd = POINTDATA.Wnond.s45*1*Pt.s45/sqrt(ht.s45)*sqrt((Rt.s45*Tt.s45)/(Rstd*Tstd))/(Pt.s45/Pstd); %obtain new std corr mass flow from constant non dimensional mass flow
            isen_eff = POINTDATA.isen_eff.ipt;
            pi = beta*POINTDATA.pi.ipt;
        case 'lpt'
            Wstd = POINTDATA.Wnond.s48*1*Pt.s48/sqrt(ht.s48)*sqrt((Rt.s48*Tt.s48)/(Rstd*Tstd))/(Pt.s48/Pstd); %obtain new std corr mass flow from constant non dimensional mass flow
            isen_eff = POINTDATA.isen_eff.lpt;
            pi = beta*POINTDATA.pi.lpt;
    end
end


% --------------------------------------------------------------------
% function burner_map(rel_bloading, b, eta_ds)
% purpose: calculates burner efficiency based on relative (wrt design point)
%           burner loading
% inputs:   rel_burner_loading (relative burner loading)
%           param_b (burner part load constant)
%           eta_ds (design point burner efficiency)
% outputs:  eta (off-design burner efficieny)
% author:  Erwin Kok
% -------------------------------------------------------------------
function [eta] = burner_map(rel_burner_loading, param_b, eta_designpoint)

    param_a = log10(1-eta_designpoint);
    param_c = param_a + param_b*log10(rel_burner_loading);
    eta = 1-10^(param_c);

end

end

% % --------------------------------------------------------------------
% % function scale_map(choice, map)
% % purpose: scales a map 
% % inputs:   choice (defines compressor type)
% %           map (contains map data)
% % outputs:  scaled_map (contains scaled map data)
% % author:  Erwin Kok
% % -------------------------------------------------------------------
% function [scaled_map] = scale_map(choice, map)
%     
%     %evaluate design point data
%     switch choice
%         case 'lpc'
%             Wstd_dp = POINTDATA.Wstd.s2;
%             pi_dp = POINTDATA.pi.fan;
%             isen_eff_dp = POINTDATA.isen_eff.fan;
%         case 'ipc'
%             Wstd_dp = POINTDATA.Wstd.s21;
%             pi_dp = POINTDATA.pi.ipc;
%             isen_eff_dp = POINTDATA.isen_eff.ipc;
%         case 'hpc'
%             Wstd_dp = POINTDATA.Wstd.s25;
%             pi_dp = POINTDATA.pi.hpc;
%             isen_eff_dp = POINTDATA.isen_eff.hpc;
%     end
% 
%     %find reference point in original map
%     Wstd_ref_map = interp2(map.speed,map.beta,map.mass_flow,map.speed_ref,map.beta_ref,'spline');
%     isen_eff_ref_map = interp2(map.speed,map.beta,map.efficiency,map.speed_ref,map.beta_ref,'spline');
%     pi_ref_map = interp2(map.speed,map.beta,map.pi,map.speed_ref,map.beta_ref,'spline');
% 
%     f_RNI_eff = 1;  %Reynolds correction for efficiency
%     f_RNI_w = 1;    %Reynolds correction for massflow (half that for efficiency)
% 
%     %evaluate correction factors
%     cf_mass = Wstd_dp/(Wstd_ref_map*f_RNI_w);
%     cf_isen_eff = isen_eff_dp/(isen_eff_ref_map*f_RNI_eff);
%     cf_pi = pi_dp/pi_ref_map;
%     cf_speed = 1/map.speed_ref;
% 
%     %construct scaled map
%     scaled_map.speed = cf_speed.*map.speed;
%     scaled_map.beta = map.beta;
%     scaled_map.mass_flow = cf_mass.*map.mass_flow;
%     scaled_map.efficiency = cf_isen_eff.*map.efficiency;
%     scaled_map.pi = cf_pi.*map.pi;
% 
% end
% 
% % --------------------------------------------------------------------
% % function get_nozzleCD(angle, presratio)
% % purpose: calculates effective area coefficient (CD) for given nozzle 
% %           angle and total pressure over static pressure.
% % inputs:   angle (nozzle angle)
% %           presratio (nozzle total pressure ratio)
% % outputs:  CD 
% % author:  Erwin Kok
% % -------------------------------------------------------------------
% function [CD] = get_nozzleCD(angle, presratio)
% 
%     presratio_range = 1:0.2:2;
%     angle_range = 0:5:30;
% 
%     A = [1.0000 1.0000 1.0000 1.0000 1.0000 1.0000;
%          0.9716 0.9762 0.9810 0.9857 0.9881 0.9905; 
%          0.9428 0.9524 0.9620 0.9714 0.9762 0.9810;
%          0.9142 0.9286 0.9430 0.9571 0.9643 0.9715;
%          0.8856 0.9048 0.9240 0.9428 0.9524 0.9620;
%          0.8570 0.8810 0.9050 0.9285 0.9405 0.9525;
%          0.8284 0.8572 0.8860 0.9142 0.9286 0.9430];
% 
%     CD = interp2(presratio_range, angle_range, A, presratio, angle);
% end



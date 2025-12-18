% --------------------------------------------------------------------
% function DSGN_performance_model(FCONDATA, MODELDATA)
% purpose: performs design point performance calculation of a three-spool,  
%          seperated exhaust turbofan engine. 
% requires: fair-function
%           rgcompr-function
% inputs: MODELDATA (contains parameter data of turbofan model)
%         FCONDATA  (contains flight condition data)
%         gaspath_flag
%         efficiency_variation_flag
%         bli_flag
% outputs: POINTDATA 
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
% --------------------------------------------------------------------

function [POINTDATA] = DSGN_performance_model(FCONDATA, MODELDATA, gaspath_flag, efficiency_variation_flag, bli_flag)
global GASDATA

try  %intercept errors to keep GA running

    %Write data in MODELDATA to workspace. This way POINTDATA will contain also
    % MODELDATA in organized way.
    fnames = fieldnames(MODELDATA);
    [p,q] = size(fnames);
    for i=1:p
        eval([fnames{i}, ' = MODELDATA.',fnames{i},';'])
    end
    clear p q i fnames;

    %Get ISA atmosphere data
    T.s0 = get_ISAdata(FCONDATA.altitude, FCONDATA.dtemperature, 'temperature');
    Pamb = get_ISAdata(FCONDATA.altitude, FCONDATA.dtemperature, 'pressure');
    a.s0 = get_ISAdata(FCONDATA.altitude, FCONDATA.dtemperature, 'speedofsound');

    %Get standard gas properties
    Rstd = get_ISAdata(0, 0, 'gasconstant');
    Tstd = get_ISAdata(0, 0, 'temperature');
    Pstd = get_ISAdata(0, 0, 'pressure');
    
    if bli_flag
       V.s0 = MODELDATA.Vi;
    else
       V.s0 = FCONDATA.mach*a.s0;
    end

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
    
    W.s0 = MODELDATA.Ws0;
    Wstd.s0 = W.s0*(sqrt((Rt.s0*Tt.s0)/(Rstd*Tstd))/(Pt.s0/Pstd));
    W.s1 = W.s0;


    % Inlet 
    % [station 1-2]
    pi.intake = MODELDATA.pi.intake;
    ht.s2 = ht.s0 * MODELDATA.tau.intake;
    [Tt.s2, ht.s2, Prt.s2, cpt.s2, Rt.s2, gammat.s2, at.s2] = fair(2,0,0,ht.s2,0);
    Prt.s2 = Prt.s0 * pi.intake;     %reduced total pressure
    Pt.s2 = Pt.s0 * pi.intake;       %total pressure

    W.s2 = W.s1;                                                    %massflow 
    Wstd.s2 = W.s2*sqrt((Rt.s2*Tt.s2)/(Rstd*Tstd))/(Pt.s2/Pstd);    %corrected massflow


    % Low-pressure compressor (inner stream fan)
    % [station 2-21]
    Prt.s21 = Prt.s2*MODELDATA.pi.lpc^(1/poly_eff.lpc);   % reduced pressure --> Prt.s21_Prt.s2 = pi_lpc^e.lpc
    Pt.s21 = Pt.s2*MODELDATA.pi.lpc;                       % total pressure
    [Tt.s21, ht.s21, Prt.s21, cpt.s21, Rt.s21, gammat.s21, at.s21] = fair(3,0,0,0,Prt.s21);  % get other properties at s24
    tau.lpc = ht.s21/ht.s2;

    Prt.s21i = Prt.s2*MODELDATA.pi.lpc;    % Get ideal properties to determine eta_lpc (isentropic efficiency)
    [Tt.s21i, ht.s21i, Prt.s21i, cpt.s21i, Rt.s21i, gammat.s21i, at.s21i] = fair(3,0,0,0,Prt.s21i);
    isen_eff.lpc = (ht.s21i-ht.s2)/(ht.s21-ht.s2);
    W.s21 = W.s2/(1+MODELDATA.bypass_ratio);                                   % massflow
    Wstd.s21 = W.s21*sqrt((Rt.s21*Tt.s21)/(Rstd*Tstd))/(Pt.s21/Pstd);   % corrected massflow


    % Outer stream fan 
    % [station 2-13]
    Prt.s13 = Prt.s2*MODELDATA.pi.fan^(1/MODELDATA.poly_eff.fan);    % reduced pressure
    Pt.s13 = Pt.s2*MODELDATA.pi.fan;                      % total pressure
    [Tt.s13, ht.s13, Prt.s13, cpt.s13, Rt.s13, gammat.s13, at.s13] = fair(3,0,0,0,Prt.s13); % get other properties at s13
    tau.fan = ht.s13/ht.s2;

    Prt.s13i = Prt.s2*MODELDATA.pi.fan;   % Get ideal properties
    [Tt.s13i, ht.s13i, Prt.s13i, cpt.s13i, Rt.s13i, gammat.s13i, at.s13i] = fair(3,0,0,0,Prt.s13i);
    isen_eff.fan = (ht.s13i-ht.s2)/(ht.s13-ht.s2);
    W.s13 = W.s2 - W.s21;                                               % massflow
    Wstd.s13 = W.s13*sqrt((Rt.s13*Tt.s13)/(Rstd*Tstd))/(Pt.s13/Pstd);   % corrected massflow


    % Intermediate compressor
    % [station 21-24]
    Prt.s24 = Prt.s21*MODELDATA.pi.ipc^(1/MODELDATA.poly_eff.ipc);   % reduced pressure --> Prt.s24_Prt.s21 = pi_f^e.ipc
    Pt.s24 = Pt.s21*MODELDATA.pi.ipc;                       % total pressure
    [Tt.s24, ht.s24, Prt.s24, cpt.s24, Rt.s24, gammat.s24, at.s24] = fair(3,0,0,0,Prt.s24);  % get other properties at s24
    tau.ipc = ht.s24/ht.s21;

    Prt.s24i = Prt.s21*MODELDATA.pi.ipc;    % Get ideal properties to determine eta_ipc (isentropic efficiency)
    [Tt.s24i, ht.s24i, Prt.s24i, cpt.s24i, Rt.s24i, gammat.s24i, at.s24i] = fair(3,0,0,0,Prt.s24i);
    isen_eff.ipc = (ht.s24i-ht.s21)/(ht.s24-ht.s21);
    W.s24 = W.s21;                                                       % massflow
    Wstd.s24 = W.s24*sqrt((Rt.s24*Tt.s24)/(Rstd*Tstd))/(Pt.s24/Pstd);   % corrected massflow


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
    Prt.s3 = Prt.s25*MODELDATA.pi.hpc^(1/MODELDATA.poly_eff.hpc);    % reduced pressure
    Pt.s3 = Pt.s25*MODELDATA.pi.hpc;                        % total pressure
    [Tt.s3, ht.s3, Prt.s3, cpt.s3, Rt.s3, gammat.s3, at.s3] = fair(3,0,0,0,Prt.s3); %get other properties at s3
    tau.hpc = ht.s3/ht.s25;
    dH.s25 = ht.s3-ht.s25;    % enthalpy increase by high pressure compressor (needed for cooling and bleed flows)

    Prt.s3i = Prt.s25*MODELDATA.pi.hpc; % Get ideal properties to determine eta_ipc (isentropic efficiency)
    [Tt.s3i, ht.s3i, Prt.s3i, cpt.s3i, Rt.s3i, gammat.s3i, at.s3i] = fair(3,0,0,0,Prt.s3i);
    isen_eff.hpc = (ht.s3i-ht.s25)/(ht.s3-ht.s25);
    W.s3 = W.s25;                                                   % massflow
    Wstd.s3 = W.s3*sqrt((Rt.s3*Tt.s3)/(Rstd*Tstd))/(Pt.s3/Pstd);    % corrected massflow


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

    dH.bleed_overboard = MODELDATA.bleed.hrel_overboard*dH.s25; % Set enthalpy fractions for bleed and cooling flows
    dH.cooling_hptngv = MODELDATA.cooling.hrel_hptngv*dH.s25;
    dH.cooling_hpt = MODELDATA.cooling.hrel_hpt*dH.s25;
    dH.cooling_iptngv = MODELDATA.cooling.hrel_iptngv*dH.s25;
    dH.cooling_ipt = MODELDATA.cooling.hrel_ipt*dH.s25;
    dH.cooling_lpt = MODELDATA.cooling.hrel_lpt*dH.s25;

    W.s31 = W.s3 - W.bleed_overboard - W.cooling_hptngv - W.cooling_hpt - ...
        W.cooling_iptngv - W.cooling_ipt - W.cooling_lpt;
    Wstd.s31 = W.s31*sqrt((Rt.s31*Tt.s31)/(Rstd*Tstd))/(Pt.s31/Pstd);    % corrected massflow


    % Burner 
    % [station 3.1-4]
    burner_loading = W.s31/((Pt.s31/Pstd)^1.8*exp(Tt.s31/300));

    f_1 = 0.10118 + 2.00376e-5*(700-Tt.s31);
    f_2 = 3.7078e-3 - 5.2368e-6*(700-Tt.s31) - 5.2632e-6*MODELDATA.T04;
    f_3 = 8.889e-8*abs(MODELDATA.T04-950);
    f.s4 = (f_1 - sqrt(f_1^2 + f_2) - f_3)/MODELDATA.eta.burner;
    f.s4 = f.s4*4.3124e7/MODELDATA.h_pr;

    clear f_1 f_2 f_3;
    [Tt.s4, ht.s4, Prt.s4, cpt.s4, Rt.s4, gammat.s4, at.s4] = fair(1,f.s4,MODELDATA.T04,0,0);
    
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

    cooling_effect_hptngv = interp1([0 0.02 0.05 0.1 0.15 0.2], [0.0 0.4 0.62 0.78 0.82 0.85], W.cooling_hptngv/W.s4);
    [Tt.cooling_hptngv, temp, temp, temp, temp, temp, temp] = fair(2,0,0,ht.s25+dH.cooling_hptngv,0);
    Tmetal.hptngv = Tt.s4 - cooling_effect_hptngv*(Tt.s4-Tt.cooling_hptngv);
    

    % High Pressure Turbine 
    % [station 41-42]
    tau.hpt = 1 - (W.s31*(ht.s3-ht.s25) + W.cooling_hptngv*dH.cooling_hptngv + W.cooling_hpt*dH.cooling_hpt + W.cooling_iptngv*dH.cooling_iptngv + ...
        W.cooling_ipt*dH.cooling_ipt + W.cooling_lpt*dH.cooling_lpt + W.bleed_overboard*dH.bleed_overboard + ...
        MODELDATA.poweroff.hpc/MODELDATA.poweroff.eta_hpc)/(MODELDATA.eta.hspool*W.s41*ht.s41);  %derived from energy balance on high-pressure compressor and turbine
    ht.s42 = ht.s41*tau.hpt;
    f.s42 = f.s41;      %fuel-air ratio
    [Tt.s42, ht.s42, Prt.s42, cpt.s42, Rt.s42, gammat.s42, at.s42] = fair(2,f.s42,0,ht.s42,0);  %get other properties

    pi.hpt = (Prt.s42/Prt.s41)^(1/MODELDATA.poly_eff.hpt); %hpt pressure ratio
    Pt.s42 = pi.hpt*Pt.s41;
    Prt.s42i = pi.hpt*Prt.s41;  % get ideal properties to compute isentropic efficiency
    [Tt.s42i, ht.s42i, Prt.s42i, cpt.s42i, Rt.s42i, gammat.s42i, at.s42i] = fair(3,f.s42,0,0,Prt.s42i);
    isen_eff.hpt = (ht.s41-ht.s42)/(ht.s41-ht.s42i);
    W.s42 = W.s41;          %massflow doesn't change
    Wstd.s42 = Wstd.s41;
    Wnond.s41 = W.s41*sqrt(ht.s41)/(1*Pt.s41);  %since the inlet area of the hpt does not change at off design conditions (no vgv etc) it is set at a reference value of 1

    cooling_effect_hpt = interp1([0 0.02 0.05 0.1 0.15 0.2], [0.0 0.4 0.62 0.78 0.82 0.85], W.cooling_hpt/W.s41);
    [Tt.cooling_hpt, temp, temp, temp, temp, temp, temp] = fair(2,0,0,ht.s25+dH.cooling_hpt,0);
    Tmetal.hpt = Tt.s41 - cooling_effect_hpt*(Tt.s41-Tt.cooling_hpt);
    
    
    % HPT cooling 
    % [station 42-43]
    tau.cooling_hpt = ((W.s42*ht.s42 + W.cooling_hpt*(ht.s25+dH.cooling_hpt))/(W.s42+W.cooling_hpt))/(ht.s42);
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

    cooling_effect_iptngv = interp1([0 0.02 0.05 0.1 0.15 0.2], [0.0 0.4 0.62 0.78 0.82 0.85], W.cooling_iptngv/W.s44);
    [Tt.cooling_iptngv, temp, temp, temp, temp, temp, temp] = fair(2,0,0,ht.s25+dH.cooling_iptngv,0);
    Tmetal.iptngv = Tt.s44 - cooling_effect_iptngv*(Tt.s44-Tt.cooling_iptngv);
    
    
    % Intermediate Turbine 
    % [station 45-46]
    tau.ipt = 1 - (W.s21*(ht.s24-ht.s21) + MODELDATA.poweroff.ipc/MODELDATA.poweroff.eta_ipc)/(W.s45*ht.s45*MODELDATA.eta.ispool);
    ht.s46 = ht.s45*tau.ipt;
    f.s46 = f.s45;  %fuel-air ratio
    [Tt.s46, ht.s46, Prt.s46, cpt.s46, Rt.s46, gammat.s46, at.s46] = fair(2,f.s46,0,ht.s46,0);

    pi.ipt = (Prt.s46/Prt.s45)^(1/MODELDATA.poly_eff.ipt); %ipt pressure ratio
    Pt.s46 = Pt.s45*pi.ipt;     
    Prt.s46i = pi.ipt*Prt.s45;  % get properties to calculate isentropic efficiency
    [Tt.s46i, ht.s46i, Pt.s46i, cpt.s46i, Rt.s46i, gammat.s46i, at.s46i] = fair(3,f.s46,0,0,Prt.s46i);
    isen_eff.ipt = (ht.s45-ht.s46)/(ht.s45-ht.s46i);
    W.s46 = W.s45;          %massflow doesn't change
    Wstd.s46 = Wstd.s45;
    Wnond.s45 = W.s45*sqrt(ht.s45)/(1*Pt.s45);  %since the inlet area of the ipt does not change at off design conditions (no vgv etc) it is set at a reference value of 1

    cooling_effect_ipt = interp1([0 0.02 0.05 0.1 0.15 0.2], [0.0 0.4 0.62 0.78 0.82 0.85], W.cooling_ipt/W.s45);
    [Tt.cooling_ipt, temp, temp, temp, temp, temp, temp] = fair(2,0,0,ht.s25+dH.cooling_ipt,0);
    Tmetal.ipt = Tt.s45 - cooling_effect_ipt*(Tt.s45-Tt.cooling_ipt);
    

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
    tau.lpt = 1 - (W.s13*(ht.s13-ht.s2) + W.s21*(ht.s21-ht.s2) + MODELDATA.poweroff.lpc/MODELDATA.poweroff.eta_lpc)/...
        (W.s48*ht.s48*MODELDATA.eta.lspool); 
    ht.s49 = ht.s48*tau.lpt;
    f.s49 = f.s48;  %fuel-air ratio
    [Tt.s49, ht.s49, Prt.s49, cpt.s49, Rt.s49, gammat.s49, at.s49] = fair(2,f.s49,0,ht.s49,0);

    pi.lpt = (Prt.s49/Prt.s48)^(1/MODELDATA.poly_eff.lpt); %lpt pressure ratio
    Pt.s49 = Pt.s48*pi.lpt;     
    Prt.s49i = pi.lpt*Prt.s48;  % get properties to calculate isentropic efficiency
    [Tt.s49i, ht.s49i, Pt.s49i, cpt.s49i, Rt.s49i, gammat.s49i, at.s49i] = fair(3,f.s49,0,0,Prt.s49i);
    isen_eff.lpt = (ht.s48-ht.s49)/(ht.s48-ht.s49i);
    W.s49 = W.s48;          %massflow doesn't change
    Wstd.s49 = Wstd.s48;
    Wnond.s48 = W.s48*sqrt(ht.s48)/(1*Pt.s48);  %since the inlet area of the ipt does not change at off design conditions (no vgv etc) it is set at a reference value of 1

    cooling_effect_lpt = interp1([0 0.02 0.05 0.1 0.15 0.2], [0.0 0.4 0.62 0.78 0.82 0.85], W.cooling_lpt/W.s48);
    [Tt.cooling_lpt, temp, temp, temp, temp, temp, temp] = fair(2,0,0,ht.s25+dH.cooling_lpt,0);
    Tmetal.lpt = Tt.s48 - cooling_effect_lpt*(Tt.s48-Tt.cooling_lpt);
    
    

    % LPT cooling
    % [station 49-5]
    tau.cooling_lpt = ((W.s49*ht.s49 + W.cooling_lpt*(ht.s25+dH.cooling_lpt))/(W.s49+W.cooling_lpt))/(ht.s49);
    ht.s5 = ht.s49*tau.cooling_lpt;        
    Pt.s5 = Pt.s49*MODELDATA.pi.coolingadd_lpt;
    W.s5 = W.s49 + W.cooling_lpt;          % massflow
    f.s5 = (W.s49*f.s49)/W.s5;        % fuel-air ratio
    [Tt.s5, ht.s5, Prt.s5, cpt.s5, Rt.s5, gammat.s5, at.s5] = fair(2,f.s5,0,ht.s5,0);  %get other properties
    Wstd.s5 = W.s5*sqrt((Rt.s5*Tt.s5)/(Rstd*Tstd))/(Pt.s5/Pstd); 


    % Core exhaust nozzle 
    % [station 5-8]
    ht.s8 = ht.s5;      %adiabatic expansion
    Tt.s8 = Tt.s5;      %adiabatic expansion
    Pt.s8 = Pt.s5;      
    Prt.s8 = Prt.s5;
    f.s8 = f.s45;

    % Calculate Pt8_P8 for choked nozzle conditions
    M.s8 = 1;
    [Tt.s8c, f.s8c, M.s8c, Tt_T.s8c, Pt_P.s8c, MFP.s8c, V_sqTt.s8c] = rgcompr(1,Tt.s8,f.s8,M.s8,0,0,0,0);

    % Calculate Pt8_P
    Pt8_Pamb = Pt.s8*MODELDATA.pi.corenozzle/Pamb;

    if (Pt8_Pamb < Pt_P.s8c)  %not choked
        %P.s8 = Pt.s8/(Pt8_P);   % P.s8 = Pamb
        Pamb_P8 = 1;        %P8 equals Pamb
        
        Pr.s8 = Prt.s8/Pt8_Pamb;    %isentropic expansion to Pamb
        [T.s8i, h.s8i, Pr.s8i, cp.s8i, R.s8i, gamma.s8i, a.s8i] = fair(3,f.s8,0,0,Pr.s8);
        
        h.s8 = ht.s8 - MODELDATA.isen_eff.corenozzle*(ht.s8-h.s8i);
        [T.s8, h.s8, Pr.s8, cp.s8, R.s8, gamma.s8, a.s8] = fair(2,f.s8,0,h.s8,0);
        %[T.s8, h.s8, P.s8, cp.s8, R.s8, gamma.s8, a.s8] = fair(3,f.s8,0,0,P.s8);
    else                 %choked flow
        Pamb_P8 = Pt_P.s8c/Pt8_Pamb;
        
        Pr.s8 = Prt.s8/Pt_P.s8c;    %isentropic expansion to Pcrit
        [T.s8i, h.s8i, Pr.s8i, cp.s8i, R.s8i, gamma.s8i, a.s8i] = fair(3,f.s8,0,0,Pr.s8);
        
        h.s8 = ht.s8 - MODELDATA.isen_eff.corenozzle*(ht.s8-h.s8i);
        [T.s8, h.s8, Pr.s8, cp.s8, R.s8, gamma.s8, a.s8] = fair(2,f.s8,0,h.s8,0);
    end

    V.s8 = sqrt(2*(ht.s8-h.s8));
    P.s8 = Pamb/Pamb_P8;
    M.s8 = V.s8/a.s8;

    W.s8 = W.s5;
    A.s8 = W.s8*R.s8*T.s8/(P.s8*V.s8);

    
    % Bypass duct (handling bleed intake)
    % [station 13-16]
    tau.bypassduct = (W.s13*ht.s13 + W.bleed_handling*ht.s24)/(W.s13*ht.s13);
    ht.s16 = ht.s13*tau.bypassduct;
    Pt.s16 = Pt.s13*MODELDATA.pi.bypassduct;
    [Tt.s16, ht.s16, Prt.s16, cpt.s16, Rt.s16, gammat.s16, at.s16] = fair(2,0,0,ht.s16,0);  %get other properties
    W.s16 = W.s13 + W.bleed_handling;
    Wstd.s16 = W.s16*sqrt((Rt.s16*Tt.s16)/(Rstd*Tstd))/(Pt.s16/Pstd);


    % Bypass exhaust nozzle 
    % [station 16-18]
    ht.s18 = ht.s16;    %adiabatic expansion
    Tt.s18 = Tt.s16;    %adiabatic expansion
    Pt.s18 = Pt.s16;
    Prt.s18 = Prt.s16;
    f.s18 = 0;

    % Calculate Pt18_P18 for choked nozzle conditions
    M.s18 = 1;
    [Tt.s18c, f.s18c, M.s18c, Tt_T.s18c, Pt_P.s18c, MFP.s18c, V_sqTt.s18c] = rgcompr(1,Tt.s18,f.s18,M.s18,0,0,0,0);

    % Calculate Pt18_P
    Pt18_Pamb = Pt.s18*MODELDATA.pi.bypassnozzle/Pamb;

    if (Pt18_Pamb < Pt_P.s18c)  %nozzle not choked
        %P.s18 = Pt.s18/(Pt18_P);
        Pamb_P18 = 1;        %P8 equals Pamb
        
        Pr.s18 = Prt.s18/Pt18_Pamb;    %isentropic expansion to Pamb
        [T.s18i, h.s18i, Pr.s18i, cp.s18i, R.s18i, gamma.s18i, a.s18i] = fair(3,f.s18,0,0,Pr.s18);
        
        h.s18 = ht.s18 - MODELDATA.isen_eff.bypassnozzle*(ht.s18-h.s18i);
        [T.s18, h.s18, Pr.s18, cp.s18, R.s18, gamma.s18, a.s18] = fair(2,f.s18,0,h.s18,0);
    else                    %choked flow
        Pamb_P18 = Pt_P.s18c/Pt18_Pamb;
        
        Pr.s18 = Prt.s18/Pt_P.s18c;    %isentropic expansion to Pcrit
        [T.s18i, h.s18i, Pr.s18i, cp.s18i, R.s18i, gamma.s18i, a.s18i] = fair(3,f.s18,0,0,Pr.s18);
        
        h.s18 = ht.s18 - MODELDATA.isen_eff.bypassnozzle*(ht.s18-h.s18i);
        [T.s18, h.s18, Pr.s18, cp.s18, R.s18, gamma.s18, a.s18] = fair(2,f.s18,0,h.s18,0);
    end

    V.s18 = sqrt(2*(ht.s18-h.s18));
    P.s18 = Pamb/Pamb_P18;
    M.s18 = V.s18/a.s18;

    W.s18 = W.s16;
    A.s18 = W.s18*R.s18*T.s18/(P.s18*V.s18);
    
   
    % --------------------------------------------------------------------
    % Overall performance calculations
    FG = W.s8*V.s8 + A.s8*(P.s8-Pamb) + W.s18*V.s18 + A.s18*(P.s18-Pamb);
    FN = FG - W.s0*V.s0;
    F_W0 = FN/W.s0;
    SFC = W.fuel*9.81/FN;    % [1/s]
    V.s8eff = F_W0 + V.s0;
    
    eta_propulsive = V.s0*FN/(0.5*W.s0*(V.s8eff^2-V.s0^2));
    eta_thermal = 0.5*W.s0*(V.s8eff^2-V.s0^2)/(W.fuel*MODELDATA.h_pr);
    eta_LP = isen_eff.lpt*isen_eff.fan*isen_eff.bypassnozzle*MODELDATA.eta.lspool;
    
    OPR = MODELDATA.pi.lpc*MODELDATA.pi.ipc*MODELDATA.pi.hpc;
    FPR_opt = (1 + (gamma.s0-1)/(2+(gamma.s0-1)*FCONDATA.mach^2)*((1+MODELDATA.bypass_ratio)^2/...
        (MODELDATA.bypass_ratio+1/eta_LP)^2*(F_W0/a.s0+FCONDATA.mach)^2-FCONDATA.mach^2))^(gamma.s0/(gamma.s0-1));      %Obtained from Guha Optimum Fan Pressure for Bypass Engines with mixed or separate exhauast streams 


    % --------------------------------------------------------------------
    % Simple Gas Path Design calculations to find blade height of last hpc compressor stage
    % Assumptions:
    %   1. Fan inlet Mach number = 0.65
    %   2. Maximal fan tip velocity is 1.6*a
    %   3. IPC inlet Mach number = 0.55
    %   4. Aerodynamic loading per stage is constant
    %   5. Axial velocity remains constant through compressor
    %   6. IPC has constant hub diameter
    %   7. HPC has constant tip diameter
    %   8. Axial velocity remains constant between IPC and HPC (handling bleed offtake)

    % Typical hub tip ratios:
    %   Fan hub tip ratio, Dh_Dt_fan = 0.35
    %   IPC hub tip ratio at inlet, Dh_Dt_ipc = 0.7
    %   HPC hub tip ratio at inlet, Dh_Dt_hpc = 0.78
    %   HPT hub tip ratio at inlet, Dh_Dt_hpt = 0.85
    
    if gaspath_flag     %perform only when gaspath_flag is true
        
        % Fan gas path
        % [station 2-21/13]
        [Tt.s2, temp, M.s2, Tt_T.s2, Pt_P.s2, MFP.s2, V_sqTt.s2] = rgcompr(1,Tt.s2,0,MODELDATA.Mach.fan_in,0,0,0,0);    %get MFP at fan inlet (assumed fan inlet Mach number)
        A.s2 = W.s2*sqrt(Tt.s2)/(MFP.s2*Pt.s2);                                 %calculate area from definition of MFP
        Dtip.s2 = sqrt(4*A.s2/(3.141592654*(1-MODELDATA.Dh_Dt.fan_in^2)));               %fan tip diameter
        Dhub.s2 = MODELDATA.Dh_Dt.fan_in*Dtip.s2;                               %fan hub diameter
        %RPM.lp_spool = MODELDATA.max_velo.fan*(V_sqTt.s2*sqrt(Tt.s2)/M.s2)*60/(pi*Dtip.fan);            %LP spool RPM based on maximal velocity at fan tip
        
        % IPC gas path
        % [station 21-24]
        [Tt.s21, temp, M.s21, Tt_T.s21, Pt_P.s21, MFP.s21, V_sqTt.s21] = rgcompr(1,Tt.s21,0,MODELDATA.Mach.ipc_in,0,0,0,0);    %get MFP at ipc inlet (assumed ipc inlet Mach number)
        A.s21 = W.s21*sqrt(Tt.s21)/(MFP.s21*Pt.s21);
        Dtip.s21 = sqrt(4*A.s21/(3.141592654*(1-MODELDATA.Dh_Dt.ipc_in^2)));
        Dhub.s21 = MODELDATA.Dh_Dt.ipc_in*Dtip.s21;
        Dhub.s24 = Dhub.s21;                    %ipc = constant hub diameter
        
        Va.s21 = V_sqTt.s21*sqrt(Tt.s21);       %axial velocity through ipc
        Va.s24 = Va.s21;                        %assumed constant through compressor
        
        V_sqTt.s24 = Va.s24/sqrt(Tt.s24);
        [Tt.s24, temp, M.s24, Tt_T.s24, Pt_P.s24, MFP.s24, V_sqTt.s24] = rgcompr(5,Tt.s24,0,0,0,0,0,V_sqTt.s24);    %get MFP at ipc outlet (known V_sqTt)
        A.s24 = W.s24*sqrt(Tt.s24)/(MFP.s24*Pt.s24);
        Dtip.s24 = sqrt(4/3.141592654*A.s24+Dhub.s24^2);
        Dh_Dt.ipc_out = Dhub.s24/Dtip.s24;
        
        % HPC gas path
        % [station 25-3]
        [Tt.s25, temp, M.s25, Tt_T.s25, Pt_P.s25, MFP.s25, V_sqTt.s25] = rgcompr(1,Tt.s25,0,M.s24,0,0,0,0);    %get MFP at hpc inlet (Mach number of IPC outlet)
        A.s25 = W.s25*sqrt(Tt.s25)/(MFP.s25*Pt.s25);
        Dtip.s25 = sqrt(4*A.s25/(3.141592654*(1-MODELDATA.Dh_Dt.hpc_in^2)));
        Dhub.s25 = MODELDATA.Dh_Dt.hpc_in*Dtip.s25;
        Dtip.s3 = Dtip.s25;                 %hpc = constant tip diameter
        
        Va.s25 = V_sqTt.s25*sqrt(Tt.s25);   %axial velocity through hpc
        Va.s3 = Va.s25;                     %assumed constant through compressor
        
        V_sqTt.s3 = Va.s3/sqrt(Tt.s3);
        [Tt.s3, temp, M.s3, Tt_T.s3, Pt_P.s3, MFP.s3, V_sqTt.s3] = rgcompr(5,Tt.s3,0,0,0,0,0,V_sqTt.s3);    %get MFP at HPC outlet (known V_sqTt)
        A.s3 = W.s3*sqrt(Tt.s3)/(MFP.s3*Pt.s3);
        Dhub.s3 = sqrt(Dtip.s3^2-4/3.141592654*A.s3);
        Dh_Dt.hpc_out = Dhub.s3/Dtip.s3;
        
        blade_height = 0.5*(Dtip.s3-Dhub.s3);
        Wnorm.s3 = W.s3*sqrt(Tt.s3/Tstd)/(Pt.s3/Pstd);
        Wnorm.s41 = W.s41*sqrt(Tt.s41/Tstd)/(Pt.s41/Pstd);
        Re.s3 = sqrt(Wnorm.s3)*Pt.s3/(Tt.s3^1.7);
        Re.s41 = sqrt(Wnorm.s41)*Pt.s41/(Tt.s41^1.7);     
    end
    
    % --------------------------------------------------------------------
    % Simple efficiency variation with Reynolds number
    % Based on Lundbladh and Gronstedt
    % eta_c = 1 - Cc*Re.s3^(-0.4)    
    %       Cc = 0.42080241 for hpc,ipc and lpc
    %       Cc = 0.46755824 for fan
    % eta_t = 1 - Ct*Re.s41^(-0.2)
    %       Ct = 0.15994603 for hpt, ipt and lpt
    
    if efficiency_variation_flag
        eff_error.hpc = (1-0.42080241*Re.s3^(-0.4)) - MODELDATA.poly_eff.hpc;
        eff_error.fan = (1-0.46755824*Re.s3^(-0.4)) - MODELDATA.poly_eff.fan;
        eff_error.hpt = (1-0.15994603*Re.s41^(-0.2)) - MODELDATA.poly_eff.hpt;
    else
        eff_error.hpc = 0;
        eff_error.fan = 0;
        eff_error.hpt = 0;
    end
    
    % --------------------------------------------------------------------
    % Write variables to POINTDATA
    var = whos;
    for i=1:length(var)
        if ~strcmpi(var(i).class,'(unassigned)')
            data = eval([var(i).name]);
            eval(['POINTDATA.', var(i).name, ' = data;'])
        end
    end

    % Remove MODELDATA, GASDATA field
    s = {'MODELDATA' 'GASDATA'};
    POINTDATA = rmfield(POINTDATA, s);

    % Mark POINTDATA as feasible
    POINTDATA.feasible = true;     

catch   %no feasible operating point
    POINTDATA.error = lasterror();
    POINTDATA.feasible = false;
end
end

% --------------------------------------------------------------------
% function get_nozzleCD(angle, presratio)
% purpose: calculates effective area coefficient (CD) for given nozzle 
%           angle and total pressure over static pressure.
% inputs:   angle (nozzle angle)
%           presratio (nozzle total pressure ratio)
% outputs:  CD 
% author:  Erwin Kok
% -------------------------------------------------------------------

function [CD] = get_nozzleCD(angle, presratio)

presratio_range = 1:0.2:2;
angle_range = 0:5:30;

Amat = [1.0000 1.0000 1.0000 1.0000 1.0000 1.0000;
     0.9716 0.9762 0.9810 0.9857 0.9881 0.9905; 
     0.9428 0.9524 0.9620 0.9714 0.9762 0.9810;
     0.9142 0.9286 0.9430 0.9571 0.9643 0.9715;
     0.8856 0.9048 0.9240 0.9428 0.9524 0.9620;
     0.8570 0.8810 0.9050 0.9285 0.9405 0.9525;
     0.8284 0.8572 0.8860 0.9142 0.9286 0.9430];
 
CD = interp2(presratio_range, angle_range, Amat, presratio, angle);
end



    




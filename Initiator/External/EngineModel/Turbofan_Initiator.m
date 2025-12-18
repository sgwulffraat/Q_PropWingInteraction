function[F,mdotf] = Turbofan_Initiator(D,Alt,Mach,FPRC,FPRD,LPCPR,HPCPR,tt4,CCPR,BPR,HPTStages,LPTStages)
%% This function calculates the thrust and mass flow rate of a turbofan engine
% [F,mdotf] = Turbofan_Initiator(2.2165,11280,0.78,1.65,1.65,1.53,12.4,1187.3,0.96,5.7,2,5)
% It does so by calculating the state of a gas-air mixture at different 
% stages (numbers) in the engine. It uses the following external functions:
% Fan                            (21)   compression.m
% Bypass Duct                    (13)   compression.m
% Low Pressure Compressor        (25)   compression.m
% High Pressure Compressor       (3)    compression.m
% Combustion                     (4)    combustion.m
% High Pressure Turbine          (44)   expansion.m
% Low Pressure Turbine           (5)    expansion.m
% Hot or Cold Nozzle           (7),(16) choked.m

% Furthermore the following tools are used:
% Cooling Air (Bleed Air)               bleedport.m
% Air Properties                        getairprop.m
% Gas Properties                        getgasprop.m
%% Inputs
% Molar Compostion of Air: N2,O2,Ar,CO2,H2O 
MassFracAir     =  [0.7547 0.2320 0.0128 0.00046 0];    % Air Mass Fraction
Fan_Utip        =  -508.171*FPRD^2+2968.66*FPRD-2208;   % Fan tip speed [ft/s]
OPR             =  FPRC*LPCPR*HPCPR;                    % Overall pressure ratio
prc_duct        =  1;                                   % duct pressure ratio
prd_duct        =  1;                                   % ?
Tb              =  1200;                                % turbine blade maximum material temperature

%% Initial Cooling Requirement
nBleed_hpc      =  0;                                   % Number of stages where bleed air is extracted
bleed_hpc       =  0;                                   % bleed air used from the HPC? (Yes==1, No==0)
bleedSt_hpc     =  0;                                   % First stage where bleed air is extracted
hptBleed        =  false;                               % bleed air used at the HPT? (false || True)
lptBleed        =  false;                               % bleed air used at the LPT? (false || True)                       
CoolingAccuracy =  0;                                   % 
greenlight      =  0;                                   % 
bleed_hpcTemp   =  zeros(1,2);                          % 
mbReqHPT        =  zeros(2*HPTStages+1,2);              % allocate a matrix to speed up the program
mbReqLPT        =  zeros(2*LPTStages+1,2);              % allocate a matrix to speed up the program
    
%% Ambient Conditions and Component Properties         
[ta,a,pa,rho]   = atmosisa(Alt);    % Load Atmospheric Data Dependent on Altitude
pa              = pa*1e-5;          % Convert pressure units (Pa to bar)
ap              = getAirProp(ta);   % Retreive ambient air properties
    cp          = ap(1);            % Cp value gas
    g2          = ap(2);            %
Ca              = a*Mach;           % Flight Speed [m/s]
Ai              = pi*D^2/4;         % Area inlet [m^2]
mdot            = rho*Ai*Ca;        % Mass flow air at inlet [kg/s]
                    
E_fd            = -1.07547e-8*Fan_Utip^2-4.58201e-6*Fan_Utip+0.95; %Efficiency fan
E_fc            = E_fd;     %Efficiency fan
E_lpc           = 0.93;     %Efficiency Low Pressure Compressor
E_hpc           = 0.918;    %Efficiency High Pressure Compressor
E_hpt           = 0.8815;   %Efficiency High Pressure Turbine
E_lpt           = 0.9050;   %Efficiency Low Pressure Turbine
E_i             = 0.974;    %Efficiency Inlet?
        
E_cc            = 0.995;    %Efficiency Combustion Chamber
E_m             = 0.995;    %Efficiency
E_n             = 0.95;     %Efficiency
tf              = 288.15;   %

%% Inlet conditions
% Stage 2 is inlet before fan face
tt2             = ta+(Ca^2/2/cp);       % Total inlet temperature conversion
pt2             = pa*(1+(E_i*Ca^2/2/cp/ta))^(g2/(g2-1)); % Total P conversion
mdot2           = mdot;                 % Mass flow rate inlet
mdot21          = mdot2/(BPR+1);        % Mass flow rate LPC
mdot13          = mdot2/(1+(1/BPR));    % Mass flow rate Bypass
    
ap              = getAirProp(tt2);      % Retreive inlet air properties
    cp2         = ap(1);                % C_p air at the inlet
    ka2         = ap(2);                % Kappa_air at the inlet
 
%% Fan
% Calculate conditions after the fan location by using the function compression
stages      =  1;

% Stage 21 is inlet LPC
fanc        =  compression(pt2,tt2,stages,FPRC,E_fc,mdot21,0,0,0);
pt21        =  fanc(stages+1,1);
tt21        =  fanc(stages+1,2);
ka21        =  fanc(stages+1,3);
cp21        =  fanc(stages+1,4);
P_fc        =  fanc(stages+1,6);

%stage 13 is bypass duct
fand        =  compression(pt2,tt2,stages,FPRD,E_fd,mdot13,0,0,0);
pt13        =  fand(stages+1,1);
tt13        =  fand(stages+1,2);
ka13        =  fand(stages+1,3);
cp13        =  fand(stages+1,4);
P_fd        =  fand(stages+1,6);
    
%% Low Pressure Compressor
% stage 25 is exit LPC
stages      =  3;     
lpc         =  compression(pt21,tt21,stages,LPCPR,E_lpc,mdot21,0,0,0);
pt25        =  lpc(stages+1,1);
tt25        =  lpc(stages+1,2);
ka25        =  lpc(stages+1,3);
cp25        =  lpc(stages+1,4);
mdot25      =  lpc(stages+1,5);
P_lpc       =  lpc(stages+1,6);

%% High Pressure Compressor
k = 1;
while CoolingAccuracy == 0
    % stage 3 is exit HPC
    stages       =  10;
    hpc          =  compression(pt25,tt25,stages,HPCPR,E_hpc,mdot25,nBleed_hpc,bleed_hpc,bleedSt_hpc);
    pt3          =  hpc(stages+1,1);
    tt3          =  hpc(stages+1,2);
    ka3          =  hpc(stages+1,3);
    cp3          =  hpc(stages+1,4);
    mdot3        =  hpc(stages+1,5);
    P_hpc        =  hpc(stages+1,6);

    %% Combustion Chamber
    % stage 4 is exit combustion chamber
    cc           =  combustion(tt3,tt4,tf,mdot3,E_cc,MassFracAir,pt3,CCPR,1);
    mdotf        =  cc(1);      % Mass Flow Rate Fuel
    cp4          =  cc(2);      % C_p gas
    pt4          =  cc(3);      % Total Pressure
    massFracCC   =  cc(4:8);    %
    mdot_CO2     =  cc(9);      % Mass Flow Rate CO2
    mdot_H2O     =  cc(10);     % Mass Flow Rate H2O
    kg4          =  cc(12);     % Kappa_gas
    mdot4        =  mdot3+mdotf;% Mass Flow Rate Air-Gas Mixture
    P_cc         =  E_cc * cp4 * mdotf * (tt4 - tt3); % Power Generated in Combustion Chamber

    %% Cooling
    if hptBleed == true && lptBleed == true
        TcoolingHPT = hpc(1,8);
        TcoolingLPT = hpc(2,8);
    elseif hptBleed == true && lptBleed == false
        TcoolingHPT = hpc(1,8);
        TcoolingLPT = 0;
    elseif hptBleed == false && lptBleed == true
        TcoolingHPT = 0;
        TcoolingLPT = hpc(1,8);
    else
        TcoolingHPT = 0;
        TcoolingLPT = 0;
    end

    %% High Pressure Turbine
    % stage 45 is inlet LPT == exit HPT (stage 44)
    
    [hpt,massFrac,mbHPT] = expansion(pt4,tt4,mdot4,HPTStages,P_hpc,E_m,E_hpt,massFracCC,mbReqHPT,MassFracAir,TcoolingHPT,1,Tb);
    pt45         =  hpt(2*HPTStages+1,1);   % Total Pressure
    tt45         =  hpt(2*HPTStages+1,2);   % Total Temperature
    kg45         =  hpt(2*HPTStages+1,3);   % Kappa_Gas
    cp45         =  hpt(2*HPTStages+1,4);   % C_p gas
    mdot45       =  hpt(2*HPTStages+1,8);   % Mass Flow Rate Stage 45
    massFracHpt  =  massFrac;               % 
    P_hpt        =  P_hpc / E_m;            % Power extracted at HPT = HPC / mechanical_eff

    %% Low Pressure Turbine 
    % stage 5 is exit LPT
    P_req        =  P_lpc + P_fd + P_fc;    % The LPT drives the Fan (P_fd & P_fc) and the LPC
    [lpt,massFrac,mbLPT]    =  expansion(pt45,tt45,mdot45,LPTStages,P_req,E_m,E_lpt,massFracHpt,mbReqLPT,MassFracAir,TcoolingLPT,2,Tb);
    pt5          =  lpt(2*LPTStages+1,1);   % Total Pressure
    tt5          =  lpt(2*LPTStages+1,2);   % Total Temperature
    kg5          =  lpt(2*LPTStages+1,3);   % Kappa_Gas
    cp5          =  lpt(2*LPTStages+1,4);   % C_p gas
    mdot5        =  lpt(2*LPTStages+1,8);   % Mass Flow Rate Stage 5
    massFracLpt  =  massFrac;               % 
    P_lpt        =  P_req / E_m;            % Power extracted at LPT = LPC / mechanical_eff

    %% Cooling Requirement
    for l = 1:length(mbHPT)
        pReqHPT(l,1)  =  hpt(l,1);
    end

    for l = 1:length(mbLPT)
        pReqLPT(l,1)  =  lpt(l,1);
    end

    mbReqHPT   =   [mbHPT,pReqHPT];
    mbReqLPT   =   [mbLPT,pReqLPT];

    if (sum(mbReqHPT(:,1)) > 1e-10)
        hptBleed  =  true;
    else
        hptBleed  =  false;
    end

    if (sum(mbReqLPT(:,1)) > 1e-10)
        lptBleed  =  true;
    else
        lptBleed  =  false;
    end

    bleedStHPTTemp     =  bleedport(mbReqHPT,hpc);
    bleedStLPTTemp     =  bleedport(mbReqLPT,hpc);
    bleedSt_hpcTemp    =  [max(bleedStHPTTemp),max(bleedStLPTTemp)];

    if k==1 || length(bleedSt_hpc) ~= length(bleedSt_hpcTemp)
        bleedStHPT     =  bleedport(mbReqHPT,hpc);
        bleedStLPT     =  bleedport(mbReqLPT,hpc);
        bleedSt_hpc    =  [max(bleedStHPT),max(bleedStLPT)];
    end

    if sum(mbReqLPT(:,1)>0)
        tempmb  = sum(mbReqLPT(:,1));
    else
        tempmb  = 0;
    end

    bleed_hpc   =  [sum(mbReqHPT(:,1)),tempmb];
    nBleed_hpc  =  length(bleedSt_hpc);

    error       =  sum(bleed_hpcTemp(1))./sum(bleed_hpc(1));

    if length(bleed_hpc)==2
        if sum(bleed_hpc(2)) >= 1e-8

                error2   =  sum(bleed_hpcTemp(2))./sum(bleed_hpc(2));
                if (error2 <1.0001) && (error2 > 0.9999)
                    greenlight  =  1;
                end

        elseif sum(bleed_hpc(2))< 1e-8
            greenlight  =  1;
        end
    else
        greenlight  =  1;
    end

    if (((error < 1.0001) && (error > 0.9999)) && greenlight == 1) || hptBleed == false && lptBleed == false
        CoolingAccuracy = 1;
    end

    bleed_hpcTemp  =  bleed_hpc;
    k = k+1;
end

%% Hot Nozzle
% Stage 7 is 
pt7       =   pt5*prc_duct;
tt7       =   tt5;
mdot7     =   mdot5;
massFrac7 =   massFracLpt;
kg        =   kg5;
prc7      =   1/(1-(kg-1)/(kg+1)/E_n)^(kg/(kg-1));
pr7       =   pt7/pa;

if    pr7 > prc7
    C      =  choked(pt7,tt7,prc7,mdot7,massFrac7);
    C8     =  C(1);
    A8     =  C(2);
    p8     =  C(3);
    t8     =  C(4);
    kg8    =  C(6);
    R      =  C(7);
    cp8    =  C(8);
    Fc     =  mdot7*(C8-Ca) + A8*(p8-pa)*1e5;   % Nett Thrust Core (F = mdot * dV + A * dP)
    Fc_g   =  mdot7*C8 + A8*(p8-pa)*1e5;        % Gross Thrust Core (F = mdot * V8 + A*dP)
else 
    C      =  unchoked(pr7,tt7,E_n,massFrac7);
    p8     =  pa;
    t8     =  C(3);
    C8     =  C(1);
    cp8    =  C(2);
    R      =  C(4);
    kg8    =  C(5);
    Fc     =  mdot7*(C8-Ca);    % Thrust Core
    Fc_g   =  mdot7*C8;         % Gross Thrust Core (F = mdot * V8 + A*dP)
end

%% Cold Nozzle
pt17       =   pt13*prd_duct;
tt17       =   tt13;
mdot17     =   mdot13;
massFrac17 =   MassFracAir;
ka         =   ka13;
prc17      =   1/(1-(ka-1)/(ka+1)/E_n)^(ka/(ka-1));
pr17       =   pt17/pa;

if  pr17 > prc17
    Duct   =   choked(pt17,tt17,prc17,mdot17,massFrac17);
    C18    =   Duct(1);
    A18    =   Duct(2);
    p18    =   Duct(3);
    t18    =   Duct(4);
    ka18   =   Duct(6);
    R18    =   Duct(7);
    ca18   =   Duct(8);
    Fd     =   mdot17*(C18-Ca)+A18*(p18-pa)*1e5; % Thrust Bypass (Duct)
    Fd_g   =   mdot17* C18    +A18*(p18-pa)*1e5; % Gross Thrust bypass (F = mdot * V18 + A*dP)
else
    Duct   =   unchoked(pr17,tt17,E_n,massFrac17);
    p18    =   pa;
    t18    =   Duct(3);
    C18    =   Duct(1);
    ca18   =   Duct(2);
    R18    =   Duct(4);
    ka18   =   Duct(5);
    Fd     =   mdot17*(C18-Ca); % Thrust Bypass (Duct)
    Fd_g   =   mdot17* C18;     % Gross Thrust bypass (F = mdot * V18 + A*dP)
end

%% Engine Performance
F = (Fc+Fd)/1000; % Duct + Core Thrust [kN]
P_available  = P_cc - (P_hpt - P_hpc) - (P_lpt - P_req);
P_thrust = F * 1000 * Ca;

CoolingPercentageHPT  =  mbReqHPT(:,1)./mdot21*100;
CoolingPercentageLPT  =  mbReqLPT(:,1)./mdot21*100;

TotalCoolingHPT       =  sum(CoolingPercentageHPT);
TotalCoolingLPT       =  sum(CoolingPercentageLPT);
TotalCooling          =  TotalCoolingHPT+TotalCoolingLPT;

end
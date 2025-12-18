function[F,mdotf] = Turboshaft_Initiator(D,Alt,Mach,FPRC,FPRD,LPCPR,HPCPR,tt4,CCPR,HPTStages,LPTStages)
% [F,mdotf] = Turboshaft_Initiator(0.8382,11280,0.45,1.65,1.65,1.53,12.4,1187.3,0.96,2,2)
%% This function calculates the power and shaftspeed of a turboshaft engine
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

%% Literature
% Hard coded figures are based on PW 127-M turboprop engine used in the ATR 72-600 aircraft
% source 1
% source 2
% etc..

%% Inputs
% Molar Compostion of Air: N2,O2,Ar,CO2,H2O 
MassFracAir     =  [0.7547 0.2320 0.0128 0.00046 0];    % Air Mass Fraction
Fan_Utip        =  -508.171*FPRD^2+2968.66*FPRD-2208;   % Fan tip speed [ft/s]
OPR             =  FPRC*LPCPR*HPCPR;                    % Overall pressure ratio
prc_duct        =  1;                                   % duct pressure ratio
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
ap              = getAirProp(ta);   % Get air properties at ambient conditions
cp              = ap(1);            % Cp value gas
g2              = ap(2);            % Kappa air
Ca              = a*Mach;           % inflow speed [m/s] at inlet
Ai              = pi*D^2/4;         % Area inlet [m^2]
mdot            = rho*Ai*Ca;        % Mass flow rate air at inlet
                    
E_fd            = -1.07547e-8*Fan_Utip^2-4.58201e-6*Fan_Utip+0.95; %Efficiency fan
E_fc            = E_fd;     %Efficiency fan
E_lpc           = 0.93;     %Efficiency Low Pressure Compressor
E_hpc           = 0.918;    %Efficiency High Pressure Compressor
E_hpt           = 0.8815;   %Efficiency High Pressure Turbine
E_lpt           = 0.9050;   %Efficiency Low Pressure Turbine
E_i             = 0.974;    %Efficiency Inlet?
        
E_cc            = 0.995;    %Efficiency Combustion Chamber
E_m             = 0.995;    %Efficiency Mechnical
E_n             = 0.95;     %Efficiency Nozzle
tf              = 288.15;   %

%% Inlet conditions
% Stage 2 is inlet before fan face
tt2             = ta+(Ca^2/2/cp);       % Total inlet temperature
pt2             = pa*(1+(E_i*Ca^2/2/cp/ta))^(g2/(g2-1));
mdot2           = mdot;                 % Mass flow rate inlet
    
%% Low Pressure Compressor
% stage 25 is exit LPC
stages      =  3;     
lpc         =  compression(pt2,tt2,stages,FPRC,E_fc,mdot2,0,0,0);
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
    P_cc         =  E_cc * cp4 * mdot4 * (tt4 - tt3); % Power Generated in Combustion Chamber 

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
    P_hpt        =  P_hpc + P_lpc;                  % Power required to drive the HPC
    [hpt,massFrac,mbHPT] = expansion(pt4,tt4,mdot4,HPTStages,P_hpt,E_m,E_hpt,massFracCC,mbReqHPT,MassFracAir,TcoolingHPT,1,Tb);
    pt45         =  hpt(2*HPTStages+1,1);   % Total Pressure
    tt45         =  hpt(2*HPTStages+1,2);   % Total Temperature
    kg45         =  hpt(2*HPTStages+1,3);   % Kappa_Gas
    cp45         =  hpt(2*HPTStages+1,4);   % C_p gas
    mdot45       =  hpt(2*HPTStages+1,8);   % Mass Flow Rate Stage 45
    massFracHpt  =  massFrac;               % 

    %% Low Pressure Turbine
    % Stage 5 is exit LPT
    pt5         =   pa / E_n;           % Pressure derived from exit pressure
    pr5         =   pt5 / pt45;         % Pressure Ratio
    kg5         =   kg45;               % kappa_gas (might not be correct !)
    tt5         =   tt45 * (1 - E_lpt * (1 - pr5 ^ ((kg5-1)/kg5))); %isentropic relation for temp
    mdot5       =   mdot45;             % Mass flow rate
    P_lpt       =   mdot5 * cp45 * (tt45 - tt5); % Power generated at turbine stage
    P_shaft     =   P_lpt * E_m;        % Shaft Power generated
    
%     %% Low Pressure Turbine 
%     % stage 5 is exit LPT
%     P_lpt        =  P_cc - P_hpt;          % Power left to drive the Shaft
     [lpt,massFracLpt,mbLPT]    =  expansion(pt45,tt45,mdot45,LPTStages,P_lpt,E_m,E_lpt,massFracHpt,mbReqLPT,MassFracAir,TcoolingLPT,2,Tb);
%     pt5          =  lpt(2*LPTStages+1,1);   % Total Pressure
%     tt5          =  lpt(2*LPTStages+1,2);   % Total Temperature
%     kg5          =  lpt(2*LPTStages+1,3);   % Kappa_Gas
%     cp5          =  lpt(2*LPTStages+1,4);   % C_p gas
%     mdot5        =  lpt(2*LPTStages+1,8);   % Mass Flow Rate Stage 5            % 
%     P_shaft = mdot5 * cp5 * (tt45 - tt5);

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
pt7       =   pt5*prc_duct;                             % Pressure at nozzle
tt7       =   tt5;                                      % Temperature at nozzle
mdot7     =   mdot5;                                    % Mass flow rate
massFrac7 =   massFracLpt;                              
kg        =   kg5;                                      % Kappa_gas
prc7      =   1/(1-(kg-1)/(kg+1)/E_n)^(kg/(kg-1));      % Critical Pressure ratio
pr7       =   pt7/pa;                                   % Pressure ratio nozzle

% Pressure ratio higher than critical (choked)
if    pr7 > prc7
    C      =  choked(pt7,tt7,prc7,mdot7,massFrac7); % Call external function
    C8     =  C(1);                                 % Flow speed at exit
    A8     =  C(2);                                 % Area exit
    p8     =  C(3);                                 % Pressure at exit
    t8     =  C(4);                                 % Temperature at exit
    kg8    =  C(6);                                 % Kappa_gas at exit
    R      =  C(7);                                 % Gas constant R
    cp8    =  C(8);                                 % Cp value at exit
    Fc      =  mdot7*(C8-Ca)+A8*(p8-pa)*1e5/1000;   % Thrust produced in core [kN]
    
% Pressure ratio lower than criticial (unchoked)
else 
    C      =  unchoked(pr7,tt7,E_n,massFrac7);      % Call external function
    p8     =  pa;                                   % Pressure equal to ambient
    t8     =  C(3);                                 % Temperature at exit
    C8     =  C(1);                                 % Flow speed at exit
    cp8    =  C(2);                                 % Cp value at exit
    R      =  C(4);                                 % Gas constant R
    kg8    =  C(5);                                 % Kappa_gas at exit
    Fc      =  mdot7*(C8-Ca)/1000;                  % Thrust produced in core [kN]
end

%% Propeller
N_hp_spool = 34000;         % High Pressure Spool Speed [RPM]
N_lp_spool = 29000;         % Low Pressure Spool Speed [RPM]
N_shaft = 1212;             % Shaft speed [RPM]
T_shaft = 17350;            % Max torque shaft [Nm]
Fp = 0.9 * 0.8 * P_shaft / Ca; % E_gearbox * E_prop * Power/Flightspeed - to be programmed by using external prop program - Propeller Thrust [N]


%% Engine Performance
F = (Fc+Fp) / 1000;         % Core + Propeller Thrust [kN]

CoolingPercentageHPT  =  mbReqHPT(:,1)./mdot2*100;
CoolingPercentageLPT  =  mbReqLPT(:,1)./mdot2*100;

TotalCoolingHPT       =  sum(CoolingPercentageHPT);
TotalCoolingLPT       =  sum(CoolingPercentageLPT);
TotalCooling          =  TotalCoolingHPT+TotalCoolingLPT;

end
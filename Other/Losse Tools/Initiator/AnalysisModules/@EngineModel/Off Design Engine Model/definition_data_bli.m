% --------------------------------------------------------------------
% definition_thermodynamic_data
% Purpose: create the following data structures
%   GASDATA     contains thermodynamic gas data
%   FCONDATA    contains flight condition data
%   MODELDATA   contains 3-spool separate exhaust turbofan data
% Author: Erwin Kok
% --------------------------------------------------------------------

%Definition data classic
global GASDATA

%% Thermodynamic Gas Data
create_gasdata;     %create structure GASDATA

%% Fligth conditions
FCONDATA.altitude = 35000;      % Altitude [ft]
FCONDATA.mach = 0.85;           % Mach number [-]
FCONDATA.dtemperature = 0;

%% Basic Turbofan Data
MODELDATA.pi.intake = 0.99;     %intake pressure ratio [-]
MODELDATA.tau.intake = 1;       %intake enthalpy ratio [-]

MODELDATA.Ws0 = 500;        %freestream standard day corrected massflow [kg/s]
MODELDATA.bypass_ratio = 8.644;    %bypass ratio [-]
MODELDATA.T04 = 1639;           %burner temperature [K]
MODELDATA.pi.burner = 0.96;     %burner pressure ratio [-]
MODELDATA.eta.burner = 0.995;   %burner efficiency [-]
MODELDATA.burner_pl = 1.6;      %burner part load constant [-]
MODELDATA.h_pr = 43124000;      %fuel heating value [J/kg]

MODELDATA.eta.lspool = 0.995;         %low speed spool mechanical efficiency [-]
MODELDATA.eta.ispool = 0.995;         %int. speed spool mechanical efficiency [-]
MODELDATA.eta.hspool = 0.995;         %high speed spool mechanical efficiency [-]

MODELDATA.poweroff.lpc = 0;        %low speed spool take-off power [W]
MODELDATA.poweroff.ipc = 0;        %intermediate speed spool take-off power [W]
MODELDATA.poweroff.hpc = 0;        %high speed spool take-off power [W]
MODELDATA.poweroff.eta_lpc = 1;    %low speed spool power off-take efficiency [-]
MODELDATA.poweroff.eta_ipc = 1;    %int. speed spool power off-take efficiency [-]
MODELDATA.poweroff.eta_hpc = 1;    %high speed spool power off-take efficiency [-]

% Rotating Turbomachinery
MODELDATA.pi.fan = 1.89;        %Pressure ratio fan [-]
MODELDATA.pi.lpc = 1.89;        %Pressure ratio lpc [-]
MODELDATA.pi.ipc = 4.767;        %Pressure ratio ipc [-]  
MODELDATA.pi.hpc = 4.767;         %Pressure ratio hpc [-]

MODELDATA.poly_eff.fan = 0.89;  %Polytropic efficiency fan [-]
MODELDATA.poly_eff.lpc = 0.90;  %Polytropic efficiency lpc [-]
MODELDATA.poly_eff.ipc = 0.90;  %Polytropic efficiency ipc [-]
MODELDATA.poly_eff.hpc = 0.90;  %Polytropic efficiency hpc [-]
MODELDATA.poly_eff.hpt = 0.91;  %Polytropic efficiency hpt [-]
MODELDATA.poly_eff.ipt = 0.91;  %Polytropic efficiency ipt [-]
MODELDATA.poly_eff.lpt = 0.91;  %Polytropic efficiency lpt [-]

MODELDATA.N.lpc = 3500;        %Nominal lp spool speed [rpm]
MODELDATA.N.ipc = 10000;        %Nominal ip spool speed [rpm]
MODELDATA.N.hpc = 12500;        %Nominal hp spool speed [rpm]


%% Air System Parameters
MODELDATA.bleed.overboard = 0;    %overboard bleed flow fraction [-]
MODELDATA.bleed.handling = 0;        %handling bleed flow fraction [-]
MODELDATA.cooling.hptngv = 0;     %cooling flow fractions
MODELDATA.cooling.hpt = 0;
MODELDATA.cooling.iptngv = 0;
MODELDATA.cooling.ipt = 0;
MODELDATA.cooling.lpt = 0;            

MODELDATA.bleed.hrel_overboard = 0.5;       %relative offtake position w.r.t. hpc for overboard bleed flow [-] indicates added enthalpy by hpc
MODELDATA.cooling.hrel_hptngv = 1;          %relative offtake position w.r.t. hpc for cooling flows [-] indicates added enthalpy by hpc
MODELDATA.cooling.hrel_hpt = 1;
MODELDATA.cooling.hrel_iptngv = 0.5;
MODELDATA.cooling.hrel_ipt = 0.5;
MODELDATA.cooling.hrel_lpt = 0.3;

MODELDATA.pi.handling_bleed_offtake = 1;    %pressure ratio handling bleed flow offtake [-]     (between ipc and hpc)
MODELDATA.tau.handling_bleed_offtake = 1;   %enthalpy ratio handling bleed flow offtake[-]      (between ipc and hpc)
MODELDATA.pi.other_offtake = 1;             %pressure ratio other flows (cooling flows and overboard bleed flow) offtake [-]
MODELDATA.tau.other_offtake = 1;            %enthalpy ratio other flows (cooling flows and overboard bleed flow) offtake [-]

MODELDATA.pi.coolingadd_hptngv = 1;     %pressure ratio coolant mixers [-]
MODELDATA.pi.coolingadd_hpt = 1;
MODELDATA.pi.coolingadd_iptngv = 1;
MODELDATA.pi.coolingadd_ipt = 1;
MODELDATA.pi.coolingadd_lpt = 1;


%% Nozzle and Bypass properties
MODELDATA.isen_eff.corenozzle = 0.95;   %isentropic jet efficiency core nozzle [-]
MODELDATA.isen_eff.bypassnozzle = 0.95; %isentropic jet efficiency bypass nozzle [-]

MODELDATA.pi.corenozzle = 1;        %pressure ratio core nozzle [-]
MODELDATA.pi.bypassnozzle = 1;      %pressure ratio fan nozzle [-]

% Bypass duct properties
MODELDATA.pi.bypassduct = 1;        %pressure ratio bypass duct [-] (handling bleed intake)


%% Gas path calculations
MODELDATA.Mach.fan_in = 0.65;          %Assumed Mach number at inlet of fan [-]
MODELDATA.Mach.ipc_in = 0.55;          %Assumed Mach number at inlet of ipc [-]

MODELDATA.Dh_Dt.fan_in = 0.35;         %Hub-tip-diameter ratio of fan [-]
MODELDATA.Dh_Dt.ipc_in = 0.70;         %Hub-tip-diameter ratio of ipc at inlet [-]
MODELDATA.Dh_Dt.hpc_in = 0.78;         %Hub-tip-diameter ratio of hpc at inlet [-]


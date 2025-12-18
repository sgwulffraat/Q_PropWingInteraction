% --------------------------------------------------------------------
% function DSGN_propulsion_classic(Tmetal_limit, pi_intake, D_W0, MODELDATA, FCONDATA)
% purpose:  models classic propulsion system
% inputs:   Tmetal_limit    (metal temperature limit)
%           pi_intake       (intake pressure recovery)
%           D_W0            (installation drag per unit of massflow)
%           MODELDATA       (turbofan modeldata)
%           FCONDATA        (flight condition data)
% outputs:  PROPDATA        (propulsion system data)
% author:   Erwin Kok
% --------------------------------------------------------------------

function [PROPDATA] = DSGN_propulsion_classic(Tmetal_limit, pi_intake, D_W0, MODELDATA, FCONDATA)
global GASDATA

%evaluate pressure recovery based on guessed Vi
MODELDATA.pi.intake = pi_intake;

%evaluate engine performance
%first set parameters for newton raphson iteration on cooling flows
control_0 = [0.05 0.05 0.01 0.01]';     %first guess on cooling flows and FPR

%define variables and set parameters
NR_options.epsilon = 0.0001;        %Newton_Raphson options
NR_options.max_iterations = 100;    %Newton_Raphson options
NR_options.tolerance = [1 1 1 1];         %Newton_Raphson options

N = length(control_0);
error_0 = zeros(N,1);
error = zeros(N,1);
control = zeros(N,1);
J = zeros(N,N);
iteration = 1;
cooling_exit_flag = [];

%calculate initial error
MODELDATA.cooling.hptngv = control_0(1);
MODELDATA.cooling.hpt = control_0(2);
MODELDATA.cooling.iptngv = control_0(3);
MODELDATA.cooling.ipt = control_0(4);


[POINTDATA] = DSGN_performance_model(FCONDATA, MODELDATA, true, false, false);
error_0 = [POINTDATA.Tmetal.hptngv-Tmetal_limit POINTDATA.Tmetal.hpt-Tmetal_limit...
    POINTDATA.Tmetal.iptngv-Tmetal_limit POINTDATA.Tmetal.ipt-Tmetal_limit];

%check if errors are within specified tolerance
if (sum(abs(error_0)<NR_options.tolerance))==N
    cooling_exit_flag = 1;
end

%start iteration
while isempty(cooling_exit_flag)
    for i=1:N
        %error at small deviation from 'control_0'
        control = control_0;
        control(i,1) = control(i,1) + NR_options.epsilon;

        MODELDATA.cooling.hptngv = control(1);
        MODELDATA.cooling.hpt = control(2);
        MODELDATA.cooling.iptngv = control(3);
        MODELDATA.cooling.ipt = control(4);

        [POINTDATA] = DSGN_performance_model(FCONDATA, MODELDATA, true, false, false);
        error = [POINTDATA.Tmetal.hptngv-Tmetal_limit POINTDATA.Tmetal.hpt-Tmetal_limit ...
            POINTDATA.Tmetal.iptngv-Tmetal_limit POINTDATA.Tmetal.ipt-Tmetal_limit];
        J(:,i) = (error-error_0)/(NR_options.epsilon);
    end

    %perform Gaussian elimination
    d_control_0 = gaussElim(J,-error_0);

    %set new control_0
    control_0 = control_0 + d_control_0;

    MODELDATA.cooling.hptngv = control_0(1);
    MODELDATA.cooling.hpt = control_0(2);
    MODELDATA.cooling.iptngv = control_0(3);
    MODELDATA.cooling.ipt = control_0(4);

    [POINTDATA] = DSGN_performance_model(FCONDATA, MODELDATA, true, false, false);
    error_0 = [POINTDATA.Tmetal.hptngv-Tmetal_limit POINTDATA.Tmetal.hpt-Tmetal_limit ...
        POINTDATA.Tmetal.iptngv-Tmetal_limit POINTDATA.Tmetal.ipt-Tmetal_limit];            

     %update number of iterations and exitflag
    iteration = iteration + 1;
    %check if maximum number of iterations is not exceeded
    if iteration > NR_options.max_iterations
        cooling_exit_flag = 5;
    end
    %check if errors are within specified tolerance
    if (sum(abs(error_0)<NR_options.tolerance))==N
        cooling_exit_flag = 1;
    end
end %end of newton-raphson iteration

%adjust engine performance to match bl ingestion
PROPDATA.FN = POINTDATA.FN;
PROPDATA.Drag_nacelle = D_W0*POINTDATA.Wstd.s0;
PROPDATA.POINTDATA = POINTDATA;
PROPDATA.V0 = POINTDATA.V.s0;
PROPDATA.Tnet = PROPDATA.FN - PROPDATA.Drag_nacelle;
PROPDATA.FPR_opt = POINTDATA.FPR_opt;

PROPDATA.Wstd.s0 = POINTDATA.Wstd.s0;
PROPDATA.Wstd.s21 = POINTDATA.Wstd.s21;
PROPDATA.SFC = POINTDATA.SFC*POINTDATA.FN/PROPDATA.Tnet;
PROPDATA.eta_propulsive = PROPDATA.Tnet*PROPDATA.V0/(0.5*POINTDATA.W.s8*POINTDATA.V.s8^2 + ...
    0.5*POINTDATA.W.s18*POINTDATA.V.s18^2 + POINTDATA.V.s8*POINTDATA.A.s8*(POINTDATA.P.s8-POINTDATA.Pamb)+ ...
    POINTDATA.V.s18*POINTDATA.A.s18*(POINTDATA.P.s18-POINTDATA.Pamb) - 0.5*POINTDATA.W.s0*PROPDATA.V0^2);
PROPDATA.eta_thermal = (0.5*POINTDATA.W.s8*POINTDATA.V.s8^2 + ...
    0.5*POINTDATA.W.s18*POINTDATA.V.s18^2 + POINTDATA.V.s8*POINTDATA.A.s8*(POINTDATA.P.s8-POINTDATA.Pamb)+ ...
    POINTDATA.V.s18*POINTDATA.A.s18*(POINTDATA.P.s18-POINTDATA.Pamb) - 0.5*POINTDATA.W.s0*PROPDATA.V0^2)/...
    (POINTDATA.W.fuel*MODELDATA.h_pr);
PROPDATA.Wfuel = POINTDATA.W.fuel;    
PROPDATA.efficiency = POINTDATA.poly_eff;
PROPDATA.pi0_2 = MODELDATA.pi.intake;
end


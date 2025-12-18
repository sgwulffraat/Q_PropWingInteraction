%**************************************************************************
% calc_DELTA_pse_CD_S calculates changes in drag coefficient due to
% protuberances, surface imperfections and other extras.
% Based on section F-5.1 : F-5.7 of Torenbeek's Synthesis of Subsonic
% Airplane Design.
% 
% Author:   Maarten Warmenhoven
% Date:     November 2011
%**************************************************************************

function [DELTA_pse_CD_S] = calc_DELTA_pse_CD_S(Psh, Ne_prop,d_n_fan, ...
    Ne_jet, Ne_TR, CD_S_na, CD_S_e_p, CD_S_fu_p, CD_S_w_p, CD0_S)

%**************************************************************************
% F-5 Protuberances, Surface imperfections & extra's
%**************************************************************************

% Landing gear, wheel fairings and blisters, external fuel tanks, wing
% struts and cooling for reciprocating engines are not included.


% F-5.2.b. Cockpit windsheelds for transport aircraft
DELTA_p_CD_S_ws = 0.02 * CD_S_fu_p;


% Turboprop engines, oil cooler drag area.
CD_S_prop_oil = 0.0006*Psh*Ne_prop/100;


% Turbojet engines, extra drag due to nozzle, cooling.
if Ne_jet ~= 0   
    NozzleArea = pi*(d_n_fan/2)^2;
    DELTA_p_CD_S_jet = (0.025*NozzleArea + 0.05) * CD_S_na;
else
    DELTA_p_CD_S_jet = 0; 
end

% Turbofan engines, extra drag due to thrust reversers. 
if Ne_TR ~=0
    DELTA_p_CDS_TR = 0.03 * CD_S_na; % 3-5 percent of a nacelle
else
    DELTA_p_CDS_TR = 0;
end

% Penalties for excrescences, surface imperfections and extra's. See
% section F-5.7 
DELTA_p_CD_S_sys = 0.06 * CD_S_w_p...          % Wing
                 + 0.07 * CD_S_fu_p...         % Fuselage
                 + 0.15 * CD_S_e_p...          % Engines
                 + 0.03 * CD0_S;               % Systems

             
% Total change in drag area due to protuberances, surface imperfections &
% extra's
DELTA_pse_CD_S = DELTA_p_CD_S_ws + CD_S_prop_oil+ DELTA_p_CD_S_jet + ...
    DELTA_p_CDS_TR + DELTA_p_CD_S_sys;


% Saving the changes in drag coefficient due to portuberances, surface
% imperfactions and other extra's into txt-file.
% fid = fopen([foldername,'/DELTA_pse_CD_S.txt'],'wt');
% fprintf(fid, '%d\n', DELTA_pse_CD_S);
% fclose(fid);


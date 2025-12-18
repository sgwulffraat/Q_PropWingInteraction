%**************************************************************************
% calc_CD_S_n_jet calculates drag area of one turbofan or turbojet engine.
% It also outputs the drag area of one nacelle.
% Based on section F-3.5 of Torenbeek's Synthesis of Subsonic Airplane
% Design.

% Author:   Maarten Warmenhoven
% Date:     November 2011
%**************************************************************************

function [CD_S_n_jet, CD_S_n_na] = calc_CD_S_n_fan(l_py, h_py, t_py,...
    LAMBDA_py, l_n_plug, d_n_plug, x_cr, l_n_fan, d_n_fan, Re_C,...
    l_n_gg, d_n_gg, M, V_gg, T_gg)


% The wetted area of the fan cowl.
S_n_wet_fan = l_n_fan*pi*d_n_fan;

% Transition reynolds number
ReTr = Re_C*x_cr;

% Drag area for the fan cowl.
if l_n_fan ~= 0;
    
    % Fan Reynolds number
    Re_fan = Re_C*l_n_fan;

    % The skin friction coefficient of the Fan.
    CF_fan = skinFriction(l_n_fan,Re_fan,ReTr);
    
    % F-58, Drag area of the fan cowling.
    CD_S_n_fan = 1.25*CF_fan*S_n_wet_fan;
else
    CD_S_n_fan = 0;
end


% The exposed wetted area of the gas generator.
S_n_wet_gg    = l_n_gg*pi*d_n_gg;


% Drag area for the gas generator.
if l_n_gg ~= 0
    
    % Gas generator cowling Reynolds number
    Re_gg = Re_C*l_n_gg;

    % The skin friction coefficient of the gas generator cowling.
    CF_gg = skinFriction(l_n_gg,Re_gg,ReTr);
    
    % Mach number of the fan exhaust flow
    M_fan     = V_fan/a;

    % Load the data from figure F-17
    CD_beta_p_data = load('Read_data/CD_beta_p_data');
    
    % Interpolate the graphs from figure F-17 for the specific aircraft
    % data.
    CD_beta_p = interp2(CD_beta_p_data(:,:,1),CD_beta_p_data(:,:,2),...
        CD_beta_p_data(:,:,3),9,1.7,'spline');
    
    % F-59, Gas generator cowling drag area.
    CD_S_n_gg = CF_gg*(M_fan/M)^(11/6) ...
        *((1+0.116*M^2)/(1+0.116*M_fan^2))^(2/3)*S_n_wet_gg ...
        +CD_beta_p*pi*d_n_gg^2/4;
    
else
    CD_S_n_gg = 0;
end



% For the exhaust plug:
if l_n_plug ~= 0;
    % The radius of the plug.
    r_n_plug     = d_n_plug/2;
    
    % The wetted area of the plug.
    S_n_wet_plug = l_n_plug*pi*r_n_plug*sqrt(r_n_plug^2+l_n_plug^2);
    
    
    % Plug Reynolds number
    Re_plug = Re_C*l_n_plug;
   
    % The skin friction coefficient of the plug
    CF_plug = skinFriction(l_n_plug,Re_plug,ReTr);
    

    % Specific heat ratio gas generator exhaust flow
    Kappa = 1.33;
    
    % Speed of sound in the gas generator exhaust flow
    a_gg = sqrt(Kappa*R*T_gg);
    
    % Mach number in the gas generator exhaust flow
    M_gg = V_gg/a_gg;

    % F-60, Scrubbing drag of the plug
    CD_S_n_plug = CF_plug*S_n_wet_plug*(M_gg/M)^(11/6) ...
        * ((1+0.116*M^2)/(1+0.116*M_gg^2))^(2/3);
else
    % Scrubbing drag of the plug if it lies within the fan cowling. In this
    % case it is issumed that the drag is already accounted for in the net
    % thrust of the engine.
    CD_S_n_plug = 0;
end



% Wetted area of the pylon
S_wet_py    = 2*l_py*h_py;


if l_py ~= 0;

    % Pylon Reynolds number
    Re_py = Re_C*l_py;
   
    % The skin friction coefficient of the pylon.
    CF_py = skinFriction(l_py,Re_py,ReTr);
    
    % The thickness to chord ratio
    toc_py  = t_py/l_py;

    % F-61, Pylon drag area
    CD_S_py = CF_py*S_wet_py*(1+2.75*toc_py*cos(LAMBDA_py)^2);
    
else
    CD_S_py = 0;
end


% Total isolated nacelle drag area.
CD_S_n_na = CD_S_n_fan + CD_S_n_gg + CD_S_n_plug;


% Total turbojet or turbofan drag area
CD_S_n_jet = CD_S_n_fan + CD_S_n_gg + CD_S_n_plug + CD_S_py;

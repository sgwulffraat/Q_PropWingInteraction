%**************************************************************************
% calc_CD_S_n_prop calculates drag area of one prop (piston or turboprop)
% engine.
% Based on section F-3.5 of Torenbeek's Synthesis of Subsonic Airplane
% Design.

% Author:   Maarten Warmenhoven
% Date:     November 2011
%**************************************************************************

function [CD_S_n_prop] = calc_CD_S_n_prop(Re_C, x_cr,...
    l_n_eff_prop, d_n_eff_prop)

% Nacelle Reynolds number
Re_n = Re_C*l_n_eff_prop;
ReTr = Re_C*x_cr;

% The skin friction coefficient of the Nacelle.
CF_n = skinFriction(l_n_eff_prop,Re_n,ReTr);

% Effective slenderness ratio of the nacelle of the prop engine.
lambda_n_eff_prop = l_n_eff_prop/d_n_eff_prop;

% Wetted area of the nacelle of the prop engine.
S_n_wet_prop      = l_n_eff_prop*pi*d_n_eff_prop;


% Drag area per nacelle for prop engine.
CD_S_n_prop       = CF_n*S_n_wet_prop...
    *(1+2.2/lambda_n_eff_prop^1.5+3.8/lambda_n_eff_prop^3);
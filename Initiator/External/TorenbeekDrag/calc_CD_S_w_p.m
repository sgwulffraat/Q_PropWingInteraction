%**************************************************************************
% calc_CD_S_w_p calculates the three-dimensional profile drag area of a
% wing.
% Based on section F-3.2 : F-3.3 of Torenbeek's Synthesis of Subsonic
% Airplane Design. Also outputs the two-dimensional and three-dimensional
% drag coefficient of the wing.
% Also based on section 15.2 of Fundamentals of Aerodynamics 2nd edition,
% by John D. Anderson Jr

% Author:   Maarten Warmenhoven
% Date:     November 2011
%**************************************************************************

function [CD_S_w_p,cdp,CDp] = calc_CD_S_w_p(CL,c_mac, Re_C, ReTr,...
    toc_w, LAMBDA_w_mid, cl_max, cli, S_w_net, S_w)

%**************************************************************************
% F-3.2 Wing Sections (profile drag)
%**************************************************************************

% Wing Reynolds number
Re_w = Re_C*c_mac;

% The skin friction coefficient of the wing.
CF_w = skinFriction(c_mac,Re_w,ReTr);


% F-30, Thickness correction factor.
phi_w = 2.7*(toc_w)+100*(toc_w)^4;


% F-29, Profile drag coefficient.
cdp_min = 2*CF_w*(1+phi_w);


% F-32, Extrapolated profile drag increment at stalling angle of attack.
if Re_w <= 10^7
    DELTA_l_cdp_ref = 67*cl_max/(log10(Re_w)^4.5)-0.0046*(1+2.75*toc_w);
else
    DELTA_l_cdp_ref = 0.01*cl_max - 0.0046*(1+2.75*toc_w);
end


% Diederich's sweep function (p500 : p501, Torenbeek)
f = 0.75; % Slope of figure F-7


% F-33, Lift correction to profile drag.
DELTA_l_cdp = f*DELTA_l_cdp_ref*((CL-cli)/(cl_max-cli)).^2;


% F-28, Airfoil section profile drag coefficient.
cdp = cdp_min + DELTA_l_cdp;



%**************************************************************************
% F-3.2 Wing Sections (profile drag)
%**************************************************************************

% F-35, Profile drag coefficient, corrected for sweepback.
cdp_min = 2*CF_w*(1+phi_w*(cos(LAMBDA_w_mid))^2);


% F-36, Three-dimensional profile drag coefficient.
CDp = cdp_min*S_w_net/S_w +DELTA_l_cdp; %in 3D


% Create wing drag area due to profile drag.
CD_S_w_p = CDp*S_w;


% Saving the profile drag of the wing into txt-file.
% fid = fopen([foldername,'/CD_S_w_p.txt'],'wt');
% fprintf(fid,'%d\n',CD_S_w_p);
% fclose(fid);

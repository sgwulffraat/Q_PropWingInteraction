%**************************************************************************
% calc_CD_S_ht_p calculates the profile drag of the horizontal tailplane.
% Based on section F-3.6 of Torenbeek's Synthesis of Subsonic
% Airplane Design.

% Author:   Maarten Warmenhoven
% Date:     November 2011
%**************************************************************************

function [CD_S_ht_p] = calc_CD_S_ht_p(c_ht, Re_C, ReTr, LAMBDA_ht,...
    Cm_ac, CL, x_cg, x_ac, c_mac, S_ht, l_ht, S_w, A_ht, toc_ht)

%**************************************************************************
% F-3.6 Tailplane profile drag
%**************************************************************************

% Horizontal tail Reynolds number
Re_ht = Re_C*c_ht;

% The skin friction coefficient of the horizontal tail.
CF_ht = skinFriction(c_ht,Re_ht,ReTr);


% F-63, Used for basic profile drag of the horizontal tailplane
CD_S_ht_basic = 2*CF_ht*S_ht*(1+2.75*toc_ht*cos(LAMBDA_ht)^2);


% The lift coefficient of the horizontal tailplane.
CL_ht = (Cm_ac+CL*(x_cg-x_ac)/c_mac)/(S_ht*l_ht/(S_w*c_mac)); 


% F-64, Increment in profile drag of the horizontal tailplane, related to
% the lift coefficient.
DELTA_l_CD_S_ht = 0.33*CL_ht.^2/(cos(LAMBDA_ht)^2*pi*A_ht)*S_ht;


% F-62, Profile drag area of the horizontal tailplane.
CD_S_ht_p  = CD_S_ht_basic + DELTA_l_CD_S_ht;


% Saving the profile drag of the horizontal tailplane into a txt file.
% fid = fopen([foldername,'/CD_S_ht_p.txt'],'wt');
% fprintf(fid,'%d\n',CD_S_ht_p);
% fclose(fid);

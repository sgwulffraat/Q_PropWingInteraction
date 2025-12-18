%**************************************************************************
% calc_DELTA_i_wf_CD_S_p calculates change in profile drag area due to
% viscous interference between the wing and the fuselage
% Based on section F-4.2 b. of Torenbeek's Synthesis of Subsonic Airplane
% Design.
% 
% Author:   Maarten Warmenhoven Date:     November 2011
%**************************************************************************

function [DELTA_i_wf_CD_S_p] = calc_DELTA_i_wf_CD_S_p(A_w, beta_f,...
    CD_S_fu_p, CD_S_fu_vo, CL0, CL_alpha, DELTA_ab_CD_S, c_mac, CL,...
    d_f_hor, x_w, c_w_root, Re_C, ReTr, w_low, w_high, t_w_root, LAMBDA_w)

% Incidence angle of the fuselage.
alpha_f = (CL-CL0)/CL_alpha;

% Distance between te front of the fuselage and the leading edge of the
% root of the wing.
l_fwb  = x_w + c_w_root/2;

% Calculate the Reynolds numbers
Re_w = Re_C*c_mac;
Re_f = Re_C*l_fwb;

% Friction coefficient of the wing.
CF_w = skinFriction(c_mac,Re_w,ReTr);
% Friction coefficient of the fuselage in front of the wing.
CF_fwb = skinFriction(l_fwb,Re_f,ReTr);


% Total circumferential length for both wing halves on the wing/fuselage
% intersection line at which the boundary layers interact
C_ci   = 4.5*c_w_root; 


% F-66, Increase in profile drag area due to thickening of the boundary
% layer near the wing-fuselage intersection.
DELTA_i_wf_F66_CD_S_p_vi = 1.5*CF_w*t_w_root*C_ci*cos(LAMBDA_w)^2;

% F-67, change in profile drag area of the fuselage section due to
% increased velocities near the wing.
DELTA_i_wf_F67_CD_S_p = (w_low*0.88 - w_high*0.81)*CF_fwb*CL*c_w_root ...
    *d_f_hor;


% Doing the trick explained just below equation F-53 in the book, in order
% to obtain variable D2
[min_difference, array_position] = min(abs((CD_S_fu_p+CD_S_fu_vo)-min(CD_S_fu_p+CD_S_fu_vo)));
D2 = polyfit( (alpha_f-alpha_f(array_position)).^2, DELTA_ab_CD_S, 1);


% F-69, change in profile drag area of the fuselage section due to
% crossflow effects resulting from upwash/downwash near the wing.
DELTA_i_wf_F69_CD_S_p = (2*beta_f*cos(LAMBDA_w)/A_w)*D2(1) ...
    *CL/CL_alpha;

% Summin the three components of the change in profile drag area due to
% interference between the main wing and the fuselage.
DELTA_i_wf_CD_S_p = DELTA_i_wf_F66_CD_S_p_vi + DELTA_i_wf_F67_CD_S_p +...
    DELTA_i_wf_F69_CD_S_p;


% Saving the cahnge in profile drag due to interference between the main
% wing and the fuselage into a txt file.
% fid = fopen([foldername,'/DELTA_i_wf_CD_S_p.txt'],'wt');
% fprintf(fid,'%d\n',DELTA_i_wf_CD_S_p);
% fclose(fid);
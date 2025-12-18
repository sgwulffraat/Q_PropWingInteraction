%**************************************************************************
% calc_DELTA_i_wf_CD_S_vo calculates change in vortex drag area due to
% fuselage - wing interference
% Based on section F-4.2 a. of Torenbeek's Synthesis of Subsonic Airplane
% Design.

% Author:   Maarten Warmenhoven
% Date:     November 2011
%**************************************************************************

function [DELTA_i_wf_CD_S_vo] = calc_DELTA_i_wf_CD_S_vo(d_f_eff, b_w,...
    S_w, lambda_w, CL0, A_w, foldername)


% Ratio of fuselage diameter over wing span.
eta_f  = d_f_eff/b_w;


% F-65, change in vortex drag area due to fuselage - wing interference
DELTA_i_wf_CD_S_vo = S_w*0.55*eta_f/(1+lambda_w)*(2-pi*eta_f)*...
    CL0^2/(pi*A_w);


% Saving the change in vortex drag area due to fuselage - wing interference
% into txt-file.
% fid = fopen([foldername,'/DELTA_i_wf_CD_S_vo.txt'],'wt');
% fprintf(fid,'%d\n',DELTA_i_wf_CD_S_vo);
% fclose(fid);
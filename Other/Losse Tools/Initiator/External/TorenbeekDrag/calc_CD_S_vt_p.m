%**************************************************************************
% calc_CD_S_vt_p calculates the profile drag area of the vertical tailplane
% Based on section F-3.6 of Torenbeek's Synthesis of Subsonic Airplane
% Design.

% Author:   Maarten Warmenhoven
% Date:     November 2011
%**************************************************************************

function [CD_S_vt_p] = calc_CD_S_vt_p(S_vt, Re_C, ReTr, c_vt,...
    LAMBDA_vt, toc_vt)

% Vertical tail Reynolds number
Re_vt = Re_C*c_vt;

% The skin friction coefficient of the vertical tail.
CF_vt = skinFriction(c_vt,Re_vt,ReTr);


% F-63, Basic profile drag of the vertical tailplane.
CD_S_vt_p  = 2*CF_vt*S_vt*(1+2.75*toc_vt*cos(LAMBDA_vt)^2);


% Saving the profile drag of the vertical tailplane into a txt file.
% fid = fopen([foldername,'/CD_S_vt_p.txt'],'wt');
% fprintf(fid,'%d\n',CD_S_vt_p);
% fclose(fid);
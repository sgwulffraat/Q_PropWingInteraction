%**************************************************************************
% calc_CD_S_fu_vo calculates the vortex drag induced by fuselage lift.
% Based on section F-2.4 of Torenbeek's Synthesis of Subsonic Airplane
% Design.

% Author:   Maarten Warmenhoven
% Date:     November 2011
%**************************************************************************

function [CD_S_fu_vo] = calc_CD_S_fu_vo(volume, CL, CL0, CL_alpha)

%**************************************************************************
% F-2.4 Vortex drag induced by fuselage lift (Vortex-induced drag)
%**************************************************************************

% F-25, The incidence angle of the fuselage.
alpha_f      = (CL-CL0)/CL_alpha;    

% F-24, The drag area of a fuselage which is formed as a body of
% revolution.
CD_S_fu_vo = 0.15 * alpha_f.^2 * volume^(2/3);


% Saving the vortex drag induced by fuselage lift into a txt file.
% fid=fopen([foldername,'/CD_S_fu_vo.txt'],'wt');
% fprintf(fid,'%d\n',CD_S_fu_vo);
% fclose(fid);

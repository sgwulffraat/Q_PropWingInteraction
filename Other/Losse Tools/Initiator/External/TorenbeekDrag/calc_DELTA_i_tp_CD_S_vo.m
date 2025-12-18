%**************************************************************************
% calc_DELTA_i_tp_CD_S_vo calculates the change in lift induced vortex drag
% resulting from the fact that the tailplane lies in the downwash of the
% main wing, and thus the lift vector of the tailplane is tilted backwards.
% Based on section F-4.4 of Torenbeek's Synthesis of Subsonic Airplane
% Design.

% Author:   Maarten Warmenhoven
% Date:     November 2011
%**************************************************************************

function DELTA_i_tp_CD_S_vo = calc_DELTA_i_tp_CD_S_vo(CL, CL_ht, S_ht,...
    l_ht, b_w,h_ht, CL_alpha, A_w, lambda_w, foldername)

%**************************************************************************
% F-4.4 Tailplane/airframe interference
%**************************************************************************

% Factors used in equation E-52, visurally represented in figure E-13.
r = 2 * l_ht / b_w;
m = 2 * h_ht / b_w;


% E-52, little bit reshaped. E-52 gives a method to determine the ratio of
% epsilon to alpha, by deviding this with the ratio of CL to alpha, the
% ratio of epsilon to CL remains 
epsilon2CL = 1.75 * CL_alpha / (pi * A_w * (lambda_w * r) ^ 0.25 *...
    (1 + abs(m))) / CL_alpha;


% F-71, Change in lift induced vortex drag resulting from the fact that the
% tailplane lies in the downwash of the main wing, and thus the lift vector
% of the tailplane is tilted backwards.
DELTA_i_tp_CD_S_vo = CL_ht .* CL .* (epsilon2CL - (2 / (pi * A_w))) * S_ht;


% Saving the change in lift induced vortex drag into txt-file.
% fid = fopen([foldername,'/DELTA_i_tp_CD_S_vo.txt'],'wt');
% fprintf(fid,'%d\n',DELTA_i_tp_CD_S_vo);
% fclose(fid);
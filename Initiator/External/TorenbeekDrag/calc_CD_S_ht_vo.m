%**************************************************************************
% calc_CD_S_ht_vo calculates the drag area resulting from the lift on the
% horizontal tailplane.
% Based on section F-2.1 : F-2.2 of Torenbeek's Synthesis of Subsonic
% Airplane Design.
%
% Author:   Maarten Warmenhoven
% Date:     November 2011
%**************************************************************************

function [CD_S_ht_vo CL_ht] = calc_CD_S_ht_vo(CL, Cm_ac, x_cg, x_ac, ...
    c_mac, S_ht, l_ht, A_ht, S_w)

%**************************************************************************
% F-2.6 Horizontal tailplane contribution (Vortex-induced drag)
%**************************************************************************

% (E-44), Lift of the horizontal tailplane
CL_ht = (Cm_ac + CL * (x_cg - x_ac) / c_mac) / ...
    (S_ht * l_ht / (S_w * c_mac));


% (F-26), Vortex induced drag for an isolated untwisted horizontal
% tailplane.
CD_S_ht_vo = 1.02 * (CL_ht .^2 * S_ht) / (pi * A_ht);


% Saving the drag resulting from the lift on the horizontal tailplane
% into txt-file.
% fid = fopen([foldername, '/CD_S_ht_vo.txt'], 'wt');
% fprintf(fid, '%d\n', CD_S_ht_vo);
% fclose(fid);



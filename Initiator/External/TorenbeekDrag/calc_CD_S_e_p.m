%**************************************************************************
% calc_CD_S_e calculates total drag area of the engines. If the aircraft is
% equiped with turbojets or turbofans, it also outputs the drag area of the
% nacelles of turbojet or turbofan engines. If equiped with props, the
% latter one will thus be zero by definition.
% Based on section F-3.5 of Torenbeek's Synthesis of Subsonic Airplane
% Design.

% Author:   Maarten Warmenhoven
% Date:     November 2011
%**************************************************************************

function [CD_S_e_p, CD_S_na] = calc_CD_S_e_p(Ne_prop, Ne_jet,Ne_fan,l_n_eff_prop,...
    d_n_eff_prop, l_py,h_py, t_py,LAMBDA_py, l_n_plug, d_n_plug, x_cr,...
    l_n_fan, d_n_fan, Re_C, l_n_gg, d_n_gg, M, V_gg, T_gg)


% For prop engines
if Ne_prop ~= 0;
    [CD_S_n_prop] = calc_CD_S_n_prop(Re_C, x_cr, l_n_eff_prop, d_n_eff_prop);
else
    CD_S_n_prop = 0;
end


% For turbofan engines
if Ne_jet+Ne_fan ~= 0
    [CD_S_n_jet, CD_S_n_na] = calc_CD_S_n_fan(l_py, h_py, t_py,...
        LAMBDA_py, l_n_plug, d_n_plug, x_cr, l_n_fan, d_n_fan, Re_C,...
        l_n_gg, d_n_gg, M, V_gg, T_gg);
    
    % Total drag area for the nacelles.
    CD_S_na = (Ne_jet+Ne_fan)*CD_S_n_na;
else
    CD_S_n_jet = 0;
end


% Total drag area for the complete engines.
CD_S_e_p = Ne_prop*CD_S_n_prop + (Ne_jet+Ne_fan)*CD_S_n_jet;

end


% Saving the profile drag of the engines into a txt-file.
% fid = fopen([foldername,'/CD_S_e_p.txt'],'wt');
% fprintf(fid,'%d\n',CD_S_e_p);
% fclose(fid);

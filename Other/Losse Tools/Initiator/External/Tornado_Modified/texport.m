function [op]=config(JID,fname)

settings=config('startup');
cd(settings.odir)
load(strcat(JID,'-Cx'))

fid=fopen(strcat(fname,'.txt'),'w');

fprintf(fid,'%%Tornado exported result data. \n');
fprintf(fid,strcat(strcat('%%Date: ', date), '\n'));
fprintf(fid,strcat(strcat('%%JID: ', JID), '\n'));
fprintf(fid,'%%--------------------------------------------- \n');
fprintf(fid,'%%Solution condition: \n');
fprintf(fid,'\n');

fprintf(fid,'%4f', results.dwcond);
fprintf(fid,('\t    %% Solver numerical condition. \n'));

fprintf(fid,'\n');
fprintf(fid,'%%--------------------------------------------- \n');
fprintf(fid,'%%State: \n');
fprintf(fid,'\n');


fprintf(fid,'%4f', state.AS);
fprintf(fid,('\t    %% Airspeed \n'));
fprintf(fid,'%4f', state.alpha);
fprintf(fid,('\t    %% Angle of attack, [rad] \n'));
fprintf(fid,'%4f', state.betha);
fprintf(fid,('\t    %% Angle of sideslip, [rad] \n'));

fprintf(fid,'\n');

fprintf(fid,'%6f', state.P);
fprintf(fid,('\t    %% Roll rate, [rad/s] \n'));
fprintf(fid,'%6f', state.Q);
fprintf(fid,('\t    %% Pitch rate, [rad/s] \n'));
fprintf(fid,'%6f', state.R);
fprintf(fid,('\t    %% Yaw rate, [rad/s] \n'));

fprintf(fid,'\n')  ;

fprintf(fid,'%6f', state.rho);
fprintf(fid,('\t    %% Air density, [kg/m^3] \n'));
fprintf(fid,'%6f', state.ALT);
fprintf(fid,('\t    %% Altitude, [m] \n'));
fprintf(fid,'%6f', state.pgcorr);
fprintf(fid,('\t    %% Pradtl-Glauert correction enabled, [1/0] \n'));
fprintf(fid,'\n') ;


fprintf(fid,'%%--------------------------------------------- \n');
fprintf(fid,'%%Reference units: \n');
fprintf(fid,'\n');

fprintf(fid,'%6f', ref.S_ref);
fprintf(fid,('\t    %% Reference area, [m^2] \n'));
fprintf(fid,'%6f', ref.C_mac);
fprintf(fid,('\t    %% Mean Aero Chord, [m] \n'));
fprintf(fid,'%6f', ref.b_ref);
fprintf(fid,('\t    %% Reference span, [m] \n'));
fprintf(fid,'\n');


    



fprintf(fid,'%%--------------------------------------------- \n');
fprintf(fid,'%%Coefficients: \n');
fprintf(fid,'\n');


fprintf(fid,'%6f', results.CL);
fprintf(fid,('\t    %% CL \n'));
fprintf(fid,'%6f', results.CD);
fprintf(fid,('\t    %% CD \n'));
fprintf(fid,'%6f', results.CY);
fprintf(fid,('\t    %% CY \n'));

fprintf(fid,'\n');

fprintf(fid,'%6f', results.Cl);
fprintf(fid,('\t    %% Cl \n'));
fprintf(fid,'%6f', results.Cm);
fprintf(fid,('\t    %% Cm \n'));
fprintf(fid,'%6f', results.Cn);
fprintf(fid,('\t    %% Cn \n'));

fprintf(fid,'\n');

fprintf(fid,'%6f', results.CX);
fprintf(fid,('\t    %% CX \n'));
fprintf(fid,'%6f', results.CY);
fprintf(fid,('\t    %% CY \n'));
fprintf(fid,'%6f', results.CZ);
fprintf(fid,('\t    %% CZ \n'));
fprintf(fid,'\n');

fprintf(fid,'%%--------------------------------------------- \n');
fprintf(fid,'%%Alpha derivatives: \n');
fprintf(fid,'\n');

fprintf(fid,'%6f', results.CL_a);
fprintf(fid,('\t    %% CL_a \n'));
fprintf(fid,'%6f', results.CD_a);
fprintf(fid,('\t    %% CD_a \n'));
fprintf(fid,'%6f', results.CY_a);
fprintf(fid,('\t    %% CY_a \n'));

fprintf(fid,'\n');

fprintf(fid,'%6f', results.Cl_a);
fprintf(fid,('\t    %% Cl_a \n'));
fprintf(fid,'%6f', results.Cm_a);
fprintf(fid,('\t    %% Cm_a \n'));
fprintf(fid,'%6f', results.Cn_a);
fprintf(fid,('\t    %% Cn_a \n'));

fprintf(fid,'\n');

fprintf(fid,'%%--------------------------------------------- \n');
fprintf(fid,'%%Beta derivatives: \n');
fprintf(fid,'\n');

fprintf(fid,'%6f', results.CL_b);
fprintf(fid,('\t    %% CL_b \n'));
fprintf(fid,'%6f', results.CD_b);
fprintf(fid,('\t    %% CD_b \n'));
fprintf(fid,'%6f', results.CY_b);
fprintf(fid,('\t    %% CY_b \n'));

fprintf(fid,'\n');

fprintf(fid,'%6f', results.Cl_b);
fprintf(fid,('\t    %% Cl_b \n'));
fprintf(fid,'%6f', results.Cm_b);
fprintf(fid,('\t    %% Cm_b \n'));
fprintf(fid,'%6f', results.Cn_b);
fprintf(fid,('\t    %% Cn_b \n'));

fprintf(fid,'\n');

fprintf(fid,'%%--------------------------------------------- \n');
fprintf(fid,'%%Roll rate derivatives: \n');
fprintf(fid,'\n');

fprintf(fid,'%6f', results.CL_P);
fprintf(fid,('\t    %% CL_P \n'));
fprintf(fid,'%6f', results.CD_P);
fprintf(fid,('\t    %% CD_P \n'));
fprintf(fid,'%6f', results.CY_P);
fprintf(fid,('\t    %% CY_P \n'));

fprintf(fid,'\n');

fprintf(fid,'%6f', results.Cl_P);
fprintf(fid,('\t    %% Cl_P \n'));
fprintf(fid,'%6f', results.Cm_P);
fprintf(fid,('\t    %% Cm_P \n'));
fprintf(fid,'%6f', results.Cn_P);
fprintf(fid,('\t    %% Cn_P \n'));

fprintf(fid,'\n');

fprintf(fid,'%%--------------------------------------------- \n');
fprintf(fid,'%%Pitch rate derivatives: \n');
fprintf(fid,'\n');

fprintf(fid,'%6f', results.CL_P);
fprintf(fid,('\t    %% CL_P \n'));
fprintf(fid,'%6f', results.CD_P);
fprintf(fid,('\t    %% CD_P \n'));
fprintf(fid,'%6f', results.CY_P);
fprintf(fid,('\t    %% CY_P \n'));

fprintf(fid,'\n');

fprintf(fid,'%6f', results.Cl_P);
fprintf(fid,('\t    %% Cl_P \n'));
fprintf(fid,'%6f', results.Cm_P);
fprintf(fid,('\t    %% Cm_P \n'));
fprintf(fid,'%6f', results.Cn_P);
fprintf(fid,('\t    %% Cn_P \n'));

fprintf(fid,'\n');

fprintf(fid,'%%--------------------------------------------- \n');
fprintf(fid,'%%Yaw rate derivatives: \n');
fprintf(fid,'\n');

fprintf(fid,'%6f', results.CL_R);
fprintf(fid,('\t    %% CL_R \n'));
fprintf(fid,'%6f', results.CD_R);
fprintf(fid,('\t    %% CD_R \n'));
fprintf(fid,'%6f', results.CY_R);
fprintf(fid,('\t    %% CY_R \n'));

fprintf(fid,'\n');

fprintf(fid,'%6f', results.Cl_R);
fprintf(fid,('\t    %% Cl_R \n'));
fprintf(fid,'%6f', results.Cm_R);
fprintf(fid,('\t    %% Cm_R \n'));
fprintf(fid,'%6f', results.Cn_R);
fprintf(fid,('\t    %% Cn_R \n'));

fprintf(fid,'\n');

fprintf(fid,'%%--------------------------------------------- \n');
fprintf(fid,'%%Control surface deflection derivatives: \n');
fprintf(fid,'%%CS   #1     #2     #3     ... \n');


fprintf(fid,'\n');

fprintf(fid,'%6f \t', results.CL_d);
fprintf(fid,('\t    %% CL_d \n'));
fprintf(fid,'%6f \t', results.CD_d);
fprintf(fid,('\t    %% CD_d \n'));
fprintf(fid,'%6f \t', results.CY_d);
fprintf(fid,('\t    %% CY_d \n'));

fprintf(fid,'\n');

fprintf(fid,'%6f \t', results.Cl_d);
fprintf(fid,('\t    %% Cl_d \n'));
fprintf(fid,'%6f \t', results.Cm_d);
fprintf(fid,('\t    %% Cm_d \n'));
fprintf(fid,'%6f \t', results.Cn_d);
fprintf(fid,('\t    %% Cn_d \n'));



fprintf(fid,'%%--------------------------------------------- \n');
fprintf(fid,'%%Spanload: \n');
fprintf(fid,'%%Station 1 2 3 4...n \n');

fprintf(fid,'\n');

fprintf(fid,'%6f \t', full(results.ystation));
fprintf(fid,('\t    %% Span station \n'));
fprintf(fid,'%6f \t', full(results.ForcePerMeter));
fprintf(fid,('\t    %% Force Per Meter [N/m] \n'));
fprintf(fid,'%6f \t', full(results.CL_local));
fprintf(fid,('\t    %% Spanvise local CL [-/m] \n'));
fprintf(fid,'\n');
fprintf(fid,'End of file');
fclose(fid);

disp(' ')
disp(' File written to:')
disp(strcat(strcat(pwd,filesep),strcat(fname,'.txt')));
disp(' ')
op=0;

cd(settings.hdir)









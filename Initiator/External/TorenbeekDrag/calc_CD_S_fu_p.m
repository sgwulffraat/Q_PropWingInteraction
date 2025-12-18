%**************************************************************************
% calc_CD_S_fu_p calculates the profile drag area of an aircraft fuselage.
% Based on section F-3.4 of Torenbeek's Synthesis of Subsonic Airplane
% Design. Also ouputs DELTA_ab_CD_S, the change in fuselage drag area due
% to aft fuselage upsweep and the change in angle of attack of the aicraft.

% Author:   Maarten Warmenhoven
% Date:     November 2011
%**************************************************************************

function [CD_S_fu_p, DELTA_ab_CD_S] = calc_CD_S_fu_p(CL, Re_C, Re_cr,...
    d_f_eff, l_f, l_fC, l_fN, l_fA, Aside, S_f_wet,...
    CL0, CL_alpha, beta_f)

%**************************************************************************
% F.3-4 Fuselage and Tail Booms (profile drag)
%**************************************************************************

% Fuselage Reynolds number
Re_f = Re_C*l_f;

% The skin friction coefficient of the fuselage.
CF_f = skinFriction(l_f,Re_f,Re_cr);


%***************************************
% a) Streamlined fuselage (lA/D_f_eff>2)
    
% F-39, Effective slenderness ratio.
lambda_eff_1 = l_f/d_f_eff;
lambda_eff_2 = (l_fN+l_fA)/d_f_eff +2;
lambda_eff = min([lambda_eff_1 lambda_eff_2]);


% F-41, Fuselage shape factor.
phi_f = 2.2/lambda_eff^1.5 + 3.8/lambda_eff^3;


% F-38, Basic fuselage profile drag of an uncambered, smooth streamlined
% fuselage at zero angle of attack.
CD_S_basic = CF_f*S_f_wet*(1+phi_f);



%**********************************
% b) Blunt/Short afterbody fuselage
 
% F-44, Base drag in the absence of an afterbody.
CD_b_ref        = 0.015*sqrt(d_f_eff/(CF_f*(l_fN+l_fC)));


% F-45, Increment of pressure drag to account for fuselage afterbody.
load('Data/CD_A_CD_b_ref') % Digitised figure F-11
CD_A_CD_b       = interp1(CD_A_CD_b_ref(1,:),CD_A_CD_b_ref(2,:),l_fA/d_f_eff,'linear',0);
DELTA_CD_S_A    = CD_b_ref*CD_A_CD_b*(pi/4)*d_f_eff^2;


% Summing the parts to construct the basic fuselage profile drag of an
% uncambered, smooth streamlined fuselage at zero angle of attack.
CD_S_basic      = CD_S_basic+DELTA_CD_S_A;


%******************************************************
% d) Correction for angle of attack and upsweep effects

% Planform area of section I and II respectively in figure F-13
A1 = Aside * (l_fN+l_fC)/l_f;
A2 = Aside * l_fA/l_f;


% F-25, Incidence angle of the fuselage
alpha_f = (CL-CL0)/CL_alpha;


% F-51, Change in fuselage drag area due to aft fuselage upsweep and the
% change in angle of attack of the aicraft.
DELTA_ab_CD_S = A1*abs(sin(alpha_f).^3) ...
    + A2*abs(sin(alpha_f-beta_f).^3)/cos(beta_f);


% F-37 Total fuselage profile drag area
CD_S_fu_p = CD_S_basic + DELTA_ab_CD_S;


% Saving the profile drag of the fuselage into txt-file.
% fid=fopen([foldername,'/CD_S_fu_p.txt'],'wt');
% fprintf(fid,'%d\n',CD_S_fu_p);
% fclose(fid);

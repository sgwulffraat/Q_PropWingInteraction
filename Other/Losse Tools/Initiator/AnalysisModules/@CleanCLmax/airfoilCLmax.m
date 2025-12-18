function  [Clmax,Cla] = airfoilCLmax(obj,AF,Rc,M)

%AIRFOILCLMAX Calculates the Airfoil Clmax according to the ESDU84026
%method. Its applies for conventional airfoils aswell as supercritical
%airfoils. Also, it considers leading smoothness and roughness elements.

% Note: The results for the supercritical airfoils according to this method
% seemed to be significantly lower than the actuall value.

% Input:
% AFdata: Airfoil coordinate data
% Rc: Reynolds number * 10^-6
% M: Mach number up until 0.5

% Output:
% Clmax: Airfoil Clmax --> corrected for Mach and Reynolds number
% Cla: Airfoil lift curve slope --> corrected for Mach and Reynolds number

% Max Reynolds number in ESDU84026 method is 9 million
if Rc > 9
    Rc = 9;
end

%% Load data from graphs
load('ESDU84026a.mat');                                                    % Loads the ESDU84026 empirical graphs

%% Calculate airfoil geometry parameters
Shared = AF.Shared;
Zu125 = interp1(Shared(:,1),Shared(:,2),0.0125,'linear');
Zu05 =interp1(Shared(:,1),Shared(:,2),0.05);
Zu01 =interp1(Shared(:,1),Shared(:,2),0.01);

[zu_max,idx] = max(Shared(:,2));
xu_max = Shared(idx,1);
tan_tau_u = zu_max/(1-xu_max);

%% Lift curve slope DATCOM method
[Cla] = obj.AirfoilLiftCurveSlope(AF,Rc,M);
%% Lift at zero incidence
% Bi = [ 2.11  1.56  2.41  2.94 2.88 3.13 3.67  4.69  6.72 11.75  21.72 99.85];
Xi = [ 0.025 0.05 0.1 0.2 0.3 0.4 0.5 0.6 0.7 0.8 0.9 0.95 ];
Pj = [ -4.218 -3.129 -4.826 -5.879 -5.760 -6.254 -7.345 -9.381 -13.440 -23.517 -43.430 -199.618 ];

for zz = 1:length(Xi)
    Zupper(zz) = interp1(Shared(:,1),Shared(:,2),Xi(zz));
    Zlower(zz) = interp1(Shared(:,1),Shared(:,3),Xi(zz));
end
Zci = (Zupper + Zlower)/2;

a0 =  sum(Pj .* Zci);                                             % Pankhurst's method to determine the zero lift angle
CL0 = -(deg2rad(a0) * Cla);                                                         % ESDU method
%% delta CL
LE_type = obj.Controller.getSetting('CLmaxLEtype');                        % Gets the leading edge type of the implemented airfoil

switch lower(LE_type)
    case 'smooth'
        
        if  Zu125 < 0.006
            
            dCL = 0.8;
            
        elseif Zu125 <= 0.017 && Rc <  0.7 && Zu125 >= 0.006
            
            Re_data = [0.7 1 1.5 2 3 6 9]; %*10^6
            dCl07 = interp1(Zu_smooth(1,:),dCL_Zu_smooth(1,:),Zu125,'linear');
            dCl1 = interp1(Zu_smooth(2,:),dCL_Zu_smooth(2,:),Zu125,'linear');
            dCl15 = interp1(Zu_smooth(3,:),dCL_Zu_smooth(3,:),Zu125,'linear');
            dCl2 = interp1(Zu_smooth(4,:),dCL_Zu_smooth(4,:),Zu125,'linear');
            dCl3 = interp1(Zu_smooth(5,:),dCL_Zu_smooth(5,:),Zu125,'linear');
            dCl6 = interp1(Zu_smooth(6,:),dCL_Zu_smooth(6,:),Zu125,'linear');
            dCl9 = interp1(Zu_smooth(7,:),dCL_Zu_smooth(7,:),Zu125,'linear');
            dCl_data = [dCl07  dCl1  dCl15  dCl2  dCl3  dCl6  dCl9];
            dCL = interp1(Re_data,dCl_data,Rc,'linear','extrap');
            
        elseif  Zu125 <= 0.017 && Rc >=  0.7 && Zu125 >= 0.006
            dCL = interp2(Zu_smooth,Rc_Zu_smooth,dCL_Zu_smooth,Zu125,Rc,'linear');
            
        elseif Zu125 > 0.017 && Rc < 0.7 && tan_tau_u  >= 0.08 && tan_tau_u  <=0.22
            
            Re_data = [0.7 1 1.5 2 3 6 9]; %*10^6
            dCl07 = interp1(tan_tu_smooth(1,:),dCL_tan_tu_smooth(1,:),tan_tau_u,'linear');
            dCl1 = interp1(tan_tu_smooth(2,:),dCL_tan_tu_smooth(2,:),tan_tau_u,'linear');
            dCl15 = interp1(tan_tu_smooth(3,:),dCL_tan_tu_smooth(3,:),tan_tau_u,'linear');
            dCl2 = interp1(tan_tu_smooth(4,:),dCL_tan_tu_smooth(4,:),tan_tau_u,'linear');
            dCl3 = interp1(tan_tu_smooth(5,:),dCL_tan_tu_smooth(5,:),tan_tau_u,'linear');
            dCl6 = interp1(tan_tu_smooth(6,:),dCL_tan_tu_smooth(6,:),tan_tau_u,'linear');
            dCl9 = interp1(tan_tu_smooth(7,:),dCL_tan_tu_smooth(7,:),tan_tau_u,'linear');
            dCl_data = [dCl07  dCl1  dCl15  dCl2  dCl3  dCl6  dCl9];
            dCL = interp1(Re_data,dCl_data,Rc,'linear','extrap');
            
            
        elseif Zu125 > 0.017 && Rc >= 0.7 && tan_tau_u  >= 0.08 && tan_tau_u  <=0.22
            
            dCL = interp2(tan_tu_smooth,Rc_tan_tu_smooth,dCL_tan_tu_smooth,tan_tau_u,Rc,'linear');
            
            
        elseif  Zu125 > 0.017 && tan_tau_u  > 0.22 && Rc >= 0.7 || Zu125 > 0.017 && tan_tau_u < 0.08 && Rc >= 0.7
            
            Re_data = [0.7 1 1.5 2 3 6 9]; %*10^6
            dCl07 = interp1(tan_tu_smooth(1,:),dCL_tan_tu_smooth(1,:),tan_tau_u ,'linear','extrap');
            dCl1 = interp1(tan_tu_smooth(2,:),dCL_tan_tu_smooth(2,:),tan_tau_u ,'linear','extrap');
            dCl15 = interp1(tan_tu_smooth(3,:),dCL_tan_tu_smooth(3,:),tan_tau_u ,'linear','extrap');
            dCl2 = interp1(tan_tu_smooth(4,:),dCL_tan_tu_smooth(4,:),tan_tau_u ,'linear','extrap');
            dCl3 = interp1(tan_tu_smooth(5,:),dCL_tan_tu_smooth(5,:),tan_tau_u ,'linear','extrap');
            dCl6 = interp1(tan_tu_smooth(6,:),dCL_tan_tu_smooth(6,:),tan_tau_u ,'linear','extrap');
            dCl9 = interp1(tan_tu_smooth(7,:),dCL_tan_tu_smooth(7,:),tan_tau_u ,'linear','extrap');
            dCl_data = [dCl07  dCl1  dCl15  dCl2  dCl3  dCl6  dCl9];
            dCL = interp1(Re_data,dCl_data,Rc,'linear');
            
        elseif  Zu125 > 0.017 && tan_tau_u  > 0.22 && Rc < 0.7 || Zu125 > 0.017 && tan_tau_u < 0.08 && Rc < 0.7
            
            Re_data = [0.7 1 1.5 2 3 6 9]; %*10^6
            dCl07 = interp1(tan_tu_smooth(1,:),dCL_tan_tu_smooth(1,:),tan_tau_u ,'linear','extrap');
            dCl1 = interp1(tan_tu_smooth(2,:),dCL_tan_tu_smooth(2,:),tan_tau_u ,'linear','extrap');
            dCl15 = interp1(tan_tu_smooth(3,:),dCL_tan_tu_smooth(3,:),tan_tau_u ,'linear','extrap');
            dCl2 = interp1(tan_tu_smooth(4,:),dCL_tan_tu_smooth(4,:),tan_tau_u ,'linear','extrap');
            dCl3 = interp1(tan_tu_smooth(5,:),dCL_tan_tu_smooth(5,:),tan_tau_u ,'linear','extrap');
            dCl6 = interp1(tan_tu_smooth(6,:),dCL_tan_tu_smooth(6,:),tan_tau_u ,'linear','extrap');
            dCl9 = interp1(tan_tu_smooth(7,:),dCL_tan_tu_smooth(7,:),tan_tau_u ,'linear','extrap');
            dCl_data = [dCl07  dCl1  dCl15  dCl2  dCl3  dCl6  dCl9];
            dCL = interp1(Re_data,dCl_data,Rc,'linear','extrap');
        end
        
    case 'rough'                                                               %WARNING: IF Zu125 <= 0.017, ONLY DATA CORRESPONDING TO RE = 6e6 IS AVAILABLE
        
        if Zu125 <= 0.017 && Zu125 >= 0.006
            
            
            dCL = interp1(dCL_Zu_rough(:,1),dCL_Zu_rough(:,2),Zu125,'linear');
            
        elseif Zu125 < 0.006
            
            dCL = 0.8;
            
        elseif  Zu125 > 0.017 && Rc < 0.7 && tan_tau_u  >= 0.08 && tan_tau_u  <= 0.22 || Zu125 > 0.017 && Rc > 6 && tan_tau_u  >= 0.08 && tan_tau_u  <= 0.22
            
            Re_data = [0.7 1 1.5 2 3 6]; %*10^6
            dCl07 = interp1(tan_tu_rough(1,:),dCL_tan_tu_rough(1,:),tan_tau_u ,'linear');
            dCl1 = interp1(tan_tu_rough(2,:),dCL_tan_tu_rough(2,:),tan_tau_u ,'linear');
            dCl15 = interp1(tan_tu_rough(3,:),dCL_tan_tu_rough(3,:),tan_tau_u ,'linear');
            dCl2 = interp1(tan_tu_rough(4,:),dCL_tan_tu_rough(4,:),tan_tau_u ,'linear');
            dCl3 = interp1(tan_tu_rough(5,:),dCL_tan_tu_rough(5,:),tan_tau_u ,'linear');
            dCl6 = interp1(tan_tu_rough(6,:),dCL_tan_tu_rough(6,:),tan_tau_u ,'linear');
            dCl_data = [dCl07  dCl1  dCl15  dCl2  dCl3  dCl6];
            dCL = interp1(Re_data,dCl_data,Rc,'linear','extrap');
            
            
        elseif Zu125 > 0.017 && Rc >= 0.7 && Rc <=6 && tan_tau_u  >= 0.08 && tan_tau_u  <= 0.22
            
            dCL = interp2(tan_tu_rough,Rc_tan_tu_rough,dCL_tan_tu_rough,tan_tau_u,Rc,'linear');
            
        elseif Zu125 > 0.017 && tan_tau_u  < 0.08 && Rc < 0.7 || Zu125 > 0.017 && tan_tau_u  > 0.22 && Rc < 0.7
            
            Re_data = [0.7 1 1.5 2 3 6]; %*10^6
            dCl07 = interp1(tan_tu_rough(1,:),dCL_tan_tu_rough(1,:),tan_tau_u ,'linear','extrap');
            dCl1 = interp1(tan_tu_rough(2,:),dCL_tan_tu_rough(2,:),tan_tau_u ,'linear','extrap');
            dCl15 = interp1(tan_tu_rough(3,:),dCL_tan_tu_rough(3,:),tan_tau_u ,'linear','extrap');
            dCl2 = interp1(tan_tu_rough(4,:),dCL_tan_tu_rough(4,:),tan_tau_u ,'linear','extrap');
            dCl3 = interp1(tan_tu_rough(5,:),dCL_tan_tu_rough(5,:),tan_tau_u ,'linear','extrap');
            dCl6 = interp1(tan_tu_rough(6,:),dCL_tan_tu_rough(6,:),tan_tau_u ,'linear','extrap');
            dCl_data = [dCl07  dCl1  dCl15  dCl2  dCl3  dCl6];
            dCL = interp1(Re_data,dCl_data,Rc,'linear','extrap');
            
        elseif Zu125 > 0.017 && tan_tau_u  < 0.08 && Rc > 6 || Zu125 > 0.017 && tan_tau_u  > 0.22 && Rc > 6
            
            Re_data = [0.7 1 1.5 2 3 6]; %*10^6
            dCl07 = interp1(tan_tu_rough(1,:),dCL_tan_tu_rough(1,:),tan_tau_u ,'linear','extrap');
            dCl1 = interp1(tan_tu_rough(2,:),dCL_tan_tu_rough(2,:),tan_tau_u ,'linear','extrap');
            dCl15 = interp1(tan_tu_rough(3,:),dCL_tan_tu_rough(3,:),tan_tau_u ,'linear','extrap');
            dCl2 = interp1(tan_tu_rough(4,:),dCL_tan_tu_rough(4,:),tan_tau_u ,'linear','extrap');
            dCl3 = interp1(tan_tu_rough(5,:),dCL_tan_tu_rough(5,:),tan_tau_u ,'linear','extrap');
            dCl6 = interp1(tan_tu_rough(6,:),dCL_tan_tu_rough(6,:),tan_tau_u ,'linear','extrap');
            dCl_data = [dCl07  dCl1  dCl15  dCl2  dCl3  dCl6];
            dCL = interp1(Re_data,dCl_data,Rc,'linear','extrap');
            
            
        elseif Zu125 > 0.017 && tan_tau_u  < 0.08 && Rc >= 0.7 && Rc <=6 || Zu125 > 0.017 && tan_tau_u  > 0.22 && Rc >= 0.7 && Rc <=6
            
            Re_data = [0.7 1 1.5 2 3 6]; %*10^6
            dCl07 = interp1(tan_tu_rough(1,:),dCL_tan_tu_rough(1,:),tan_tau_u ,'linear','extrap');
            dCl1 = interp1(tan_tu_rough(2,:),dCL_tan_tu_rough(2,:),tan_tau_u ,'linear','extrap');
            dCl15 = interp1(tan_tu_rough(3,:),dCL_tan_tu_rough(3,:),tan_tau_u ,'linear','extrap');
            dCl2 = interp1(tan_tu_rough(4,:),dCL_tan_tu_rough(4,:),tan_tau_u ,'linear','extrap');
            dCl3 = interp1(tan_tu_rough(5,:),dCL_tan_tu_rough(5,:),tan_tau_u ,'linear','extrap');
            dCl6 = interp1(tan_tu_rough(6,:),dCL_tan_tu_rough(6,:),tan_tau_u ,'linear','extrap');
            dCl_data = [dCl07  dCl1  dCl15  dCl2  dCl3  dCl6];
            dCL = interp1(Re_data,dCl_data,Rc,'linear');
            
        end
        
    otherwise
        
        error('Unkown LE type!')
end



%% FM
if M < 0.4
    
    F1 = interp1(M_F1(:,1),M_F1(:,2),M,'linear');
    
else
    F1 = interp1(M_F1(:,1),M_F1(:,2),M,'linear','extrap');
end

if F1 < 0 || isnan(F1) ==1
    F1 = 0;                                                                % avoid interpolation errors
end




if (Zu05-Zu01)>= 0.0064 && (Zu05-Zu01)<= 0.03
    
    F2 = interp1(Z_F2(:,1),Z_F2(:,2),Zu05-Zu01,'linear');
    
else
    
    F2 = interp1(Z_F2(:,1),Z_F2(:,2),Zu05-Zu01,'linear','extrap');
end

if F2 < 0 || isnan(F2) ==1
    F2 = 0;                                                                % avoid interpolation errors
end

FM = 1 - F1 * F2;                                                          % Mach number correction according to ESDU84026
%% FS
RearCamber = interp1(Shared(:,1),Shared(:,4),0.9)/interp1(Shared(:,1),Shared(:,2),0.9);
tb = AF.Upper(end,2) - AF.Lower(end,2); % Initiator airfoils are always closed/not blunt

if RearCamber >= 0.64  &&  tb>= 0.005
    airfoil_type = 'modern';
else
    airfoil_type = 'conventional';
end

switch lower(airfoil_type)
    
    case 'conventional'
        
        FS = 1;                                                            % The supercritical airfoil correction is not applicable to conventional airfoils
        
    case 'modern'
        
        if Rc >= 2 && Rc <9
            FS = interp1(Rc_FS(:,1),Rc_FS(:,2),Rc,'spline');
        elseif Rc > 8.99712
            FS = 1.14;
        else
            FS = interp1(Rc_FS(:,1),Rc_FS(:,2),Rc,'spline','extrap');
        end
        
        if FS < 1 || isnan(FS) ==1
            FS = 1;                           % avoid interpolation errors
        end
    otherwise
        
        error('Unkown airfoil type!')
end
%% CLmax
Clmax = (CL0 + dCL)*FS*FM;                                                 % Emprical relation for Clmax according to ESDU84026
end
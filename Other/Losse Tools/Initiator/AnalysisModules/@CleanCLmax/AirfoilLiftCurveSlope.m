function [Cla] = AirfoilLiftCurveSlope(obj,AF,Rc,M)

% The method is limited to attached flow conditions and must therefore be applied with caution to airfoils with
% maximum thickness exceeding approximately 0.20c, airfoils with trailing-edge angles greater than approxi-
% mately 20 deg and airfoils at high angles of attack.

% However, this coefficient to determine the lift at zero
% angle of attack and in the linear lift range of the wing, hence its still viable.


% Input:
% AFdata: Airfoil coordinates.
% Rc: Local Reynolds number * 10^-6.
% M: Mach number for Prandtle Glauert compressibility correction.

% Output: 
% Cla: 2 dimensional lift curve slopea applicable to linear region of lift
% polar [rad]



load('ESDU84026a.mat');                                                    % Loads the ESDU84026 empirical graphs  

Shared = AF.Shared;
Y90 = interp1(Shared(:,1),Shared(:,4),0.90)*100;
Y99 = interp1(Shared(:,1),Shared(:,4),0.99)*100;
Phi_TE = (2 * atan( ( (Y90/2) - (Y99/2) )/9));                             % Radians
Tan_Phi_Te = ( (Y90/2) - (Y99/2) )/9;

if Tan_Phi_Te >=0 && Tan_Phi_Te <=0.2 && Rc >= 1 && Rc <= 100
    
    
            Cla_corr = interp2(Tan_Phi,Rc_cla,cla_ratio,Tan_Phi_Te,Rc,'linear');
            
elseif Rc < 1 && Tan_Phi_Te >=0 && Tan_Phi_Te <=0.2 || Rc > 100 && Tan_Phi_Te >=0 && Tan_Phi_Te <=0.2
    
        Re_data = [1 10 100];
        Cla_data1 = interp1(Tan_Phi(1,:),cla_ratio(1,:),Tan_Phi_Te,'linear');
        Cla_data10= interp1(Tan_Phi(2,:),cla_ratio(2,:),Tan_Phi_Te,'linear');
        Cla_data100= interp1(Tan_Phi(3,:),cla_ratio(3,:),Tan_Phi_Te,'linear');
        Cla_data = [Cla_data1 Cla_data10 Cla_data100];

    Cla_corr = interp1(Re_data,Cla_data,Rc,'linear','extrap');
    
elseif Rc < 1 && Tan_Phi_Te >0.2  || Rc > 100 && Tan_Phi_Te >0.2 
    
        Re_data = [1 10 100];
        Cla_data1 = interp1(Tan_Phi(1,:),cla_ratio(1,:),Tan_Phi_Te,'linear','extrap');
        Cla_data10= interp1(Tan_Phi(2,:),cla_ratio(2,:),Tan_Phi_Te,'linear','extrap');
        Cla_data100= interp1(Tan_Phi(3,:),cla_ratio(3,:),Tan_Phi_Te,'linear','extrap');
        Cla_data = [Cla_data1 Cla_data10 Cla_data100];

    Cla_corr = interp1(Re_data,Cla_data,Rc,'linear','extrap');
    
elseif Rc >= 1 && Rc <= 100 && Tan_Phi_Te >0.2

        Re_data = [1 10 100];
        Cla_data1 = interp1(Tan_Phi(1,:),cla_ratio(1,:),Tan_Phi_Te,'linear','extrap');
        Cla_data10= interp1(Tan_Phi(2,:),cla_ratio(2,:),Tan_Phi_Te,'linear','extrap');
        Cla_data100= interp1(Tan_Phi(3,:),cla_ratio(3,:),Tan_Phi_Te,'linear','extrap');
        Cla_data = [Cla_data1 Cla_data10 Cla_data100];

    Cla_corr = interp1(Re_data,Cla_data,Rc,'linear');

end

beta =sqrt((1-M^2));                                                       % Prandtle Glauert correction
Cla_theory = 2*pi + 4.7*AF.TcRatio*(1+0.00375 * Phi_TE);                   % per rad 
Cla = (1.075/beta) * Cla_corr * Cla_theory;                                % per rad




 if isnan(Cla) == 1                                                        % avoid interpolation errors
    Cla = 2*pi;
end




end
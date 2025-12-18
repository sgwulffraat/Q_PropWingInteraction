function [Cla] = AirfoilLiftCurveSlope(obj,AFdata,Rc,M)

% The method is limited to attached flow conditions and must therefore be applied with caution to airfoils with
% maximum thickness exceeding approximately 0.20c, airfoils with trailing-edge angles greater than approxi-
% "mately 20 deg and airfoils at high angles of attack.

% However, I only use this coefficient to determine the lift at zero
% angle of attack, hence its still viable.


% Input:
% AFdata: Airfoil coordinates.
% Rc: Local Reynolds number.
% M: Mach number for Prandtle Glauert compressibility correction.

% Output: 
% Cla: 2 dimensional lift curve slopea applicable to linear region of lift polar.



load('ESDU84026a.mat');

xi = size(AFdata);

if mod(xi(1,1),2) == 0
    %number is even
    AFupper = flipud(AFdata(1:(xi(1,1)/2),:));
    AFlower = AFdata(((xi(1,1)/2)+1):end,:);
else
    %number is odd
    AFupper = flipud(AFdata(1:floor((xi(1,1)/2)),:));
    AFlower = AFdata((floor(xi(1,1)/2)+1):end,:);
end


% t_c = Airfoil.calculateThickness(AFdata(:,2));

V = AFdata(:,2);
if mod(length(V),2) == 0
    t_c = max(abs(V(1:end/2) - fliplr(V(end/2+1:end))));
else
    t_c = max(abs(V(1:floor(end/2)) - fliplr(V(ceil(end/2)+1:end))));
end






Y90 = ((interp1(AFupper(:,1),AFupper(:,2),0.9,'linear')) - (interp1(AFlower(:,1),AFlower(:,2),0.9,'linear')))*100;

Y99 = ((interp1(AFupper(:,1),AFupper(:,2),0.99,'linear')) - (interp1(AFlower(:,1),AFlower(:,2),0.99,'linear')))*100;

Phi_TE = (2 * atan( ( (Y90/2) - (Y99/2) )/9))*180/pi;                       % Degrees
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

beta =sqrt((1-M^2));                                                        % Prandtle Glauert correction
Cla_theory = 2*pi + 4.7*t_c*(1+0.00375 * Phi_TE);                           % per rad 
Cla = (1.075/beta) * Cla_corr * Cla_theory;                                  % per rad




 if isnan(Cla) == 1 %|| Cla > 2*pi
    Cla = 2*pi;
end




end
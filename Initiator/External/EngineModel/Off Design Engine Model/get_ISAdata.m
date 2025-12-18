% --------------------------------------------------------------------
% function get_ISAdata(height, delta_temp, choice)
% version 1.2
% purpose: returns atmosphere data
% inputs:   height (in ft)
%           delta_temp (deviation from ISA temperature)
%           choice (determines what will be returned)
% outputs:  pressure, temperature, density, speed of sound etc
% written by: Erwin Kok
% --------------------------------------------------------------------
function [result] = get_ISAdata(height, delta_temp, choice)
version = 'get_ISAdata, v1.2';
height = height * 0.3048;                           %conversion to [m]

%define some atmosphere constants
lambda = -0.0065;                                   %[K/m]
g0 = 9.81;                                          %[m/s^2]
p0 = 101325;                                        %[N/m^2]
T0 = 288.15;                                        %[K]
rho0 = 1.225;                                       %[kg/m^3]
R = 287.05;                                         %[m^2/s^2K]

%calculate stratosphere conditions (11000 m)
ps = p0*(1+lambda*11000/T0)^(-g0/(R*lambda));       %[N/m^2]
Ts = T0 + lambda*11000;                             %[K]
rhos = rho0*(1+lambda*11000/T0)^(-(g0/(R*lambda)+1)); %[kg/m^3]


switch choice
    case 'pressure'
        T_ISA = get_ISAdata(height/0.3048, 0, 'temperature');
        rho_ISA = get_ISAdata(height/0.3048, 0, 'density');
        
        result = R*T_ISA*rho_ISA;
        
    case 'density'
        if (height < 11000)
            result = rho0*(1+lambda*height/T0)^(-(g0/(R*lambda)+1));
        elseif (height < 20000)
            result = rhos*exp(-g0*(height-11000)/(R*Ts));
        else
            result = 0;
        end

        if (delta_temp ~= 0)
            if (height < 11000)
               T = T0 + lambda*height + delta_temp;
            elseif (height < 20000)
                T = T0 + lambda*11000 + delta_temp;
            else
                T = 0;
            end
                result = result/(1+delta_temp/T);
        end

    case 'temperature'
        if (height < 11000)
            result = T0 + lambda*height + delta_temp;
        elseif (height < 20000)
            result = T0 + lambda*11000 + delta_temp;
        else
            result = 0;
        end
                
    case 'gasconstant'
        result = R;
    
    case 'gamma'
        %evaluate temperature
        T_ISA = get_ISAdata(height/0.3048, delta_temp, 'temperature');
        
        %get thermodynamic air properties
        [temp, temp, temp, temp, temp, gamma, temp] = fair(1, 0, T_ISA, 0, 0);
        result = gamma;
        
    case 'cp'
        %evaluate temperature
        T_ISA = get_ISAdata(height/0.3048, delta_temp, 'temperature');
        
        %get thermodynamic air properties
        [temp, temp, temp, cp, temp, temp, temp] = fair(1, 0, T_ISA, 0, 0)
        result = cp;

    case 'speedofsound'
        gamma = get_ISAdata(height, delta_temp, 'gamma');
        
        if (height < 11000)
            result = sqrt(gamma*(T0 + lambda*height + delta_temp)*R);
        elseif (height < 20000)
            result = sqrt(gamma*(Ts + lambda*11000 + delta_temp)*R);
        else
            result = 0;
        end

    case 'g0'
        result = 9.81;
    
    case 'version'
        result = version;
end
return;   



%older versions
% % --------------------------------------------------------------------
% % function [result] = get_ISAdata(height, choice)
% % Version: 1.1
% % Purpose: Returns (ISA) atmosphere data at given height. String 'choice'
% %               determines what will be returned.
% % Input:    height [ft]
% %           choice (string)
% % Output:   pressure [N/m^2]
% %           temperature [K]
% %           density [kg/m^3]
% %           speedofsound [m/s]
% %           gasconstant [J/kg/K]
% %           gamma_c (specific heat ratio, clean air) [-]
% %           gamma_t (specific heat ratio, burner air) [-]
% %           gamma_m (specific heat ratio, mixed = clean and burner air) [-]
% %           cp_c (s.heat.capacity (p), clean air) [J/kg/K]
% %           cp_t (s.heat.capacity (p), burner air) [J/kg/K]
% %           cp_m (s.heat.capacity (p), mixed = clean and burner air) [J/kg/K] 
% % Author: Erwin Kok
% % --------------------------------------------------------------------
% 
% function [result] = get_ISAdata(height, choice)
% height = height * 0.3048;                           %conversion to [m]
% lambda = -0.0065;                                   %[K/m]
% g0 = 9.81;                                          %[m/s^2]
% R = 287.05;                                         %[m^2/s^2K]     
% p0 = 101325;                                        %[N/m^2]
% T0 = 288.15;                                        %[K]
% rho0 = 1.225;                                       %[kg/m^3]
% ps = p0*(1+lambda*11000/T0)^(-g0/(R*lambda));       %[N/m^2]
% Ts = T0 + lambda*11000;                             %[K]
% rhos = rho0*(1+lambda*11000/T0)^(-(g0/(R*lambda)+1)); %[kg/m^3]
% 
% gamma_c = 1.4;
% gamma_t = 1.33;
% gamma_m = 1.38;
% cp_c = 1000;
% cp_t = 1150;
% cp_m = 1050;
% 
% switch choice
%     case 'pressure'
%         if (height < 11000)
%             result = p0*(1+lambda*height/T0)^(-g0/(R*lambda));
%         elseif (height < 20000)
%             result = ps*exp(-g0*(height-11000)/(R*Ts));
%         else
%             result = 0;
%         end
%     case 'density'
%         if (height < 11000)
%             result = rho0*(1+lambda*height/T0)^(-(g0/(R*lambda)+1));
%         elseif (height < 20000)
%             result = rhos*exp(-g0*(height-11000)/(R*Ts));
%         else
%             result = 0;
%         end
%     case 'temperature'
%         if (height < 11000)
%             result = T0 + lambda*height;
%         elseif (height < 20000)
%             result = T0 + lambda*11000;
%         else
%             result = 0;
%         end
%     case 'gasconstant'
%         result = R;
%     case 'gamma_c'
%         result = gamma_c;
%     case 'gamma_t'
%         result = gamma_t;
%     case 'gamma_m'
%         result = gamma_m;
%     case 'cp_c'
%         result = cp_c;
%     case 'cp_t'
%         result = cp_t;
%     case 'cp_m'
%         result = cp_m;
%     case 'speedofsound'
%         if (height < 11000)
%             result = sqrt(gamma_c*(T0 + lambda*height)*R);
%         elseif (height < 20000)
%             result = sqrt(gamma_c*(Ts + lambda*11000)*R);
%         else
%             result = 0;
%         end
% end
% 
% return;   
classdef Atmosphere < handle
    %ATMOSPHERE Model of the International Standard Atmosphere
    % Altitude          [m]
    % Temperature       [K]
    % Pressure          [N/m^2]
    % Density           [kg/m^3]
    % SpeedOfSound      [m/s]
    % DynamicViscosity  [kg/m/s]
    % Gravity           [m/s^2]
    
    properties
        Altitude
    end
    
    properties (Dependent = true)
        Temperature
        Pressure
        Density
        SpeedOfSound
        DynamicViscosity
    end
    
    properties (Constant = true)
        Gravity = 9.80665;
    end
    
    methods
        function obj = Atmosphere(altitude)
            obj.Altitude = altitude;
        end
        
        function T = get.Temperature(obj)
            T = atmosisa(obj.Altitude);
        end
        
        function a = get.SpeedOfSound(obj)
            [~,a] = atmosisa(obj.Altitude);
        end
        
        function P = get.Pressure(obj)
            [~,~,P] = atmosisa(obj.Altitude);
        end
        
        function rho = get.Density(obj)
            [~,~,~,rho] = atmosisa(obj.Altitude);
        end
        
        function mu = get.DynamicViscosity(obj)
            T = obj.Temperature;
            mu = (1.458e-6 * T^(3/2))/(T + 110.4);
        end
    end
    
end



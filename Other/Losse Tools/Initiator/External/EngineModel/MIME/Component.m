classdef Component < handle & matlab.mixin.Copyable
    properties
        name;
        mass;
        length;
        diameter;
        material;
        density;
        cg;
        g=9.81;
        sigma_yield;
        sigma_ult;
        tau_yield;
        E_mod;
    end
    methods
        function obj = Component(name)
            obj.name = name;

        end
        function mymass = getmass(obj)
            mymass=obj.mass;
        end
        function obj = getdensity(obj)
            if ~isempty(obj.material)
                switch obj.material
                    case 'steel'
                        obj.density     = 8050; %find better value, currently sourced as upper value from wiki
                        obj.sigma_yield = 250*10^6; %find better value, currently sourced as lower value (ASTM A36) from wiki
                        obj.sigma_ult   = 400*10^6; %find better value, currently sourced as lower value (ASTM A36) from wiki
                        obj.tau_yield   = 0.5 * obj.sigma_yield; % According to HArtsuijker & Welleman, Engineering Mechanics vol. 2, p414
                        obj.E_mod       = 200*10^9;
                    case 'titanium'
                        obj.density     = 4420; %find better value, currently sourced from wiki Ti-6Al-4V
                        obj.sigma_yield = 830*10^6; %find better value, currently sourced from wiki Ti-6Al-4V
                        obj.sigma_ult   = 900*10^6; %find better value, currently sourced from wiki Ti-6Al-4V
                        obj.tau_yield   = 0.5 * obj.sigma_yield; % According to HArtsuijker & Welleman, Engineering Mechanics vol. 2, p414
                        obj.E_mod       = 105*10^9; %find better value, currently sourced from wiki as lower value of range for Ti Alloys
                    otherwise
                        display(['The properties of the material of object ' obj.name ' (' obj.material ') are not yet defined. \n This should be done in the Component class definition file.'])
                end
            else
                display(['Material of object ' obj.name ' not defined.'])
            end
            
        end
    end
    
end

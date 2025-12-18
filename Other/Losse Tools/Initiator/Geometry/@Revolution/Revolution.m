classdef Revolution < Geometry
    %REVOLUTION revolutes an arbritary shape given in x,z coordinates,
    %around a radius R
    
    properties (Access = private, Constant = true)
        RadiusMethods = {'Outer','Inner','Middle'};
    end
        
    properties (SetObservable, GetObservable)
        Section = Airfoil.empty %       Section object (Airfoil)
        Radius                  % [m]   Radius, according to the RadiusMethod
        RadiusMethod            %       One of the creation methods given above
        RadiusPoint             % [m]   X location where RadiusMethod is measured
    end
    
    properties (SetObservable, GetObservable, Dependent)
        Length
    end
    properties (SetObservable, GetObservable, SetAccess = protected, Dependent)
        Diameter % Maximum diameter (might differ from Outer because of RadiusPoint)
        RevolutionRadius % Practically, this is the position of the airfoil section
        MACLEPosition % Mean Aerodynamic Chord leading edge point
    end

    properties (SetObservable, GetObservable, SetAccess = private)
        Inner
        Middle
        Outer
    end
    
    methods
        function obj = Revolution(controllerHandle,SectionName)
            obj = obj@Geometry(controllerHandle);
            obj.Section = Airfoil(controllerHandle,SectionName);
        end

        function set.RadiusMethod(obj,val)
            if ismember(val,obj.RadiusMethods)
                obj.RadiusMethod = val;
            else
                error('Invalid radius method!');
            end
        end
        
        %% Dependent properties
    
        % Length defines the chord length of the Section
        function set.Length(obj,value)
            obj.Section.Chord = value;
        end
        function length = get.Length(obj)
            length = obj.Section.Chord;
        end
        
        function diameter = get.Diameter(obj)
            diameter = 2*(obj.RevolutionRadius + max(obj.Section.Upper(:,2)));
        end
        function radius = get.RevolutionRadius(obj)
            radius = obj.Radius-obj.getOffset;
        end
        function macLE = get.MACLEPosition(obj)
            macLE = obj.Position;
        end
        
        %% Additional Methods

        function offset = getOffset(obj)
            % Computes difference between airfoil position and obj.Radius
            switch obj.RadiusMethod
                case 'Outer'
                    d = obj.Section.Upper;
                case 'Inner'
                    d = obj.Section.Lower;
                case 'Middle'
                    d = [0 0; 10^3 0];
                otherwise
                    error('Undefined radius method!')
            end
            % Positive offset: radius is larger than airfoil position
            offset = interp1(d(:,1),d(:,2),obj.RadiusPoint);
        end
    
        % Analytical properties of revolute
        [RevProperties] = getRevProperties(obj);       
    
    end
    
    methods (Access = protected)
        generate(obj)
    end
    
    
end


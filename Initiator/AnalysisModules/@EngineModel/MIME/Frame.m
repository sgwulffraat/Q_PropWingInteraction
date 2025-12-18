classdef Frame < Component
    %% Component class to model a frame
    properties
        possible_types = {'SBF' 'SBF-PTO' 'TF' 'IF'}; % Supported frame types: SBF (single-bearing frame), SBF-PTO (SBF with power offtake), TF (Turbine frame) and IF (intermediate/burner frame)
        type;
        station;    % Identifier of flow station at frame location   
        Flow;       % Identifier of flow containing the station
    end
    
    methods
        %% constructor
        function obj = Frame(name, type, Flow, station)
            obj@Component(name);
            obj.type = type;
            obj.Flow = Flow;
            obj.station = station;
        end
        
        function obj = aerocalc(obj, flow_object)
            %% Find frame location station
            i=1;
            isfound = false;
            while i<= length(flow_object.stations) && isfound == false
                if flow_object.stations(i).number == obj.station
                    station_in = flow_object.stations(i);
                    isfound = true;
                else
                    i=i+1;
                end
            end
            
            %% Update frame diameter
            if isfound == true
                dr_in       = station_in.area/(2 * pi() * station_in.r_mean);
                obj.diameter= 2*(station_in.r_mean + 0.5 * dr_in);
            end
             
        end
        
        %% getmass
        function obj = getmass(obj)
            
            if ismember(obj.type, obj.possible_types)
                r_ft = unitsratio('ft','m') * (obj.diameter * 0.5);
                switch obj.type
                    case 'SBF'
                        a=[2.85, 100];
                        b=[13.6, 600];
                        
                    case 'SBF-PTO'
                        a=[2, 200];
                        b=[10, 550];
                        
                    case 'TF'
                        a=[2.2, 240];
                        b=[10, 660];
                        
                    case 'IF'
                        a=[6, 780];
                        b=[15.6, 1040];
                        
                end
                if r_ft^(2) <= a(1)
                    m_lb = (a(2)/a(1))*r_ft^(2); % Source: Onat & Klees 1979, Fig 17
                else
                    m_lb = a(2) + (b(2)-a(2)/(b(1)-a(1)))*(r_ft^(2) - a(1)); % Source: Onat & Klees 1979, Fig 17
                end
                obj.mass = convmass(m_lb,'lbm','kg');
            else
                error(['Invalid frame type for frame ' obj.name '!'])
            end
        end
    end
end
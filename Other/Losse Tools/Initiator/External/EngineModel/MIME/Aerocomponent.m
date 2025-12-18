classdef Aerocomponent < Component
    properties
        Flow;   % Flow number (core Flow = 1, increasing number for more outward flows)
    end
    methods
        function obj = Aerocomponent(name,Flow)
            obj@Component(name);
            obj.Flow = Flow;
            
        end
    end
end
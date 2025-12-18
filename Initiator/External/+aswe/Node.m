classdef Node < I3.SimpleBase
    %FEMNODE Node class
    
    properties
        Id
        Location
    end
    
    methods
        function self = Node(varargin)
            %NODE Construct an instance of this class
            self = self@I3.SimpleBase(varargin{:});
        end
    end
end


classdef SingletonBase < I3.SimpleBase
    %SINGLETONBASE Class for SingletonBase objects
    
    %WIKI classes/SingletonBase
    
    methods (Access = protected)
        function self = SingletonBase(varargin)
            self = self@I3.SimpleBase(varargin{:});
        end
    end
    
    
    methods (Static, Access = protected)
        function [obj, isNew] = getInstance(cls)
            persistent instanceHandles

            isNew = false;
            if ~isstruct(instanceHandles)
                instanceHandles = struct;
            end
            
            name = matlab.lang.makeValidName(cls);
            if ~isfield(instanceHandles, name) ||  ~isvalid(instanceHandles.(name))
               instanceHandles.(name) = eval(cls);
               isNew = true;
            end
            obj = instanceHandles.(name);
        end
    end
end

classdef SimpleBase < matlab.mixin.Copyable
    %SIMPLEBASE Base class for all Initiator classes
    % This class implements the default class constructor method and deep-copy.
    %
    % Methods:
    %  SimpleBase: Constructor method which enables passing property values as
    %  key, value pairs. For example: myObject = Base('MyProp', 42)
    %
    %  copyElement: used by the matlab.mixin.Copyable superclass to enable
    %  the copy method. This class adds deep-copying of objects (so
    %  independent copies are created.
    
    %WIKI:classes/SimpleBase
    
    methods
        function self = SimpleBase(varargin)
            self = I3.SimpleBase.assignProperties(self, varargin);
        end
    end
    
    methods (Access = protected)
        % Override copyElement method to implement deep-copy
        function newCopy = copyElement(self)
            % Make a shallow copy of the current object
            newCopy = copyElement@matlab.mixin.Copyable(self);
            
            % make a deep copy of all properties which are a subclass of
            % Copyable. Dependent properties and non-public properties
            % are not deep-copied.
            metacls = metaclass(self);
            for i = 1:length(metacls.PropertyList)
                prop = metacls.PropertyList(i);
                if ~prop.Dependent && strcmp(prop.GetAccess,'public') && ...
                        strcmp(prop.SetAccess,'public') && ...
                        isa(self.(prop.Name), 'matlab.mixin.Copyable')
                    newCopy.(prop.Name) = copy(self.(prop.Name));
                end
            end
            
        end
        
        function checkProperty(self, props, validatorFunc)
            %CHECKPROPERTY Checks properties with a validator function
            if ~iscell(props)
                props = {props};
            end
            
            for idx = 1:length(props)
                prop = props{idx};
                if isempty(self.(prop)) || ~validatorFunc(self.(prop))
                    error(['Invalid ' prop]);
                end
            end
        end
    end
    
    methods (Static)
        function object = assignProperties(object, argList)
            %ASSIGNPROPERTIES Assign key-value arguments to object properties
            
            % check for even number of arguments
            if mod(numel(argList), 2) ~= 0
                error('Invalid number of arguments.');
            end
            
            for idx = 1:2:numel(argList)
                if ischar(argList{idx})
                    if isprop(object, argList{idx})
                        object.(argList{idx}) = argList{idx+1};
                    else
                        warning(['Unused input "' argList{idx} ...
                            '" for object of type "' class(object) '".']);
                    end
                else
                    error('Invalid property name at index %i.', idx);
                end
            end
        end
    end
    
end

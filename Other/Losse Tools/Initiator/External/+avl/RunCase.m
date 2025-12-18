classdef RunCase < I3.Base & dynamicprops
    
    properties
        Name char = ''
        Number double
    end
    
    properties (SetObservable)
        Alpha     = 0
        Beta      = 0
        RollRate  = 0
        PitchRate = 0
        YawRate   = 0
    end
    
    properties
        CL
        CY
        Cl
        Cm
        Cn
        
        States
        Contraints
    end
    
    methods
        function self = RunCase(varargin)
            self = self@I3.Base(varargin{:});
            
            self.States = containers.Map({'alpha', 'beta', 'pb/2V', 'qc/2V', 'rb/2V',...
                'CL', 'CDo', 'bank', 'elevation', 'heading',...
                'Mach', 'density', 'grav.acc.', 'turn_rad.',...
                'load_fac.', 'X_cg', 'Y_cg', 'Z_cg', 'mass',...
                'Ixx', 'Iyy', 'Izz', 'Ixy', 'Iyz', 'Izx',...
                'visc CL_a', 'visc CL_u', 'visc CM_a', 'visc CM_u'}, ...
                {0, 0, 0, 0, 0,...
                0, 0, 0, 0, 0,...
                0, 1.225, 9.81, 0,...
                0, 0, 0, 0, 1,...
                1, 1, 1, 0, 0, 0,...
                0, 0, 0, 0});
            
            self.Contraints = containers.Map({'Alpha', 'Beta', 'RollRate', 'PitchRate' 'YawRate',...
                'CL', 'CY', 'Cl', 'Cm', 'Cn'},...
                {'alpha', 'beta', 'pb/2V', 'qc/2V', 'rb/2V',...
                'CL', 'CY', 'Cl', 'Cm', 'Cn'});
            
            metacls = metaclass(self);
            for i = 1:length(metacls.PropertyList)
                prop = metacls.PropertyList(i);
                if prop.SetObservable
                    self.addlistener(prop.Name, 'PostSet', @avl.RunCase.propertyAssigned);
                end
            end
            
            self.addlistener('PropertyAdded', @avl.RunCase.propertyAdded);
        end
        
        function str = getString(self)
            % Write variables and constraints
            str = '';
            props = properties(self);
            for i = 1:length(props)
                prop = findprop(self, props{i});
                if prop.SetObservable
                    name = self.Contraints(prop.Name);
                    if isnumeric(self.(prop.Name))
                        constraint = name;
                        value = self.(prop.Name);
                        if isempty(value)
                            value = 0;
                        end
                    else
                        constraint = self.Contraints(self.(prop.Name));
                        value = self.(self.(prop.Name));
                    end
                    
                    str = sprintf('%s %-12s ->  %-12s=   %g\n',...
                        str, name, constraint, value);
                end
            end
            
            % write states
            str = sprintf('%s\n', str);
            
            names = self.States.keys;
            values = self.States.values;
            for i = 1:self.States.Count
                str = sprintf('%s %-10s =   %g\n', str, names{i}, values{i});
            end
        end
    end
    
    methods (Static)
        function caseObj = fromGeometry(geometry)
            caseObj = avl.RunCase();
            controls = geometry.getControls;
            for idx = 1:length(controls)
                p = caseObj.addprop(controls{idx});
                p.NonCopyable = false;
            end
            
            if ~isempty(controls)
                caseObj.Contraints = [caseObj.Contraints; ...
                    containers.Map(controls, controls)];
            end
        end
    end
    
    methods (Static, Access = private)
        function propertyAssigned(~, eventData)
            caseObj = eventData.AffectedObject;
            metaProp = eventData.Source;
            value = caseObj.(metaProp.Name);
            % if not numeric, value is a constraint
            if ~isnumeric(value)
                if ~ismember(value, caseObj.Contraints.keys)
                    error('%s is not a valid constraint.', caseObj.(metaProp.Name));
                end
            else
                cName = caseObj.Contraints(metaProp.Name);
                if ismember(cName, caseObj.States.keys)
                    caseObj.States(cName) = value;
                end
            end
        end
        
        function propertyAdded(theObj, eventData)
            prop = theObj.findprop(eventData.PropertyName);
            prop.SetObservable = true;
            theObj.addlistener(prop.Name, 'PostSet', @avl.RunCase.propertyAssigned);
        end
    end
end

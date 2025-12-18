classdef DisplacementRotation < aswe.BoundaryCondition
    
    properties
        XDisplacement
        YDisplacement
        ZDisplacement
        XRotation
        YRotation
        ZRotation
    end
    
    properties (Constant, Access = protected)
        Types = {'Displacement', 'Rotation'}
    end
    
    methods
        function self = DisplacementRotation(varargin)
            self = self@aswe.BoundaryCondition(varargin{:});
        end
    end
    
    methods (Static)
        function bc = encastre(node)
            props = aswe.DisplacementRotation.getAllDof();
            args = [props; num2cell(zeros(size(props)))];
            if nargin == 1
                args = [args {'OnNode'; node}];
            end
            bc = aswe.DisplacementRotation(args{:});
        end
        
        function bc = pin(node)
            props = aswe.DisplacementRotation.getAllDof(aswe.DisplacementRotation.Types(1));
            args = [props; num2cell(zeros(size(props)))];
            if nargin == 1
                args = [args {'OnNode'; node}];
            end
            bc = aswe.DisplacementRotation(args{:});
        end
        
        function bc = symmetry(varargin)
            
            args = {};
            planeDirs = [];
            symType = 'symmetric';
            allDirs = aswe.BoundaryCondition.Directions;
            
            for idx = 1:length(varargin)
                arg = varargin{idx};
                if isa(arg, 'aswe.Node') || isnumeric(arg)
                    args = {'OnNode'; arg};
                elseif ischar(arg)
                    if ismember(lower(arg), {'symmetric','asymmetric'})
                        symType = lower(arg);
                    else
                        planeDirs = num2cell(upper(arg));
                        if length(planeDirs) ~=2 || any(~ismember(planeDirs, allDirs))
                            error('Invalid symmetry plane, possible values: XY, XZ, YZ');
                        end
                    end
                else
                    error('Syntax: DisplacementRotation.symmetry((optional) node, plane, (optional) type).');
                end
            end
            
            if strcmp(symType, 'symmetric')
                displacementDirs = allDirs(~ismember(allDirs, planeDirs));
                rotationDirs = planeDirs;
            else % assymetric
                displacementDirs = planeDirs;
                rotationDirs = allDirs(~ismember(allDirs, planeDirs));
            end
            props = [strcat(displacementDirs,'Displacement') strcat(rotationDirs,'Rotation')];
            args = [args [props; num2cell(zeros(size(props)))]];
            bc = aswe.DisplacementRotation(args{:});
        end
        
        function props = getAllDof(dTypes)
            if nargin < 1
                dTypes = aswe.DisplacementRotation.Types;
            end
            props = aswe.BoundaryCondition.getAllDof(dTypes);
        end
    end
end

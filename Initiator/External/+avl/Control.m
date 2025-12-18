classdef Control < avl.Input
    
    properties (GetObservable, SetObservable)
        Name char
        Gain double
        XHinge double
        HingeVector double = [0 0 0]
        DuplicateSign double
    end
    
    methods
        function self = Control(varargin)
            self = self@avl.Input(varargin{:});
        end
        
        function str = getString(self)
            str = sprintf(['CONTROL\n',...
                '#Name Gain XHinge Vector SgnDup\n',...
                '%s %g %g %g %g %g %g\n'],...
                self.Name, self.Gain, self.XHinge, self.HingeVector, self.DuplicateSign);
        end
    end
end
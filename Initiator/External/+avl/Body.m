classdef Body < avl.Input
    
    properties (GetObservable, SetObservable)
        Name char
        NBody double       % number of source-line nodes
        BSpace
        
        YDuplicate double
        
        Scale double
        Translate double
        
        File char
        X1 double
        X2 double
    end
    
    methods
        function self = Body(varargin)
            self = self@avl.Input(varargin{:});
        end
        
        function str = getString(self)
            str = sprintf('BODY\n%s\n#NBody BSpace', self.Name);
            str = [str sprintf('%i %g', self.NBody, self.BSpace)];
            
            if ~isempty(self.YDuplicate)
                % check if no Y symmetry is specified in the header
                str = [str sprintf('YDUPLICATE\n%g\n', self.YDuplicate)];
            end
            
            if ~isempty(self.Scale)
                if length(self.Scale) ~= 3
                    error('Invalid scaling parameters.');
                end
                str = [str sprintf('SCALE\n%g %g %g\n', self.Scale)];
            end
            
            if ~isempty(self.Translate)
                if length(self.Translate) ~= 3
                    error('Invalid translate parameters.');
                end
                str = [str sprintf('TRANSLATE\n%g %g %g\n', self.Translate)];
            end
            
            if ~isempty(self.X1) && ~isempty(self.X2)
                bfile = sprintf('BFILE %g %g\n', self.X1, self.X2);
            else
                bfile = 'BFILE\n';
            end
            bfile = [bfile self.File '\n'];
            
            str = [str bfile];
        end
    end
end
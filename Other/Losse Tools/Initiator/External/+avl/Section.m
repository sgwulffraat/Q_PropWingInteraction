classdef Section < avl.Input
    
    properties (GetObservable, SetObservable)
        LeadingEdgePoint double  % airfoil's leading edge location
        
        Chord double % the airfoil's chord  (trailing edge is at Xle+Chord,Yle,Zle)
        Angle double % incidence angle, taken as a rotation (+ by RH rule) about 
                     % the surface's spanwise axis projected onto the Y-Z plane. 
        
        % Optional
        NSpanwise double % number of spanwise vortices until the next section
        SpanSpacing
        
        % Airfoil
        Airfoil avl.AirfoilType = avl.AirfoilType.None
        
        % Airfoil parameters
        X1 double
        X2 double
        
        % Naca
        NACA char
        
        % Coordinates
        XData double
        ZData double
        
        % File
        FileName char
        
        % Design
        DesignName char
        DesignBias double
        
        % Control
        Controls avl.Control
        
        % Aerodynamic tuning
        ClAlphaScaling double
        ProfileDrag double
        
    end
    
    methods
        function self = Section(varargin)
            self = self@avl.Input(varargin{:});
        end
        
        function str = getString(self)
            % Section definition
            
            if length(self.LeadingEdgePoint) ~= 3
                error('Invalid leading edge point.');
            end
            
            sectionHeader = '#Xle Yle Zle Chord Angle';
            sectionData = sprintf('%g %g %g %g %g',...
                self.LeadingEdgePoint, self.Chord, self.Angle);
            
            % add optional paneling parameters
            if ~isempty(self.NSpanwise)
                if isempty(self.SpanSpacing)
                    error('Spanwise spacing should be specified.');
                end
                
                % If specified for surface, section paneling is ignored
                sectionHeader = [sectionHeader ' NSpanwise SpanSpacing'];
                sectionData = [sectionData sprintf(' %i %g', self.NSpanwise, self.SpanSpacing)];
            end
            section = sprintf(['SECTION\n' sectionHeader '\n' sectionData '\n']);
            
            % function to add X1 and X2 values to airfoil keywords
            function str = addX1X2(str)
                if ~isempty(self.X1) && ~isempty(self.X2)
                    str = sprintf('%s %g %g', str, self.X1, self.X2);
                end
            end
            
            % write airfoil data
            switch self.Airfoil
                case avl.AirfoilType.NACA
                    airfoil = sprintf('%s\n%s\n', addX1X2('NACA'), self.NACA);
                    
                case avl.AirfoilType.Data
                    airfoilHeader = sprintf('%s\n', addX1X2('AIRFOIL'));
                    airfoilData = sprintf('%g %g\n',[self.XData, self.ZData]');
                    airfoil = [airfoilHeader airfoilData];
                    
                case avl.AirfoilType.File
                    airfoil = sprintf('%s\n%s\n', addX1X2('AFILE'), self.FileName);
                    
                case avl.AirfoilType.None
                    airfoil = '';
            end
            
            % get input from the Controls objects
            controls = self.getAllStrings(self.Controls);
            
            str = [section airfoil controls];
            
            if ~isempty(self.DesignName) && ~isempty(self.DesignBias)
                str = [str sprintf('DESIGN\n#Name Weight\n%s %g\n',...
                    self.DesignName, self.DesignBias)];
            end
            
            if ~isempty(self.ClAlphaScaling)
                if length(self.ClAlphaScaling) ~= 1
                    error('Invalid ClAlphaScaling parameter.');
                end
                str = [str sprintf('CLAF\n%g\n', self.ClAlphaScaling)];
            end
            
            if ~isempty(self.ProfileDrag)
                if length(self.ClAlphaScaling) ~= 6
                    error('Invalid ProfileDrag parameters.');
                end
                str = [str sprintf('CDCL\n%g %g %g %g %g %g', self.ProfileDrag)];
            end
        end
    end
end
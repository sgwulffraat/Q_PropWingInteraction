classdef Surface < avl.Input
    
    properties (GetObservable, SetObservable)
        Name char
        NChordwise double     % number of chordwise horseshoe vortices placed on the surface
        ChordSpacing
        
        % Optional
        NSpanwise double       % number of spanwise horseshoe vortices placed on the surface
        SpanSpacing
        
        Component double   % Component number to group surfaces (see avl_doc.txt for implications)
        
        YDuplicate double % Mirror geometry about XZ-plane
        Scale double      % Scaling vector
        Translate double  % Tranlation vector
        Angle double      % Incidence angle
        
        Sections avl.Section
        
        % From AVL documentation:
        % The following keyword declarations would be used in envisioned applications.
        % 
        % 1) Non-lifting fuselage modeled by its side-view and top-view profiles.
        % This will capture the moment of the fuselage reasonably well.
        % NoWake
        % 
        % 2) Another nearby aircraft, with both aircraft maneuvering together.
        % This would be for trim calculation in formation flight.
        % Fixed
        % NoLoads
        % 
        % 3) Another nearby aircraft, with only the primary aircraft maneuvering.
        % This would be for a flight-dynamics analysis in formation flight.
        % NoLoads
        % 
        % 4) Nearby wind tunnel walls or ground plane.
        % Fixed
        % NoLoads
        
        NoWake logical = false  % Surface sheds no wake (near-zero lift, non-zero moments)
        Fixed logical = false   % Surface will not rotate with alpha, beta, p,q,r
        NoLoads logical = false % Surface not included in load calulations
        
        ProfileDrag double
    end
    
    methods
        function self = Surface(varargin)
            self = self@avl.Input(varargin{:});
        end
        
        function str = getString(self)
            % surface definition
            
            if contains(self.Name, '(YDUP)')
                warning('"(YDUP)" should not be used in surface name.');
            end
            surfaceHeader = sprintf('SURFACE\n%s\n#NChordwise ChordSpacing', self.Name);
            panelData = sprintf('%i %g', self.NChordwise, self.ChordSpacing);
            
            if ~isempty(self.NSpanwise)
                if isempty(self.SpanSpacing)
                    error('Spanwise spacing should be specified.');
                end
                surfaceHeader = [surfaceHeader ' NSpanwise SpanSpacing'];
                panelData = [panelData sprintf(' %i %g', self.NSpanwise, self.SpanSpacing)];
            else
                % check if paneling is specified on the sections (last section
                % is not required
                for i = 1:length(self.Sections)-1
                    if isempty(self.Sections(i).NSpanwise)
                        warning('NSpanwise not specified for section %i.', i);
                    end
                end
            end
            
            str = sprintf([surfaceHeader '\n' panelData '\n']);
            
            if ~isempty(self.Component)
                str = [str sprintf('COMPONENT\n%i\n', self.Component)];
            end
            
            if ~isempty(self.YDuplicate)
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
            
            if ~isempty(self.Angle)
                str = [str sprintf('ANGLE\n%g\n', self.Angle)];
            end
            
            if ~isempty(self.ProfileDrag)
                if length(self.ClAlphaScaling) ~= 6
                    error('Invalid ProfileDrag parameters.');
                end
                str = [str sprintf('CDCL\n%g %g %g %g %g %g', self.ProfileDrag)];
            end
            
            if self.NoWake
                str = [str 'NOWAKE\n'];
            end
            
            if self.Fixed
                str = [str 'NOALBE\n'];
            end
            
            if self.NoLoads
                str = [str 'NOLOAD\n'];
            end
            
            sections = self.getAllStrings(self.Sections);
            
            str = [str sections];
        end
        
        function controls = getControls(self)
            controls = {};
            for i = 1:length(self.Sections)
                for j = 1:length(self.Sections(i).Controls)
                    controls = [controls self.Sections(i).Controls(j).Name];
                end
            end
            controls = unique(controls, 'stable');
        end
    end
end
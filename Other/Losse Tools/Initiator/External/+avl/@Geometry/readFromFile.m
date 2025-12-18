function geometry = readFromFile(fileName)
fileID = fopen(fileName, 'r');
fileClean = onCleanup(@() fclose(fileID));
data = textscan(fileID, '%s',...
    'Delimiter', {'\n'},...
    'CommentStyle', '#',...
    'MultipleDelimsAsOne', true,...
    'TextType', 'string',...
    'ReturnOnError', false);

strArray = data{1};
nSurf = length(strArray);
mask = true(1,nSurf);

% filter out "!" comments since textscan allows only one style
for i = 1:nSurf
    if contains(strArray(i), '!')
        [~, strArray(i)] = strtok(strArray(i),'!');
    end
    if strArray(i) == ""
        mask(i) = false;
    end
end
strArray = strArray(mask);

% Shorthand for current class
cls = avl.Geometry;

% Header
title = cls.nextLine(strArray, false);
mach = cls.nextLine;
symmetry = cls.nextLine;
references = cls.nextLine;
referencePoint = cls.nextLine;

header = avl.Header('Title', title, 'Mach', mach,...
    'YSymmetry', avl.Symmetry(symmetry(1)),...
    'ZSymmetry', avl.Symmetry(symmetry(2)),...
    'ZSymmetryPlane', avl.Symmetry(symmetry(3)),...
    'ReferenceArea', references(1),...
    'ReferenceChord', references(2),...
    'ReferenceSpan', references(3),...
    'ReferencePoint', referencePoint);

nextLine = cls.nextLine;
if isnumeric(nextLine)
    header.CDp = nextLine;
    nextLine = cls.nextLine;
end

surfaces = avl.Surface.empty;
bodies = avl.Body.empty;

sectionLoop = false;
airfoilLoop = false;

while ~isempty(nextLine)
    switch lower(nextLine)
        case 'surface'
            name = cls.nextLine(false);
            paneling = cls.nextLine;
            
            nSurf = length(surfaces) + 1;
            surfaces(nSurf) = avl.Surface('Name', name,...
                'NChordwise', paneling(1),...
                'ChordSpacing', paneling(2));
            if length(paneling) == 4
                surfaces(nSurf).NSpanwise = paneling(3);
                surfaces(nSurf).SpanSpacing = paneling(4);
            end
            
            nextLine = cls.nextLine;
            token = nextLine;
            while ~isempty(nextLine)
                switch lower(token)
                    case {'component', 'index'}
                        surfaces(nSurf).Component = cls.nextLine;
                        
                    case 'yduplicate'
                        surfaces(nSurf).YDuplicate = cls.nextLine;
                        
                    case 'scale'
                        surfaces(nSurf).Scale = cls.nextLine;
                        
                    case 'translate'
                        surfaces(nSurf).Translate = cls.nextLine;
                        
                    case 'angle'
                        surfaces(nSurf).Angle = cls.nextLine;
                        
                    case 'nowake'
                        surfaces(nSurf).NoWake = true;
                        
                    case 'noalbe'
                        surfaces(nSurf).Fixed = true;
                        
                    case 'noload'
                        surfaces(nSurf).NoLoads = true;
                        
                    case 'cdcl'
                        surfaces(nSurf).ProfileDrag = cls.nextLine;
                        
                    case 'section'
                        sectionData = cls.nextLine;
                        
                        section = avl.Section(...
                            'LeadingEdgePoint', sectionData(1:3),...
                            'Chord', sectionData(4),...
                            'Angle', sectionData(5));
                        
                        if length(sectionData) == 7
                            section.NSpanwise = sectionData(6);
                            section.SpanSpacing = sectionData(7);
                        end
                        
                        controls = avl.Control.empty;
                        
                        nextLine = cls.nextLine;
                        if iscell(nextLine)
                            token = nextLine{1};
                        else
                            token = nextLine;
                        end
                        token = lower(token);
                        sectionLoop = true;
                        while ~isempty(token)
                            if iscell(nextLine)
                                section.X1 = str2double(nextLine{2});
                                section.X2 = str2double(nextLine{3});
                            end
                            switch lower(token)
                                case 'naca'
                                    section.NACA = sprintf('%04i',cls.nextLine);
                                    
                                case 'airfoil'
                                    coords = [];
                                    airfoilLoop = true;
                                    while true
                                        nextLine = cls.nextLine;
                                        if isnumeric(nextLine)
                                            coords = [coords; nextLine];
                                        else
                                            section.XData = coords(:,1)';
                                            section.ZData = coords(:,2)';
                                            break
                                        end
                                    end
                                    
                                case 'afile'
                                    section.FileName = cls.nextLine(false);
                                    
                                case 'control'
                                    controlData = cls.nextLine;
                                    name = controlData{1};
                                    controlData = str2double(controlData(2:end));
                                    
                                    control = avl.Control('Name', name,...
                                        'Gain', controlData(1),...
                                        'XHinge', controlData(2),...
                                        'HingeVector', controlData(3:5),...
                                        'DuplicateSign', controlData(6));
                                    
                                    nCont = length(controls) + 1;
                                    section.Controls(nCont) = control;
                                    
                                case 'design'
                                    designData = cls.nextLine;
                                    section.DesignName = designData{1};
                                    section.DesignBias = str2double(designData{2});
                                    
                                case 'claf'
                                    section.ClAlphaScaling = cls.nextLine;
                                    
                                case 'cdcl'
                                    section.ProfileDrag = cls.nextLine;
                                    
                                otherwise
                                    break
                            end
                            
                            if ~airfoilLoop
                                nextLine = cls.nextLine;
                            else
                                airfoilLoop = false;
                            end
                            if iscell(nextLine)
                                token = nextLine{1};
                            else
                                token = nextLine;
                            end
                            token = lower(token);
                        end
                        
                        nSect = length(surfaces(nSurf).Sections) + 1;
                        surfaces(nSurf).Sections(nSect) = section;
                        
                    otherwise
                        break
                end
                if ~sectionLoop
                    nextLine = cls.nextLine;
                    token = nextLine;
                else
                    sectionLoop = false;
                end
            end
            
        case 'body'
            name = cls.nextLine(false);
            paneling = cls.nextLine;
            
            nBody = length(bodies) + 1;
            bodies(nBody) = avl.Body('Name', name,...
                'NBody', paneling(1), 'BSpace', paneling(2));
            
            nextLine = cls.nextLine;
            if iscell(nextLine)
                token = nextLine{1};
                bodies(nBody).X1 = str2double(nextLine{2});
                bodies(nBody).X2 = str2double(nextLine{3});
            else
                token = nextLine;
            end
            while ~isempty(nextLine)
                switch lower(token)
                    case 'yduplicate'
                        bodies(nBody).YDuplicate = cls.nextLine;
                        
                    case 'scale'
                        bodies(nBody).Scale = cls.nextLine;
                        
                    case 'translate'
                        bodies(nBody).Translate = cls.nextLine;
                        
                    case 'bfile'
                        bodies(nBody).File = cls.nextLine;
                        
                    otherwise
                        break
                end
                nextLine = cls.nextLine;
                if iscell(nextLine)
                    token = nextLine{1};
                else
                    token = nextLine;
                end
            end
            
        otherwise
            error('Read error: %s, expected SURFACE or BODY', nextLine);
    end
end

geometry = avl.Geometry('Header', header, 'Surfaces', surfaces, 'Bodies', bodies);

end
function Input = PreProcessor(GeomFile,InputFile)
% The pre-processing module reads the input and geometry files and saves the data in the input structure used by the other modules

% disp('Starting Pre-Processing')
% tic
Input = struct(); % Initiate the input structure
Input.Geometry = struct(); % Initate the geometry sub-structure
Input.Variables = struct(); % Initiate the variables sub-structure
fid = fopen(strcat('./Input/',GeomFile,'.txt')); % Open the geometry file in the input directory
content = textscan(fid,'%s','Delimiter','\n'); % Read the data in cell-format, with each line in a seperate cell
fclose(fid); % Close the geometry input file
content{1}(strcmp('',content{1})) = []; % Remove all empty lines from the cell format
content{1} = cat(1,content{1},'END'); % Include a END cell tp conclude the cell-format

BreakStrings = ['SURFACE','SECTIONS','CONSTRAINTS','CONTROL','HLD','FUEL','END']; % Specify the headers at which a discipline ends
EndStrings = ['SURFACE','END']; % Specify the headers at which a wing section ends

for k = 1:length(content{1}) % Loop throught the complete geometry file line by line
    if strcmp(content{1}{k},'SURFACE') % If a new surface is encountered enter this flow
        Name = content{1}{k+1}; % The section name is always specified one line after the 'SURFACE' string
        j = 1; 
        while isempty(strfind(EndStrings,content{1}{k+j})) % Continue reading lines until the end of the section is encountered
            i = 1;
            if strcmp(content{1}{k+j},'SECTIONS') % Enter this flow if the 'SECTIONS' header is encountered
                while isempty(strfind(BreakStrings,content{1}{k+j+i})) % Continue reading lines until the discipline ends
                    SectionData = textscan(content{1}{k+j+i},'%f %f %f %f %f %f %f %s %f %f %f'); % Read in a complete line
                    Input.Geometry.(Name).Sections{i}.Position = [SectionData{1},SectionData{2},SectionData{3}]; % Specify the leading edge position of the section in global x,y,z
                    Input.Geometry.(Name).Sections{i}.Chord = SectionData{4}; % Specify the chord length of the section
                    Input.Geometry.(Name).Sections{i}.Twist = SectionData{5}; % Specify the wing twist of the section
                    Input.Geometry.(Name).Sections{i}.SparPositions = [SectionData{6},SectionData{7}]; % Specify the chordwise front and rear spar position of the section
                    Input.Geometry.(Name).Sections{i}.Airfoil = SectionData{8}; % Specify the airfoil name of the section, include the airfoil coordinate file with the corresponding name in the Input/AirfoilData folder
                    Input.Geometry.(Name).Sections{i}.Orientation = [SectionData{9},SectionData{10},SectionData{11}]; % Specify the chordwise front and rear spar position of the section
                    i = i + 1;
                end
            elseif strcmp(content{1}{k+j},'FUEL') % Enter this flow if the 'FUEL' header is encountered
                while isempty(strfind(BreakStrings,content{1}{k+j+i})) % Continue reading lines until the discipline ends
                    FuelData = textscan(content{1}{k+j+i},'%f %f %f'); % Read in a complete line
                    Input.Geometry.(Name).Fuel.Position = [FuelData{1},FuelData{2}]; % Specify the spanwise start and end position of the fuel tank
                    if isempty(FuelData{3}) ~= 1
                        Input.Geometry.(Name).Fuel.Weight = FuelData{3};                        
                    end
                    i = i + 1;
                end
            elseif strcmp(content{1}{k+j},'CONTROL') % Enter this flow if the 'CONTROL' header is encountered
                while isempty(strfind(BreakStrings,content{1}{k+j+i})) % Continue reading lines until the discipline ends
                    ControlData = textscan(content{1}{k+j+i},'%s %f %f %f %f'); % Read in a complete line
                    Input.Geometry.(Name).Control.(ControlData{1}{1}).Position = [ControlData{2},ControlData{3}]; % Specify the spanwise start and end position of the control surface
                    Input.Geometry.(Name).Control.(ControlData{1}{1}).Gain = ControlData{4}; % Specify the gain of the control surface
                    Input.Geometry.(Name).Control.(ControlData{1}{1}).XHinge = ControlData{5}; % Specify the chordwise hinge location of the control surface
                    i = i + 1;
                end
            elseif strcmp(content{1}{k+j},'HLD') % Enter this flow if the 'HLD' header is encountered
                while isempty(strfind(BreakStrings,content{1}{k+j+i})) % Continue reading lines until the discipline ends
                    HLDData = textscan(content{1}{k+j+i},'%s %s %f %f %f %f'); % Read in a complete line
                    Input.Geometry.(Name).HLD.(HLDData{1}{1}).Type = HLDData{2}; % Specify the type of HLD (SS,DS or TS)
                    Input.Geometry.(Name).HLD.(HLDData{1}{1}).Position = [HLDData{3},HLDData{4}]; % Specify the spanwise position of the HLD
                    Input.Geometry.(Name).HLD.(HLDData{1}{1}).XHinge = HLDData{5}; % Specify the chordwise hinge location of the HLD
                    i = i + 1;
                end
            elseif strcmp(content{1}{k+j},'CONSTRAINTS') % Enter this flow if the 'CONSTRAINT' header is encountered
                while isempty(strfind(BreakStrings,content{1}{k+j+i})) % Continue reading lines until the discipline ends
                    ConstraintData = textscan(content{1}{k+j+i},'%f %f %f %s %f %f %f'); % Read in a complete line
                    Input.Geometry.(Name).Constraints.(strcat('Constraint',num2str(i))).Type = ConstraintData{4}; % Specify the type of constraint
                    Input.Geometry.(Name).Constraints.(strcat('Constraint',num2str(i))).Position = [ConstraintData{1},ConstraintData{2},ConstraintData{3}]; % Specify the position of the constraint in global x,y,z
                    Input.Geometry.(Name).Constraints.(strcat('Constraint',num2str(i))).Angles = [ConstraintData{5},ConstraintData{6},ConstraintData{7}]; % Specify the angles around global x,y,z under which the constraint operates
                    i = i + 1;
                end
            end
            j = j + 1;
        end
    end
end       

fid = fopen(strcat('./Input/',InputFile,'.txt')); % Open the variables input file in the input directory
content = textscan(fid,'%s','Delimiter','\n'); % Read the data in cell-format, with each line in a seperate cell
fclose(fid); % Close the variables input file

LineInput = textscan(content{1}{1},'%f %f %f'); % Read the first line
Input.Variables.Mach = LineInput{1}; % Specify the sizing Mach number
Input.Variables.rho_air = LineInput{2}; % Specify the air density
Input.Variables.V = LineInput{3}; % Specify the airspeed
LineInput = textscan(content{1}{2},'%f %f %f'); % Read the second line
Input.Variables.RefSizes = [LineInput{1},LineInput{2},LineInput{3}]; % Specify the reference parameters (Wing Area, Chord Length, Wing Span)
LineInput = textscan(content{1}{3},'%f %f %f'); % Read the third line
Input.Variables.RefPoint = [LineInput{1},LineInput{2},LineInput{3}]; % Specify the reference point in global x,y,z
LineInput = textscan(content{1}{4},'%f %s'); % Read the fourth line
Input.Variables.N = LineInput{1}; % Specify the number of beam elements on each wing section
Input.Variables.CrossSection = LineInput{2}; % Specify the cross-sectional design of the beam cross-sections (quad or hex)
LineInput = textscan(content{1}{5},'%f %f'); % Read the fifth line
Input.Variables.MTOW = LineInput{1}; % Specify the maximum take-off weight in N
Input.Variables.FuelWeight = LineInput{2}; % Specify the fuel weight in N
LineInput = textscan(content{1}{6},'%f %f %f %f %f %f'); % Read the sixth line
Input.Variables.E = LineInput{1}; % Specify the young's modulus
Input.Variables.G = LineInput{2}; % Specify the shear modulus
Input.Variables.sigma_alw = LineInput{3}; % Specify the maximum material normal stress
Input.Variables.tau_alw = LineInput{4}; % Specify the maximum material shear stress
Input.Variables.rho_material = LineInput{5}; % Specify material density
Input.Variables.fos = LineInput{6}; % Specify the factor of safety
LineInput = textscan(content{1}{7},'%f %f %f'); % Read the seventh line
Input.Variables.ManoeuvreWeight = LineInput{1}; % Specify the Manoeuvre Weight in N
Input.Variables.nlimit = LineInput{2}; % Specify the limit load factor
Input.Variables.Trim = LineInput{3}; % Specify if trimming is required (1 for yes/0 for no)
LineInput = textscan(content{1}{8},'%f'); % Read the 8th line
Input.Variables.rib_pitch = LineInput{1}; % Specify the rib pitch
LineInput = textscan(content{1}{9},'%f'); % Read the 9th line
Input.Variables.Torenbeek = LineInput{1}; % Specify if the extended secondary weight analysis should be included

if (strcmp(Input.Variables.CrossSection,'hex') || strcmp(Input.Variables.CrossSection,'quad')) == 0
    error('Unknown Cross-Sectional Shape') % Return an error upon encountering a different cross-sectional shape definition
end

% disp('Finished Pre-Processing')
% toc

end
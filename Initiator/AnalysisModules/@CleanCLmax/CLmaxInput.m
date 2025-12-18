function [Input] = CLmaxInput(obj)
% This files collects all the inputs for the @CleanCLmax modules.
% This is only done to conveniently couple or decouple the @CleanCLmax module 
% to the Initiator.

% Input:
MainWing = obj.Aircraft.findPart('MainWing',true);


% Output:
% Input cell structure to run all subsequent @CleanCLmax files.



% Default low speed Mach number considered for the CLmax run. 
Mach = 0.2;


% Obtain Aircraft data from controller    
if length(MainWing) > 1
    MainWing = MainWing(1);
end

if isa(MainWing{1},'BoxWing')
    MainWing = {MainWing{1}.FrontWing MainWing{1}.RearWing};
end

ClassIIResults = obj.Controller.getModuleResults('Class2WeightEstimation'); % Obtain the Class II results

    if isfield(obj.ModuleInput,'CG')
    CG = obj.ModuleInput.CG;
    else
    CG = ClassIIResults.OEM_CG;
    end
    
            if isfield(obj.Aircraft.Requirements,'MaxTakeOffLandingAltitude');         % Get flight altitude
                  altitude = obj.Aircraft.Requirements.MaxTakeOffLandingAltitude;
            else
                  altitude = 60;                                                       % CS-25.20 [m]
            end
   
% Reference data
Sref = MainWing{1}.Area;                                                   % Semi span area/Reference Area
MAC = obj.Aircraft.Reference.Chord;                                        % Mean aerodynamic chord
Span = MainWing{1}.Span;                                                   % Semi span


% Run
Input = struct;
Input.Name = obj.Aircraft.Name;                                            % String
Input.Mach = Mach;
Input.Symmetry = [1 0 0];                                                  % Hardcoded! ensures an aerodynamic symmetry in AVL.
Input.altitude = altitude;                                                 % Flight altitude
Input.Reference = [Sref MAC Span];
Input.GeoRef = CG;                                                         % X,Y,Zref = default location about which moments and rotation rates are defined
                                                                           % (if doing trim calculations, XYZref must be the CG location,
                                                                           % which can be imposed with the AVL MSET.)                                                                           
% Prepare AVL run    
obj.Data.FileId = randstr(20);                                             % Create a random string to name AVL files
Input.AVLDir = ['.' filesep 'External' filesep 'AVL' filesep];             % Open AVL directory

                                                                                                                                                  
Input.NsubSections = obj.Controller.getSetting('CLmaxNsubSections');

% Wing - Surface
Input.Wing = MainWing{1};
Input.Surface.Name = MainWing{1}.Name;                                     % String
Input.Surface.Tapers= MainWing{1}.Tapers;
Input.Surface.AR = Input.Reference(3)^2/Input.Reference(1);
Input.Surface.SweepQC = MainWing{1}.Sweeps(0.25);                          % Quarter chord sweeps
Input.Surface.SweepLE = MainWing{1}.Sweeps(0);                             % LE sweeps
Input.Surface.SweepMid = MainWing{1}.Sweeps(0.5) ;                         % Mid chord sweeps
Input.Surface.SweepTe = MainWing{1}.Sweeps(1);                             % TE sweeps
Input.Surface.Twists = MainWing{1}.Twists;
Input.Surface.Position = MainWing{1}.Position;
Input.Surface.Orientation = MainWing{1}.Orientation;
Input.Surface.Nchord = obj.Controller.getSetting('AVLChordwisePanels');
Input.Surface.Nspan = obj.Controller.getSetting('AVLSpanwisePanels');
Input.Surface.Cspace = 1;                                                  % Hardcoded
Input.Surface.Sspace = 1;                                                  % Hardcoded
Input.Surface.Section = MainWing{1}.Sections;
Input.Surface.RootChord = MainWing{1}.RootChord;
Input.Surface.Chords = MainWing{1}.getChords;
Input.Surface.Kinked = MainWing{1}.Kink;


        BB = length(Input.Surface.Section);
        Chords = zeros(1,BB);
        Chords(1) = Input.Surface.RootChord;
        
            for i = 2:BB
                Chords(i) = Chords(i-1) * Input.Surface.Tapers(i-1);
            end

Input.Surface.Chords = Chords;
    

% Wing planform coordinates for AVL
[X,Y,Z] = MainWing{1}.outerPoints;

% Airfoil - Section
Input.airfoilDir = obj.Controller.getSetting('AirfoilDir');
Input.NsubSections = obj.Controller.getSetting('CLmaxNsubSections');
Input.SectionPosition = MainWing{1}.SectionPositions;
Input.TcRatios = MainWing{1}.TcRatios;
    for i = 1:length(Input.Surface.Section)
    
 
Input.Section(i).Position = [X(1,i) Y(1,i) Z(1,i)];
Input.Section(i).Chord = Chords(i);
Input.Section(i).Ainc = Input.Surface.Twists(i);
Airfoils = Input.Surface.Section(i);
AirfoilName = Airfoils.Name;
Input.airfoilList{i}=AirfoilName; 

Input.Section(i).Afile = strcat(AirfoilName,'.dat');               % String

    end


% Fuselage
Input.Fuselage.Width = obj.Aircraft.Parts.Fuselage.Diameter;               %[m]   

end




function [Input] = CLmaxInput(obj)


% This files collects all the inputs for the @CleanCLmax modules.
% This is only done to conveniently couple or decouple the @CleanCLmax module 
% to the Initiator.

% Input:
MainWing = obj.Aircraft.findPart('MainWing',true);


% Output:
% Input cell structure to run all subsequent @CleanCLmax files.


% Harcordes values:
% Mach = 0.2 if the cruise Mach number exceeds 0.5. This is required since
% the @CleanCLmax module is only applicable to low speed flight.

% altitude = 60 if no other altitude is specified by the user.

% Input.Symmetry = [1 0 0] to make sure that the AVL runs for a 
% symmetric case.

% Input.Surface.Cspace = 1;                                                
% Input.Surface.Sspace = 1;

% Input.tol = 0 to adhere to the DATCOM spanloading method. This can be
% changed to allow the spanloading to exceed the local wing Clmax.
% Its value can range between 0 and length(obj.Controller.getSetting('AVLSpanwisePanels'))
% Where zero indicates that stall is reached as soon as the spanloading
% exceeds the local Clmax.

landingDistance = obj.Aircraft.Requirements.LandingDistance;
stallSpeed = sqrt(landingDistance/0.5847);

if isfield(obj.Aircraft.Requirements,'MaxTakeOffLandingAltitude')
    altitude     = obj.Aircraft.Requirements.MaxTakeOffLandingAltitude;
else
    altitude     = 60; % CS-25.20
end

ATM = Atmosphere(altitude);
Mach = stallSpeed / ATM.SpeedOfSound;

if Mach > 0.5                                                  % The clean CLmax module is only reliable for Mach numbers below 0.5 
                                                               % since transonic effects are not accounted for.
    disp('Mach number is too high for the CleanClmax module, it has been downscaled to M=0.5')  
    Mach = 0.5;                                                
end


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
   
% Reference data
Sref = obj.Aircraft.Reference.Area;                                        % Semi span area/Reference Area
MAC = obj.Aircraft.Reference.Chord;                                        % Mean aerodynamic chord
Span = obj.Aircraft.Reference.Span;                                        % Semi span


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


% Spanloading tolerance
Input.tol = 0;                                                             % Spanwise stall tolerance. i.e.how much the spanloading is allows to 
                                                                           % exceed the local wing Clmax                                                                          
                                                                           
Input.NsubSections = obj.Controller.getSetting('CLmaxNsubSections');

% Wing - Surface
Input.Wing = MainWing{1};
% Input.Surface.Name = MainWing{1}.Name;                                     % String
% Input.Surface.Tapers= MainWing{1}.Tapers;
Input.Surface.AR = Input.Reference(3)^2/Input.Reference(1);
Input.Surface.SweepQC = MainWing{1}.Sweeps(0.25);                          % Quarter chord sweeps
Input.Surface.SweepLE = MainWing{1}.Sweeps(0);                             % LE sweeps
Input.Surface.SweepMid = MainWing{1}.Sweeps(0.5) ;                         % Mid chord sweeps
Input.Surface.SweepTe = MainWing{1}.Sweeps(1);                             % TE sweeps
% Input.Surface.Twists = MainWing{1}.Twists;
% Input.Surface.Position = MainWing{1}.Position;
% Input.Surface.Orientation = MainWing{1}.Orientation;
Input.Surface.Nchord = obj.Controller.getSetting('AVLChordwisePanels');
Input.Surface.Nspan = obj.Controller.getSetting('AVLSpanwisePanels');
Input.Surface.Cspace = 1;                                                  % Hardcoded
Input.Surface.Sspace = 1;                                                  % Hardcoded
% Input.Surface.Sections = MainWing{1}.Sections;
% Input.Surface.RootChord = MainWing{1}.RootChord;
% Input.Surface.Chords = MainWing{1}.getChords;


% Fuselage
Input.Fuselage.Width = obj.Aircraft.Parts.Fuselage.Diameter;               %[m]    
end




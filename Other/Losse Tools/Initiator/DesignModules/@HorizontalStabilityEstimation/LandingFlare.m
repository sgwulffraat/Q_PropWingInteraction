function [obj] = LandingFlare(obj,LEMACLF)
%--------------------------------------------------------------------------
% This MATLAB script calculates the variables required for the rotation 
% capacity during landing control leg in the x-plot.
%
% Written by: Quinten Jansen (2014)
% Modified by: Malcom Brown (2015)
%--------------------------------------------------------------------------
%% Calculate the wing dependent parameters

% Determine the values for eta for the tail
if strcmp(obj.Aircraft.Type,'Conventional') == 1 || ...
   strcmp(obj.Aircraft.Type,'Bizjet') == 1 || ...
   strcmp(obj.Aircraft.Type,'ThreeSurface') == 1

    % Obtain the tail
    Tail = obj.Aircraft.findPart('HorizontalTail');
    
    % Obtain the initial tail area
    TailArea = Tail.Area;
    
    % Calculate the tail aspect ratio
    TailAspectRatio = Tail.Span^2/TailArea;
    
    % Calculate the wing tip chord
    %TailTipChord = Tail.RootChord*Tail.Tapers(1);
    
    % Calculate the half chord sweep angle
    TailSweepHC = Tail.Sweeps(0.5);
    %TailSweepHC = atand((Tail.RootChord/4 + TailTipChord/4 + tand(Tail.Sweeps(1))*Tail.Span/2 - Tail.RootChord/2)/(Tail.Span/2));        

   % Determine Beta for the tail
    obj.Aero.Beta.Tail.Landing = sqrt(1-(obj.Aero.VhV*obj.Aero.Mach.Landing).^2);

    % Determine the lift slope of the horizontal stabilizer
    obj.Aero.CLa.Tail.Landing = (2.*pi.*TailAspectRatio)./(2+sqrt(4+(TailAspectRatio.*obj.Aero.Beta.Tail.Landing./obj.Aero.Eta).^2.*(1+((tand(TailSweepHC).^2)./(obj.Aero.Beta.Tail.Landing.^2)))));
    
end

% Determine the values for eta for the canard
if strcmp(obj.Aircraft.Type,'Canard') == 1 || ...
   strcmp(obj.Aircraft.Type,'ThreeSurface') == 1
 
    % Obtain the canard
    Canard = obj.Aircraft.findPart('Canard');
    
    % Obtain the initial canard area
    CanardArea = Canard.Area;
    
    % Calculate the canard aspect ratio
    CanardAspectRatio = Canard.Span^2/CanardArea;
    
    % Calculate the wing tip chord
    %CanardTipChord = Canard.RootChord*Canard.Tapers(1);
    
    % Calculate the half chord sweep angle
    CanardSweepHC = Canard.Sweeps(0.5);
    %CanardSweepHC = atand((Canard.RootChord/4 + CanardTipChord/4 + tand(Canard.Sweeps(1))*Canard.Span/2 - Canard.RootChord/2)/(Canard.Span/2));    

    % Determine Beta for the tail
    obj.Aero.Beta.Canard.Landing = sqrt(1-(obj.Aero.VcV*obj.Aero.Mach.Landing).^2);

    % Determine the lift slope of the horizontal stabilizer
    obj.Aero.CLa.Canard.Landing = (2.*pi.*CanardAspectRatio)./(2+sqrt(4+(CanardAspectRatio.*obj.Aero.Beta.Canard.Landing./obj.Aero.Eta).^2.*(1+((tand(CanardSweepHC).^2)./(obj.Aero.Beta.Canard.Landing.^2)))));
    
end

%% Determine the lift coefficient of the flapped wing from AVL

%Clean AVL Directory
AVLDir = strcat('External',filesep,'AVL',filesep);

delete([AVLDir obj.AircraftData.RandomString '*.dat']);
delete([AVLDir obj.AircraftData.RandomString '*.avl']);
delete([AVLDir obj.AircraftData.RandomString '*.key']);
if ismac
  warning off;
   delete([AVLDir obj.AircraftData.RandomString 'fort.6']);
   warning on;
end

%create a handle to AVLVLM, to access its methods and use customized
%input
obj2 = obj.Controller.getModuleHandle('AVLVLM');
obj2.Data.FileId = obj.AircraftData.RandomString;
% Create aircraft geometry input
[Input,airfoilList,controlList] = obj2.createInput(AVLDir);
obj2.writeAirfoils(AVLDir,airfoilList);
Altitude = 5;
GroundEffect = 1;
Symmetric = 1;
Input.Symmetry = [Symmetric GroundEffect Altitude];

%% Write AVL input file

% Define AVLInput dependent variables
Input.Mach = obj.Aero.Mach.Landing;
inputFile = [obj.AircraftData.RandomString '_' Input.Name '.avl'];
Input.Surface(1).Angle = 0;
Input.Surface(2).Angle = 0;
if strcmp(obj.Aircraft.Type, 'ThreeSurface')
Input.Surface(3).Angle = 0;
end
AOA = 0;
for j = 1:length(controlList)
    if strcmp(controlList(j), 'flap')
        deflections(j) = obj.Aero.FlapDeflection.Landing;
    elseif strcmp(controlList(j), 'slat')
        deflections(j) = 0;
    elseif strcmp(controlList(j), 'aileron')
        deflections(j) = 0;
    else deflections(j) = 0;
    end
end

% Write the AVL input file
obj2.writeInput(Input,AVLDir,inputFile);

%% Run AVL and read the output file for the number of angles of attack

% Write .key file and run AVl
results = obj2.runAVL('alpha',Input,AVLDir,inputFile,AOA,controlList,deflections,false);
obj.Aero.CL0.Landing = results(1).Surfaces.('MainWing').CL*2;

%Delete .data, .key and .avl files
delete([AVLDir obj2.Data.FileId '*.dat']);
delete([AVLDir obj2.Data.FileId '*.avl']);
delete([AVLDir obj2.Data.FileId '*.key']);
if ismac
    warning off;
    delete([AVLDir obj2.Data.FileId 'fort.6']);
    warning on;
end

%% Determine the values for eta

% Obtain the wing
Wing = obj.Aircraft.findPart('MainWing');
[MAC] = Wing.meanAeroChord;

% Determine the values for eta for the tail
if strcmp(obj.Aircraft.Type,'Conventional') == 1 || ...
   strcmp(obj.Aircraft.Type,'Bizjet') == 1
    
    % Obtain the tail
    Tail = obj.Aircraft.findPart('HorizontalTail');
    Fuselage = obj.Aircraft.findPart('Fuselage');    

    % Obtain the MAC and LEMAC of the tail
    [tMAC,tLEMAC] = Tail.meanAeroChord;
    tLEMAC = tLEMAC(1);
    
    % Obtain the main gear
    MainGear = obj.Aircraft.Parts.MainGear1;
    
    % Determine the moment arm of the tail
    Lh = (tLEMAC + 0.25*tMAC) - (LEMACLF*Fuselage.Length + 0.25*MAC);        

   % Determine the eta_h factor Torenbeek Equation 9-45
    for i = 1:obj.AircraftData.DataPoints   
        obj.Aero.Etah.Landing(i) = ((Tail.Position(1) - MainGear.Position(1))/(Lh(i)))*obj.Aero.VhV^2;
    end

    % Determine the eta_q factor Torenbeek Equation 9-46
    obj.Aero.Etaqh.Landing = 1 + (obj.Aero.CLa.Tail.Landing/obj.Aero.CLh)*((obj.AircraftData.PitchRate.Landing*(Tail.Position(1)-MainGear.Position(1)))/(obj.Aero.Velocity.VR.Landing));
    
end

% Determine the values for eta for the canard
if strcmp(obj.Aircraft.Type,'Canard') == 1
    
    % Obtain the canard
    Canard = obj.Aircraft.findPart('Canard');
    Fuselage = obj.Aircraft.findPart('Fuselage');    

    % Obtain the MAC and LEMAC of the canard
    [cMAC,cLEMAC] = Canard.meanAeroChord;
    cLEMAC = cLEMAC(1);
    
    % Obtain the main gear
    MainGear = obj.Aircraft.Parts.MainGear1;    
        
    % Determine the moment arm of the tail
    Lc = (LEMACLF*Fuselage.Length + 0.25*MAC) - (cLEMAC + 0.25*cMAC);        

    % Determine the eta_h factor Torenbeek Equation 9-45
    for i = 1:length(obj.AircraftData.AreaRatio)        
        obj.Aero.Etac.Landing(i) = ((MainGear.Position(1) - Canard.Position(1))/(Lc(i)))*(obj.Aero.Velocity.Vc.Landing/obj.Aero.Velocity.VR.Landing)^2;
    end
    
    % Determine the eta_q factor Torenbeek Equation 9-46
    obj.Aero.Etaqc.Landing = 1 + (obj.Aero.CLa.Canard.Landing/obj.Aero.CLc)*((obj.AircraftData.PitchRate.Landing*(MainGear.Position(1) - Canard.Position(1)))/(obj.Aero.Velocity.VR.Landing));
    
end

% Determine the lift coefficient at rotation
obj.Aero.CL.Rotation.Landing = obj.Aero.CL0.Landing;

end
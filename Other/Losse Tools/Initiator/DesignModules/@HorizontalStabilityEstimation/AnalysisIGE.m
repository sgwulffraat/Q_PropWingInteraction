function [CLh,Deflection,Downwash,Planform] = AnalysisIGE(obj,CLh,Deflection,Downwash,OptimumWingPosition,Planform,StabilizerAngle)
%--------------------------------------------------------------------------
% This MATLAB script determines the elevator deflection required to trim
% the aircraft in ground effect. When the required elevator deflection, to
% trim the aircraft in ground effect, is larger than the maximum allowable
% elevator deflection, the stabilizing surface area is increased. The
% increase in area is determined by the difference between the design lift
% coefficient and the maxim lift coefficient with maximum elevator up.
% 
% Written by: Quinten Jansen (2014)
%--------------------------------------------------------------------------
%% Execute the in ground effect analysis

% Run for conventional aircraft
if strcmp(obj.Aircraft.Type,'Conventional') == 1
        
    % Determine the average downwash angle at the horizontal stabilizer
    % location with full flaps deployed In Ground Effect (IGE)
    
    % Obtain the required parts data
    Tail = obj.Aircraft.findPart('HorizontalTail');
    Wing = obj.Aircraft.findPart('MainWing');
    MainGear = obj.Aircraft.Parts.MainGear1;    
    
    % clean AVL directory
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
   
    % Determine the shift in the wing position
    WingDiff = Wing.Position(1) - OptimumWingPosition;
    
    % Define the new planform design for the AVL input
    Input.Surface(2).Section(1).Chord = Planform.Tail.RootChord;

    % Define the tail tip section for the AVL input file
    TailSweepQC = Tail.Sweeps(0.25);
    Input.Surface(2).Section(end-1).Position(1) = Tail.Position(1) + 0.25*Planform.Tail.RootChord - 0.25*Planform.Tail.TipChord + (Planform.Tail.Span/2*sind(TailSweepQC(1)));
    Input.Surface(2).Section(end-1).Position(2) = Planform.Tail.Span/2;
    Input.Surface(2).Section(end-1).Chord = Planform.Tail.TipChord;
                    
    % Define the optimum wing position for the AVL input file
    for i=1:length(Input.Surface(1).Section)
        Input.Surface(1).Section(i).Position(1) = Input.Surface(1).Section(i).Position(1) - WingDiff;
    end  
    
    % Determine the height of the wing sections
    for i=1:length(Input.Surface(1).Section)
        Input.Surface(1).Section(i).Position(3) = obj.AircraftData.Altitude.Landing + Input.Surface(1).Section(i).Position(3) + tand(obj.Aero.LandingAngle)*(MainGear.Position(1) - Wing.Position(1));    
    end
    
    % Determine the height of the tail sections
    for i=1:length(Input.Surface(2).Section)
        Input.Surface(2).Section(i).Position(3) = obj.AircraftData.Altitude.Landing + Input.Surface(2).Section(i).Position(3) - tand(obj.Aero.LandingAngle)*(Tail.Position(1) - MainGear.Position(1));
    end
    
    % Define AVLInput dependent variables
    inputFile = [obj.AircraftData.RandomString '_' Input.Name '.avl'];
    GroundEffect = 1;
    Input.Mach = obj.Aero.Mach.Landing;
    Altitude = 0;
    Symmetric = 1;
    Input.Symmetry = [Symmetric GroundEffect Altitude];
    Input.Surface(1).Angle = obj.Aero.LandingAngle;
    Input.Surface(2).Angle = obj.Aero.LandingAngle;

    % Write the AVL input file
    obj2.writeInput(Input,AVLDir,inputFile);

    % Define AVLRun dependent variable
    for j = 1:length(controlList)
        if strcmp(controlList(j), 'flap')
            deflections(j) = obj.Aero.FlapDeflection.Landing;
        elseif strcmp(controlList(j), 'slat')
            deflections(j) = obj.Aero.SlatDeflection.Landing;
        elseif strcmp(controlList(j), 'aileron')
            deflections(j) = 0;
        else deflections(j) = 0;
        end
    end
    AOA = obj.Aero.LandingAngle;
    TrimCase = 'alpha';
    cl = obj.Aircraft.PerformanceParameters.CLmaxLanding;
  
    % Run AVL
    results = obj2.runAVL('horizontaltail',Input,AVLDir,inputFile,AOA,controlList,deflections,false);

    CL = results(1).Surfaces.('HorizontalStabiliser').CL;
        
    % Define the maximum allowable iteration difference in the lift coefficient
    IterDiv = 0.05;

    % Define the horizontal stabilizer incidence angles
    IncidencePositive = 0:1:20;
    IncidenceNegative = -20:1:0;
    IncidenceNegative = fliplr(IncidenceNegative);    
    
    if obj.AircraftData.PrintScreen == 1
        fprintf('\n%s Downwash Results (Landing Conditions, IGE) \n',Aircraft.Name);
        fprintf('-----------------------------------------------------------------\n');
        fprintf('ITER \t ALT \t SLAT \t FLAP \t CLh \t AOA \t INC \t DOWNWASH\n');
        fprintf('[-] \t [m] \t [deg] \t [deg] \t [deg] \t [deg] \t [deg] \t [deg]\n');
        fprintf('-----------------------------------------------------------------\n');  
    end
    
    % If the initial CLh is positive the incidence angle of the
    % horizontal stabilizer needs to decrease in order to obtain CLh=0
    if CL < 0
        IncidenceAngle = IncidencePositive;
    else
        IncidenceAngle = IncidenceNegative;
    end 
        
    % Reset the incidence angle and the dummy variable for the new
    % angle of attack
    k = 1;
    iter = 1;
    loop = 1;

    % clean AVL directory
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
    
    for k = 1:length(IncidenceAngle)   

        % Set the dummy variable to zero to determine if the while loop
        % has been adressed
        loop = 0;

        % Create input files for AVL (WING + HORIZONTAL STABILIZER)
        GroundEffect = 1;
        Altitude = 0;
        Symmetric = 1;
        Input.Symmetry = [Symmetric GroundEffect Altitude];
        Input.Mach = obj.Aero.Mach.Landing;
        Input.Surface(1).Angle = obj.Aero.LandingAngle;
        Input.Surface(2).Angle = obj.Aero.LandingAngle + IncidenceAngle(k);

        % Write the AVL input file
        obj2.writeInput(Input,AVLDir,inputFile);   
        
        % Define AVL runcase variables  
        for j = 1:length(controlList)
            if strcmp(controlList(j), 'flap')
                deflections(j) = obj.Aero.FlapDeflection.Landing;
            elseif strcmp(controlList(j), 'slat')
                deflections(j) = obj.Aero.SlatDeflection.Landing;
            elseif strcmp(controlList(j), 'aileron')
                deflections(j) = 0;
            else deflections(j) = 0;
            end
        end
        AOA = 0;
        TrimCase = 'alpha';
        cl = obj.Aircraft.PerformanceParameters.CLmaxLanding;
  
        % Run AVL
        results2 = obj2.runAVL('horizontaltail',Input,AVLDir,inputFile,AOA,controlList,deflections,false);
        CL = results2(1).Surfaces.('HorizontalStabiliser').CL;
    
        % clean AVL directory
        AVLDir = strcat('External',filesep,'AVL',filesep);

        delete([AVLDir obj.AircraftData.RandomString '*.dat']);
        delete([AVLDir obj.AircraftData.RandomString '*.avl']);
        delete([AVLDir obj.AircraftData.RandomString '*.key']);
        if ismac
           warning off;
            delete([AVLDir obj.AircraftData.RandomString 'fort.6']);
            warning on;
        end

        % Calculate the downwash angle
        DownwashAngle = obj.Aero.LandingAngle + IncidenceAngle(k);
        Wash = DownwashAngle;
               
        % Print the downwash results to the screen
        AOA = obj.Aero.LandingAngle;
        Altitude = obj.AircraftData.Altitude.Landing;
        if obj.AircraftData.PrintScreen == 1
            WriteResults(obj,Altitude,AOA,CL,FlapDeflection,i,IncidenceAngle,iter,IterDiv,k,loop,SlatDeflection,Wash)
        end
        
        % Add one to iter
        iter = iter + 1;    
            
        % Increase the incidence angle by one step
        k = k + 1;  
    
        if CL < IterDiv
            break
        end                 
    end
    
    % If the while loop is skipped than the initial CLh value is already
    % zero and the downwash angle is equal to the angle of attack
    if loop == 1
        DownwashAngle = obj.Aero.LandingAngle;
    end
        
    %% Now that the average downwash angle is determined with full flaps In 
    % Ground Effect, it has to be checked wheter or not the maximum lift
    % coefficient of the horizontal stabilizer can be obtained. If not, the
    % elevator chord is increased
    
    % Set the initial lift coefficient to zero
    CL = 0;
        
    %For the IGE case only the elevator deflection can be increased in
    %order to trim the aircraft. 
    ElevatorDeflection = 0.001:1:abs(obj.AircraftData.MaxElevator);
    
    iter = 1;
    
    % Keep adjusting the stabilizer untill CLh becomes larger than the
    % maximum CLh
    for k = 1:length(ElevatorDeflection)
    
        % Change Input values to only include Horizontal Stabilizer
        %General Input Values
        Input2.Name = obj.Aircraft.Name;
        inputFile = [obj.AircraftData.RandomString '_' Input.Name '.avl'];
        Input2.Mach = obj.Aero.Mach.Landing;
        Altitude = 0;
        Symmetric = 1;
        GroundEffect = 0;
        Check = 0;
        Input2.Symmetry = [Symmetric GroundEffect Altitude];
        Input2.Reference = [Planform.Tail.Area Planform.Tail.MAC Planform.Tail.Span];
        Input2.GeoRef = [0 0 0];
        
        %Horizontal Stabilizer
        Input2.Surface(1).Name = 'Horizontal Stabiliser';
        Input2.Surface(1).Nchord = Input.Surface(2).Nchord;
        Input2.Surface(1).Cspace = Input.Surface(2).Cspace;
        Input2.Surface(1).Nspan = Input.Surface(2).Nspan;
        Input2.Surface(1).Sspace = Input.Surface(2).Sspace;
        Input2.Surface(1).Angle = obj.Aero.LandingAngle + StabilizerAngle - DownwashAngle;
        
        %Horizontal Stabilizer Root Section
        Input2.Surface(1).Component = Input.Surface(2).Component;
        Input2.Surface(1).Section(1).Position = Input.Surface(2).Section(1).Position;
        Input2.Surface(1).Section(1).Chord = Input.Surface(2).Section(1).Chord;
        Input2.Surface(1).Section(1).Ainc = Input.Surface(2).Section(1).Ainc;
        Input2.Surface(1).Section(1).Afile = Input.Surface(2).Section(1).Afile;
        Input2.Surface(1).Section(1).Control(1).Name = {'elevator'};
        Input2.Surface(1).Section(1).Control(1).Gain = 1;
        Input2.Surface(1).Section(1).Control(1).Xhinge = obj.AircraftData.ElevatorHinge;
        Input2.Surface(1).Section(1).Control(1).SgnDup = 1;

        %Horizontal Stabilizer Tip Section
        Input2.Surface(1).Section(2).Position = Input.Surface(2).Section(2).Position;
        Input2.Surface(1).Section(2).Chord = Input.Surface(2).Section(2).Chord;
        Input2.Surface(1).Section(2).Ainc = Input.Surface(2).Section(2).Ainc;
        Input2.Surface(1).Section(2).Afile = Input.Surface(2).Section(2).Afile;
        Input2.Surface(1).Section(2).Control(1).Name = {'elevator'};
        Input2.Surface(1).Section(2).Control(1).Gain = 1;
        Input2.Surface(1).Section(2).Control(1).Xhinge = obj.AircraftData.ElevatorHinge;
        Input2.Surface(1).Section(2).Control(1).SgnDup = 1;
                
        
        % Write the AVL input file for the adjusted incidence angle
        obj2.writeInput(Input2,AVLDir,inputFile);

        %% Run AVL

        % Run AVL
        controlList = {'elevator'};
        deflections = -ElevatorDeflection(k);
        Flap = 0;
        AOA = 0;
        TrimCase = 'alpha';
        cl = 0;
          
        results3 = obj2.runAVL('horizontaltail',Input2,AVLDir,inputFile,AOA,controlList,deflections,false);
        CL = results3(1).Surfaces.('HorizontalStabiliser').CL;

        delete([AVLDir obj.AircraftData.RandomString '*.dat']);
        delete([AVLDir obj.AircraftData.RandomString '*.avl']);
        delete([AVLDir obj.AircraftData.RandomString '*.key']);
        if ismac
           warning off;
            delete([AVLDir obj.AircraftData.RandomString 'fort.6']);
            warning on;
        end

        if CL < obj.Aero.CLh
            break
        end
                                        
        if k == length(ElevatorDeflection) && CL > obj.Aero.CLh
            RequiredLift = obj.Aero.CLh*0.5*obj.Aero.Density.SeaLevel*obj.Aero.Velocity.VS.Landing^2*Planform.Tail.Area;
            AttainableLift = CL*0.5*obj.Aero.Density.SeaLevel*obj.Aero.Velocity.VS.Landing^2*Planform.Tail.Area;
            IncreasedArea = (RequiredLift - AttainableLift)/(0.5*obj.Aero.Density.SeaLevel*obj.Aero.Velocity.VS.Landing^2*CL);
            TailArea = Planform.Tail.Area;
            Planform.Tail.Area = Planform.Tail.Area + IncreasedArea;
            Check = 1;
            % Decrease the CL in order to skip the while loop
            CL = obj.Aero.CLh - 1;
            
            % Display message
            PercentageIncrease = (Planform.Tail.Area-TailArea)/TailArea*100;
            PercentageSymbol = '%';
            TailMessage = sprintf('CLhmax cannot be attained IGE with max elevator up, Sh is increased by: %1.2f%s',PercentageIncrease,PercentageSymbol);
            obj.showMessage(TailMessage)
        end
                               
    end
    
    % Define the stabilizer setting for the landing flare
    Deflection.IGE = -ElevatorDeflection(k);

    % Define the downwash angle
    Downwash.IGE = DownwashAngle;
    
    % Define the horionzal stabilizer lift coefficient
    if k == length(ElevatorDeflection)
        CLh.IGE = obj.Aero.CLh;
    else
        CLh.IGE = CL;
    end

    if k == length(ElevatorDeflection) && Check == 1
        % Redesign the horizontal stabilizer planform if the design lift
        % coefficient could not be attained and the planform area is incraesed

        % Calculate the initial tail aspect ratio
        TailAspectRatio = Tail.Span^2/TailArea;

        % Maintain the initial aspect ratio which is based on the database of
        % previous aircraft and is a good start point. With the new area the new
        % span can be determined
        Planform.Tail.Span = sqrt(Planform.Tail.Area*TailAspectRatio);

        % Determine the MAC
        Planform.Tail.MAC = Planform.Tail.Area / Planform.Tail.Span;

        % Determine the root chord
        Planform.Tail.RootChord = (2*Planform.Tail.MAC)/(1+Planform.Tail.TaperRatio);

        % Determine the tip chord
        Planform.Tail.TipChord = Planform.Tail.RootChord*Planform.Tail.TaperRatio;
        
    end
    
end

end
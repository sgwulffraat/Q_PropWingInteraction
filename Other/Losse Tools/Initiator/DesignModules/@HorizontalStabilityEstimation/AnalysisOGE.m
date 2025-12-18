function [CLh,Deflection,Downwash,StabilizerAngle] = AnalysisOGE(obj,OptimumWingPosition,Planform)
%--------------------------------------------------------------------------
% This MATLAB script determines the required horizontal stabilizer 
% incidence angle required to trim the aircraft during the landing flare 
% outside the ground effect region. Full flaps are simlated, with the 
% aicraft center of gravity in the most forward position. This result in 
% the largest required horizontal stabilzer lift coefficient. This analysis
% is only performed for conventional aircraft, because the horizontal 
% stabilizer is mostly effected by the ground effect. In the out of ground
% effect region, the aircraft is trimmed by adjusting the stabilizer
% setting instead of deflecting the elevator up.
% 
% Written by: Quinten Jansen (2014)
%--------------------------------------------------------------------------
%% Execute the out of ground effect analysis

% Run for conventional aircraft
if strcmp(obj.Aircraft.Type,'Conventional') == 1
    
    
    % Determine the average downwash angle at the horizontal stabilizer
    % location with full flaps deployed Out of Ground Effect (IGE)
    
    % Obtain the required parts data
    Tail = obj.Aircraft.findPart('HorizontalTail');
    Wing = obj.Aircraft.findPart('MainWing');
    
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
    AVLHandle = obj.Controller.getModuleHandle('AVLVLM');
    AVLHandle.Data.FileId = obj.AircraftData.RandomString;
    % Create aircraft geometry input
    [Input,airfoilList,controlList] = AVLHandle.createInput(AVLDir);
    AVLHandle.writeAirfoils(AVLDir,airfoilList);
   
    % Determine the shift in the wing position
    WingDiff = Wing.Position(1) - OptimumWingPosition;
    
    % Define the new planform design for the AVL input
    Input.Surface(2).Section(1).Chord = Planform.Tail.RootChord;
    
    % Define the tail tip section for the AVL input file
    Input.Surface(2).Section(2).Position(1) = Tail.Position(1) + atand(Tail.SweepsLE)*Planform.Tail.Span/2;
    Input.Surface(2).Section(2).Position(2) = Planform.Tail.Span/2;
    Input.Surface(2).Section(2).Position(3) = atand(Tail.Dihedrals)*Planform.Tail.Span/2;
    Input.Surface(2).Section(2).Chord = Planform.Tail.RootChord*Planform.Tail.TaperRatio;
                    
    % Define the optimum wing position for the AVL input file
    for i=1:length(Input.Surface(1).Section)
        Input.Surface(1).Section(i).Position(1) = Input.Surface(1).Section(i).Position(1) - WingDiff;
    end
    
    % Define the AVL input constraints
    inputFile = [obj.AircraftData.RandomString '_' Input.Name '.avl'];

    % Define AVLInput dependent parameters
    GroundEffect = 0;
    Input.Mach = obj.Aero.Mach.Landing;
    GroundHeight = 0;
    Symmetric = 1;
    Input.Symmetry = [Symmetric GroundEffect GroundHeight];

    for j = 1:length(controlList)
        if strcmp(controlList(j), 'flap')
            deflections(j) = obj.Aero.FlapDeflection.Landing;
        elseif strcmp(controlList(j), 'slat')
            deflections(j) = obj.Aero.SlatDeflection.Landing;
        elseif strcmp(controlList(j), 'aileron')
            deflections(j) = 0;
        elseif strcmp(controlList(j), 'elevator')
            deflections(j) = 0;
        else deflections(j) = 0;
        end
    end
    
    %% MODIFICATIONS
    
    % two incidence angles used for root finding
    IncTest = [-2 2];
    
    for j = 1:length(IncTest)
        % Write the AVL input file
        Input.Surface(2).Angle = IncTest(j);
        AVLHandle.writeInput(Input,AVLDir,inputFile);
        results = AVLHandle.runAVL('normal',Input,AVLDir,inputFile,obj.Aero.CL.Landing,controlList,deflections,false);
        CLhRoot(j) = results.Surfaces.(SurfaceName).CL;
        clear results
    end
    PolyCoefInc = polyfit(IncTest,CLhRoot,1);
    %     plot(IncTest,CLhRoot,'s-',[-2 -1 0 1 2],polyval(PolyCoef,[-2 -1 0 1 2]),'+-')
    IncCL0 = roots(PolyCoefInc);
    Epsilon(i) = AlphaSign*AoA(i) + IncSign*IncCL0;
    
    %         %Testing
    %         Input.Surface(SurfaceIndex).Angle = IncCL0;
    %         obj2.writeInput(Input,AVLDir,inputFile);
    %         Test = obj2.runAVL('horizontaltail',Input,AVLDir,inputFile,AoA(i),controlList,deflections,false);
    %         if abs(Test.Surfaces.(SurfaceName).CL)>0.0000001
    %             warning('CL0 not found')
    %         end
    
    PolyCoefEps(n,:) = polyfit(AoA,Epsilon,1);




%     % Write the AVL input file
%     obj2.writeInput(Input,AVLDir,inputFile);
%     
%     % Run AVL
%     results = obj2.runAVL('horizontaltail',Input,AVLDir,inputFile,AOA,controlList,deflections,false);
% 
%     CL = results(1).Surfaces.('HorizontalStabiliser').CL;
% 
%     %Delete .data, .key and .avl files
%     delete([AVLDir obj2.Data.FileId '*.dat']);
%     delete([AVLDir obj2.Data.FileId '*.avl']);
%     delete([AVLDir obj2.Data.FileId '*.key']);
%     if ismac
%         warning off;
%         delete([AVLDir obj2.Data.FileId 'fort.6']);
%         warning on;
%     end
% 
%     % Define the maximum allowable iteration difference in the lift coefficient
%     IterDiv = 0.01;
% 
%     % Define the horizontal stabilizer incidence angles
%     IncidencePositive = 0:1:20;
%     IncidenceNegative = -20:1:0;
%     IncidenceNegative = fliplr(IncidenceNegative);    
%     
%     if obj.AircraftData.PrintScreen == 1
%         fprintf('\n%s Downwash Results (Landing Conditions, OGE) \n',Aircraft.Name);
%         fprintf('-----------------------------------------------------------------\n');
%         fprintf('ITER \t ALT \t SLAT \t FLAP \t CLh \t AOA \t INC \t DOWNWASH\n');
%         fprintf('[-] \t [m] \t [deg] \t [deg] \t [deg] \t [deg] \t [deg] \t [deg]\n');
%         fprintf('-----------------------------------------------------------------\n');  
%     end
%     
%     % If the initial CLh is positive the incidence angle of the
%     % horizontal stabilizer needs to decrease in order to obtain CLh=0
%     if CL < 0
%         IncidenceAngle = IncidencePositive;
%     else
%         IncidenceAngle = IncidenceNegative;
%     end 
%         
%     % Reset the incidence angle and the dummy variable for the new
%         % angle of attack
%         k = 1;
%         iter = 1;
%         loop = 1;
% 
%         for k = 1:length(IncidenceAngle)  
% 
%         % Set the dummy variable to zero to determine if the For loop
%         % has been adressed
%         loop = 0;
% 
%         %Set Tail Incidence to IncidenceAngle iteration
%         Input.Surface(2).Angle = IncidenceAngle(k);
%     
%         % Write the AVL input file for the adjusted incidence angle
%         obj2.writeInput(Input,AVLDir,inputFile);
%         
%         % Run AVL
%             results2 = obj2.runAVL('horizontaltail',Input,AVLDir,inputFile,AOA,controlList,deflections,false);
%             CL = results2(1).Surfaces.('HorizontalStabiliser').CL;
% 
%             %Delete .data, .key and .avl files
%             delete([AVLDir obj2.Data.FileId '*.dat']);
%             delete([AVLDir obj2.Data.FileId '*.avl']);
%             delete([AVLDir obj2.Data.FileId '*.key']);
%             if ismac
%                 warning off;
%                 delete([AVLDir obj2.Data.FileId 'fort.6']);
%                 warning on;
%             end
%         
%         % Calculate the downwash angle
%         DownwashAngle = obj.Aero.LandingAngle + IncidenceAngle(k);
%         Wash = DownwashAngle;
%                 
%         % Print the downwash results to the screen  
%         AOA = obj.Aero.LandingAngle;
%         Altitude = 0;
% 
%         % if obj.AircraftData.PrintScreen == 1
%         %     WriteResults(obj,Altitude,AOA,CL,obj.Aero.FlapDeflection.Landing,i,IncidenceAngle,iter,IterDiv,k,loop,obj.Aero.SlatDeflection.Landing,Wash)
%         % end
% 
%         % Add one to iter
%         iter = iter + 1;    
%             
%         % Increase the incidence angle by one step
%         k = k + 1;
%         if CL < IterDiv
%             break
%         end  
%     end
%     
%     if Altitude == 0
%         AltitudeSymbol = '>b';
%     elseif Altitude ~= 0
%         AltitudeSymbol = Altitude;
%     end
%     
%     % If the For loop is skipped than the initial CLh value is already
%     % zero and the downwash angle is equal to the angle of attack
%     if loop == 1 && obj.AircraftData.PrintScreen == 1
%         fprintf('%1.0f \t \t %s %7.0f %7.0f %11.4f %3.0f %8.1f %8.1f<--\n',iter,AltitudeSymbol,obj.Aero.SlatDeflection.Landing,obj.Aero.FlapDeflection.Landing,CL,AOA,IncidenceAngle(1),AOA);
%     end
%         
%     % If the For loop is skipped than the initial CLh value is already
%     % zero and the downwash angle is equal to the angle of attack
%     if loop == 1
%         DownwashAngle = obj.Aero.LandingAngle;
%     end
        
    %% This section determines the initial OGE stabilizer setting
    
    % Define the initial CLh
    CL = 0;
    
    % Define incidence angles
    StabilizerIncidence = -20:1:0;
    StabilizerIncidence = flip(StabilizerIncidence);
        
    k = 1;
    
    % Keep adjusting the stabilizer untill CLh becomes larger than the
    % maximum CLh
    for k = 1:length(StabilizerIncidence)
        %create a handle to AVLVLM, to access its methods and use customized
        %input
        AVLHandle = obj.Controller.getModuleHandle('AVLVLM');
        AVLHandle.Data.FileId = obj.AircraftData.RandomString;
        % Create aircraft geometry input
        [Input,airfoilList,controlList] = AVLHandle.createInput(AVLDir);
        AVLHandle.writeAirfoils(AVLDir,airfoilList);
        
        % Change Input values to only include Horizontal Stabilizer
        %General Input Values
        Input2.Name = obj.Aircraft.Name;
        inputFile = [obj.AircraftData.RandomString '_' Input.Name '.avl'];
        Input2.Mach = obj.Aero.Mach.Landing;
        Altitude = 0;
        Symmetric = 1;
        GroundEffect = 0;
        Input2.Symmetry = [Symmetric GroundEffect Altitude];
        Input2.Reference = [Planform.Tail.Area Planform.Tail.MAC Planform.Tail.Span];
        Input2.GeoRef = [0 0 0];
        
        %Horizontal Stabilizer
        Input2.Surface(1).Name = 'Horizontal Stabiliser';
        Input2.Surface(1).Nchord = Input.Surface(2).Nchord;
        Input2.Surface(1).Cspace = Input.Surface(2).Cspace;
        Input2.Surface(1).Nspan = Input.Surface(2).Nspan;
        Input2.Surface(1).Sspace = Input.Surface(2).Sspace;
        Input2.Surface(1).Angle = obj.Aero.LandingAngle + StabilizerIncidence(k) - DownwashAngle;
        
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
        AVLHandle.writeInput(Input2,AVLDir,inputFile);

        %% Run AVL

        % Define AVLRun dependent parameters
        AOA = 0;
        controlList = {'elevator'};
        deflections = 0;
        results3 = AVLHandle.runAVL('horizontaltail',Input2,AVLDir,inputFile,AOA,controlList,deflections,false);
        CL = results3(1).Surfaces.('HorizontalStabiliser').CL;

        %Delete .data, .key and .avl files
        delete([AVLDir AVLHandle.Data.FileId '*.dat']);
        delete([AVLDir AVLHandle.Data.FileId '*.avl']);
        delete([AVLDir AVLHandle.Data.FileId '*.key']);
        if ismac
            warning off;
            delete([AVLDir AVLHandle.Data.FileId 'fort.6']);
            warning on;
        end
        if CL < obj.Aero.CLh
            break
        end            
    end
    
    % Define the stabilizer setting for the landing flare
    StabilizerAngle = StabilizerIncidence(k);

    % Define the downwash angle
    Downwash.OGE = DownwashAngle;
    
    % Eelvator Deflection
    Deflection.OGE = 0;
    
    % Define the horionzal stabilizer lift coefficient
    CLh.OGE = CL;
    
elseif strcmp(obj.Aircraft.Type,'Canard') == 1 || ...
       strcmp(obj.Aircraft.Type,'ThreeSurface') == 1
   
    % Define the stabilizer setting for the landing flare
    StabilizerAngle = 0;
    
    % Define the downwash angle
    Downwash.OGE = 0; 
    
    % Eelvator Deflection
    Deflection.OGE = 0;    
    
    % Define the horionzal stabilizer lift coefficient
    CLh.OGE = 0;    
    
end

end
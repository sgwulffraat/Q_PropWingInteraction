function [Clmax_dist,YClmax,Cla_mainsections] = Clmax_spanwise(obj,Input)

% This functions runs the ESDU Clmax method for several spanwise stations
% in order to obtain a spanwise distribution of local wing Clmax.


% Output:
% Clmax_dist: Spanwise distribution of local wing Clmax 
% YClmax: Corresponding spanwise locations of determined local wing  Clmax
% Cla_mainsections: Lift curve slopes of all input airfoils

ATM = Atmosphere(Input.altitude);                                          % Obtain atmospheric properties at given altitude


% Get settings
NsubSections = Input.NsubSections;                                         % Retrieve the setting where it is determined on how many locations on the wing
                                                                           % the local Clmax is determined. This values is applied between every spanwise
                                                                           % section position.
    Nsections = length(Input.Wing.Sections);                             % Number of airfoils
    N = Nsections+(Nsections-1)*NsubSections;                              % Calculate on how many spanwise stations the local Clmax is determined

    Clmax = zeros(1,N);
    Y = zeros(1,N);
    
    for i = 1:Nsections
        NumOfSweeps = Nsections-1;
        
        if NumOfSweeps ==1                                                 % No kink
        Mach = Input.Mach * cosd(Input.Surface.SweepQC);                   % Account for sweep                                     
        chords = Input.Wing.getChords *cosd(Input.Surface.SweepQC);        % Account for sweep
        elseif NumOfSweeps >1 && i~=Nsections                              % one or multiple kinks present (Hence, spanwise sweep is not constant)
        Mach = Input.Mach * cosd(Input.Surface.SweepQC(i));                % Account for sweep                                     
        chords = Input.Wing.getChords *cosd(Input.Surface.SweepQC(i));     % Account for sweep
        elseif NumOfSweeps >1 && i==Nsections                              % the sweep of the outboard sections is used to correct the tip airfoil
        Mach = Input.Mach * cosd(Input.Surface.SweepQC(i-1));              % Account for sweep                                     
        chords = Input.Wing.getChords *cosd(Input.Surface.SweepQC(i-1));   % Account for sweep 
        end
        
        Velocity =Mach * ATM.SpeedOfSound;                                 % Fluid velocity
        % calculate reynolds number 10^-6 with local chord length
        Rc = (ATM.Density * Velocity * chords(i) / ATM.DynamicViscosity)*10^-6;    % Sweep corrected Reynolds number
        % Max Reynolds number in ESDU method is 9 million
        [afClmax,Cla] = obj.airfoilCLmax(Input.Wing.Sections(i),Rc,Mach);  % Sweep corrected Clmax
        Clmax(i + (i-1)*NsubSections) = afClmax;                           % Save airfoil Clmax in Clmax vector
        Y(i + (i-1)*NsubSections) = Input.Wing.SectionPositions(i);        % Save airfoil position in Y vector
        Re(i + (i-1)*NsubSections) = Rc;                                   % Save local Reynolds number in Re vecor
        Cla_mainsections(i)= Cla;                                          %2D lift curve slope of the input airfoil sections
                                   
                            
                            
        if i < Nsections
            % get inboard and outboard sections
            AFin = Input.Wing.Sections(i);
            AFout = Input.Wing.Sections(i+1);
            % resample to make sure both airfoils have equal number of points
            if size(AFin.Data,1) ~= size(AFout.Data,1)
                resize = max(size(AFin.Data,1), size(AFout.Data,1));
                resize = round(resize/2);
                [~,~,~,DataIn] = AFin.resampleAirfoil(resize);
                [~,~,~,DataOut] = AFout.resampleAirfoil(resize);
                iU = DataIn(:,1);
                iV = DataIn(:,2);
                oU = DataOut(:,1);
                oV = DataOut(:,2);
            else
                iU = AFin.Data(:,1);
                iV = AFin.Data(:,2);
                oU = AFout.Data(:,1);
                oV = AFout.Data(:,2);
            end
                    
            for j = 1:NsubSections
                % interpolate a local airfoil
                eta = 1/(NsubSections+1) * j;
                U = iU + eta*(oU-iU);
                V = iV + eta*(oV-iV);
                y = Input.Wing.SectionPositions(i) + ...
                eta*(Input.Wing.SectionPositions(i+1) -Input.Wing.SectionPositions(i));
                chord = chords(i) + eta*(chords(i+1)-chords(i));
                TcRatio = Input.Wing.Sections(i).TcRatio + eta*(Input.Wing.Sections(i+1).TcRatio-Input.Wing.Sections(i).TcRatio);
                Twist = Input.Wing.Sections(i).Twist + eta*(Input.Wing.Sections(i+1).Twist-Input.Wing.Sections(i).Twist);
                Position = Input.Wing.Sections(i).Position + eta*(Input.Wing.Sections(i+1).Position-Input.Wing.Sections(i).Position);
                Orientation = Input.Wing.Sections(i).Orientation + eta*(Input.Wing.Sections(i+1).Orientation-Input.Wing.Sections(i).Orientation);
                Data = [U V];
                Data = Data./max(U);
                
                localSection = Airfoil(obj.Controller,Data,Position,Orientation);
                localSection.Chord = chord;
                localSection.TcRatio = TcRatio;
                localSection.Twist = Twist;

                % calculate local Reynolds number
                 Rc = (ATM.Density * Velocity * chord / ATM.DynamicViscosity)*10^-6 ;    % Sweep corrected Reynolds number
                % Calculate airfoil CLmax
                [afClmax] = obj.airfoilCLmax(localSection,Rc,Mach); 
                Clmax(i + (i-1)*NsubSections + j) = afClmax;               % Sweep corrected Clmax
                Y(i + (i-1)*NsubSections + j) = y;
                Re(i + (i-1)*NsubSections + j) = Rc;
            end
        end
        

        
        
    end
    
 Re_MAC = (ATM.Density * Velocity * Input.Reference(2)*mean(cosd(Input.Surface.SweepQC))/ ATM.DynamicViscosity)*10^-6; % Reynolds number on the mean aerodynamic chord for reference


    if sum(isnan(Clmax))~=0
    % fix possible errors in airfoil Clmax calculation
    Clmax(isnan(Clmax)) = interp1(Y(~isnan(Clmax)),Clmax(~isnan(Clmax)),Y(isnan(Clmax)),'linear','extrap');
    end
    
Clmax_dist = Clmax;
YClmax = Y;
end



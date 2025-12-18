function [obji,aero] = Imperial(obj)
% Function filling the structure obji and aero with the required parameters 
% for the ControlStabilityDerivativeEstimation Module in imperial units
% D. Decloedt (2015)

%Call Aircraft Parts and Weight Estimation Results
MainWing = obj.Aircraft.findPart('MainWing');
HTail = obj.Aircraft.findPart('HorizontalTail') ;
VTail = obj.Aircraft.findPart('VerticalTail') ;
Canard = obj.Aircraft.findPart('Canard');
Fuselage = obj.Aircraft.findPart('Fuselage');
WeightResults = obj.Controller.getModuleResults('Class2WeightEstimation');

% Uncomment when AVLAero is ready
%AeroResults = obj.Controller.getModuleResults('AVLAero');
%AeroModule = obj.Controller.getModuleHandle('AVLAero');
%surfaceResults = AeroModule.getSurfaceResults(AeroResults.MTOMCruise.Mach, AeroResults.MTOMCruise.Alpha, AeroResults.MTOMCruise.elevator);

AVLResults = obj.Controller.getModuleResults('AVLVLM');

%% Fuselage
[Xfuselage,Yfuselage,Zfuselage] = Fuselage.getGeometry;                     % Geometry  [m]                 
Xfuselage_ft = m2ft(Xfuselage);                                             % Geometry  [ft]
Yfuselage_ft = m2ft(Yfuselage);
Zfuselage_ft = m2ft(Zfuselage);
obji.Fuselage.Geometry = struct('X',Xfuselage_ft,'Y',Yfuselage_ft,'Z', ...
    Zfuselage_ft);
obji.Fuselage.Position = m2ft(Fuselage.Position);                           % Position [ft]
obji.Fuselage.Diameter = m2ft(Fuselage.Diameter);                           % Diameter [ft]
obji.Fuselage.Length = m2ft(Fuselage.Length);                               % Length [ft]
obji.Fuselage.Center = m2ft(Fuselage.CenterAirfoil);

%% MainWing, Flaps &  Aileron
obji.MainWing = ConvertWingType(MainWing);
obji.EqWing = ConvertEquivalentWingType(MainWing);

% Flap
k = obj.Controller.getSetting('flapSpanCoeff');
obji.Flap.Span = k*obji.MainWing.Span/2;                                    % Flap Span Half Wing [ft]
obji.Flap.Eta_in = (obji.Fuselage.Diameter/2)/ ...                          % Locations are taken as percent of main wing semi-span
    (obji.MainWing.Span/2);     
obji.Flap.Eta_out = obji.Flap.Eta_in+obji.Flap.Span/...
    (obji.MainWing.Span/2);
obji.Flap.Deflection = obj.Controller.getSetting('FlapDeflection');         % Flap Deflection [deg]
l = 1-obj.Controller.getSetting('FlapXHinge');
obji.Flap.MeanChord = l*obji.MainWing.MeanChord;                            % Flap Mean Cord [ft] CHECK:to be updated!

% Aileron
a1 = obj.Controller.getSetting('aileronSpanCoeff');
a2 = obj.Controller.getSetting('aileronChordCoeff');
a3 = obj.Controller.getSetting('aileronYpositionCoeff');
obji.Aileron.Span = a1*obji.MainWing.Span/2;
obji.Aileron.MeanChord = a2*obji.MainWing.MeanChord;
AileronYMidChord = a3*obji.MainWing.Span;                                  
obji.Aileron.Eta_in = (AileronYMidChord-obji.Aileron.Span/2)/...            
    (obji.MainWing.Span/2);                 
obji.Aileron.Eta_out = (AileronYMidChord+obji.Aileron.Span/2)/...            
    (obji.MainWing.Span/2);            
obji.Aileron.Deflection = 2;                                                % HARDCODED

%% Horizontal Tail & Elevator
if ~isempty(HTail)
    obji.HTail = ConvertWingType(HTail);
    e1 = obj.Controller.getSetting('ElevatorSpanCoeff');
    e2 = obj.Controller.getSetting('ElevatorChordCoeff');
    obji.Elevator.Span = e1*obji.HTail.Span;
    obji.Elevator.MeanChord = e2*obji.HTail.MeanChord;
    obji.Elevator.Eta_in = ((obji.HTail.Span-obji.Elevator.Span)/2)/ ...
        (obji.Elevator.Span/2);
    obji.Elevator.Eta_out = 1;
    obji.Elevator.Deflection = 3;                                          % HARDCODED       
end

%% Vertical Tail & Rudder
if ~isempty(VTail)
   obji.VTail = ConvertWingType(VTail);
   r1 = obj.Controller.getSetting('rudderSpanCoeff');
   r2 = obj.Controller.getSetting('rudderChordCoeff');
   obji.Rudder.Span = r1*obji.VTail.Span;
   obji.Rudder.MeanChord = r2*obji.VTail.MeanChord;
   obji.Rudder.Eta_in = 0;
   obji.Rudder.Eta_out = r1;
   obji.Rudder.InboardPosition = (obji.VTail.Position(2));
   obji.Rudder.OutboardPosition =  obji.Rudder.InboardPosition + ...
       obji.Rudder.Span;
   obji.Rudder.Deflection = 1;  
end
%% Canard & Canardvator
if ~isempty(Canard)
    obji.Canard = ConvertWingType(Canard);
    c1 = obj.Controller.getSetting('CanardvatorSpanCoeff');
    c2 = obj.Controller.getSetting('CanardvatorChordCoeff');
    obji.Canardvator.Span = c1*obji.Canard.Span;
    obji.Canardvator.Chord = c2*obji.Canard.Span;
end

%% Overall Parameters
obji.AircraftCG = m2ft(WeightResults.TotalCGHarmonic);                      % CG [ft]
obji.MTOM = kg2lb(WeightResults.HarmonicMission.MTOM);                      % MTOM [lbs]
FuselageCenter = (obji.Fuselage.Center(:,2)-obji.Fuselage.Center(:,3))/4;   % Find the fuselage centerline 
tmp = abs(obji.Fuselage.Center(:,1)-obji.MainWing.Position(1));             % Find which value lies closest to wing x-position 
[~,xw] = min(tmp);
obji.zw = -obji.MainWing.Position(3)+FuselageCenter(xw);                    % the z distance betweeen wing root  and fuselage centre                                
obji.zf = max(obji.Fuselage.Center(:,4));                                   % Vertical height of the fuselage at wing root chord [ft] 
obji.xbar = obji.MainWing.AC(1)-obji.AircraftCG(1) ;

% Check: R.k Schmidt's thesis for fuselage definition fig 2-2

% Vertical height of the fuselage at wing root chord [ft] can also be
% calculated using code below. This is only necessary for fuselage whith
% highly variable diameters
% [~,T] = min(abs(obji.MainWing.Position(1)-obji.Fuselage.Geometry.X(1,:)));
% SL = obji.Fuselage.Geometry.X(1,T);
% row = find(obji.Fuselage.Geometry.X(1,:)==SL) ;
% obji.zf = max(obji.Fuselage.Geometry.Z(:,row))-...
%     min(obji.Fuselage.Geometry.Z(:,row));

% HTail Dependent Parameters
if ~isempty(HTail)
    obji.lh = (obji.HTail.AC(1)-obji.MainWing.AC(1));                       % x-distance between wing AC and horizontal tail AC
    obji.zh = (obji.HTail.AC(3)-obji.MainWing.AC(3));                       % z-distance between wing AC and horizontal tail AC
    obji.hh = obji.HTail.Position(3)-obji.EqWing.Position(3);
    xcgbar = (obji.AircraftCG(1)-obji.MainWing.MACLE(1))/obji.MainWing.MAC;
    xachbar= (obji.HTail.AC(1)-obji.MainWing.MACLE(1))/obji.MainWing.MAC;
    obji.Vhbar = (xachbar-xcgbar)*(obji.HTail.Area/obji.MainWing.Area);     % Eqn 10.23
    obji.Kh = (1-abs(obji.hh/obji.MainWing.Span))/...                            % wing-fuselage interference factor (eqn8.48)
        (2*obji.lh/obji.MainWing.Span)^(1/3); 
end 
% VTail Dependent Parameters
if ~isempty(VTail)
    obji.lv = obji.VTail.AC(1)-obji.AircraftCG(1);                      	% Distance between VT aerodynamic center and aircraft c.g. in x direction [ft]
    obji.zv = obji.VTail.AC(3)-obji.AircraftCG(3);                        	% Distance between VT aerodynamic center and aircraft c.g. in z direction [ft]
end

% Canard Dependent Parameters
if ~isempty(Canard)
    obji.Vc = abs((obj.Canard.AC(1)-obji.AircraftCG(1))*...                 % Canard volume coefficient (eqn10.74) 
        (obji.Canard.Area/obji.MainWing.Area)); 
    obji.lhc = abs(obji.Canard.AC(1)-obji.MainWing.AC(1));
end 


%% Atmosphere
Altitude = obj.Aircraft.Requirements.Altitude;                              % Call the Altitude [m]
ATM = Atmosphere(Altitude);                                                 % Calculate the Atmospere at altitude
aero.Mach = obj.Aircraft.Requirements.CruiseMach;                           % Mach Number
aero.Beta = sqrt(1-aero.Mach^2);                                            % Prandtl-Glauer Correction                                             
aero.a = m2ft(ATM.SpeedOfSound);                                            % Speed of sound at altitude [ft/s]
aero.V = aero.Mach*aero.a;                                                  % Determine speed [ft/s]
aero.rho = convdensity(ATM.Density,'kg/m^3','slug/ft^3');                   % Convert density [slug/ft^3]
aero.q = 0.5*aero.rho*aero.V^2;                                             % Dynamic Pressure
aero.mu =  0.02088543*ATM.DynamicViscosity ;                                % Convert mu [slugft^-1s^-1]
aero.Re = aero.rho*aero.V*obji.MainWing.MAC/aero.mu ;                       % Reynoldsnumber

% Put AVL Results in aero:
if exist('AeroResults', 'var')
    aero.CL = AeroResults.MTOMCruise.CL;
    aero.CL_wing = surfaceResults.MainWing.CL;
    aero.CL_HTail = surfaceResults.HorizontalStabiliser.CL;
else
    AVLResults = AVLResults.DesignCruise.Cruise;
    aero.CL = AVLResults.CL;
    aero.CL_wing = AVLResults.Surfaces.MainWing.CL*2;                           % ATTENTION: AVL results for surfaces have to be multiplied by 2 --> AVL is run in Symmetric mode, hence the associated referencesurface is half of the actual surface!
    aero.CL_HTail = AVLResults.Surfaces.HorizontalStabiliser.CL*2;
end

end

% Function converting the units of WingParts in imperial units
function [Parti] = ConvertWingType(Part)
    Parti.Type = Part.Type;    
    Parti.Area = m2ft(Part.Area,2);                                         % Area [ft^2]
    Parti.Span = m2ft(Part.Span);                                           % Span [ft]
    Parti.AR = Part.Span^2/Part.Area;                                       % Aspect Ratio [-]
    Parti.Tapers = Part.Tapers;                                             % Taper [-]
    Parti.Chords = m2ft(getChords(Part));                                   % Chords [ft]
    Parti.MeanChord = Parti.Area/Parti.Span;                                % Mean Chord [ft]
    Parti.Position = m2ft(Part.Position);                                   % Position [ft]
    Parti.TcRatios = Part.TcRatios;                                         % TcRatios --> Don't have to be converted: it's a ratio! [-]
    Parti.SweepLE = Part.SweepsLE(1);                                       % Sweep Leading Edge [deg]
    Parti.SweepQC = Part.Sweeps(0.25);                                      % Sweep Quarter Chord [deg]
    Parti.SweepMid = Part.Sweeps(0.5);                                      % Sweep Mid Chord [deg]
    Parti.Dihedrals = Part.Dihedrals;                                       % Dihedral [deg]
    Parti.Twist = Part.Twists;                                              % Twist [deg]
    [MAC,MACLEx,MACLEy,MACLEz] = meanAeroChord(Part);                       % MAC and MAC Leading Edge Coordinates 
    MAC = m2ft(MAC);                                                        % MAC [ft]
    Parti.MAC = MAC;                                                                                                
    MACLE = [m2ft(MACLEx(1)) m2ft(MACLEy(1)) m2ft(MACLEz(1))];              % MACLE coordinates [ft]
    Parti.MACLE = MACLE;                                                
    Parti.AC = [MACLE(1)+0.25*MAC MACLE(2) MACLE(3)];                       % AC coordinates [ft]   
    Parti.CG = m2ft(Part.getCG);                                            % CG
    RootTcRatio = Parti.TcRatios(1) ;
    TipTcRatio = Parti.TcRatios(end) ;
    Parti.WettedArea = 2*Parti.Area*(1+0.25*RootTcRatio*...                 % appendix B
        (1+Parti.Tapers(1)*(TipTcRatio/RootTcRatio))/(1+Parti.Tapers(1)));
    if ~strcmp(Part,'VTail')
        Parti.Dihedrals = Part.Dihedrals(1);
    end
end

% Function converting the units of Equivalent WingParts in imperial units
function [Parti] = ConvertEquivalentWingType(Part)
    EqWing = Part.equivalentWing;
    Parti.Type = Part.Type;
    Parti.Area = m2ft(EqWing.S,2);                                          % Area [ft^2]
    Parti.Span = m2ft(EqWing.Span);                                         % Span [ft]
    Parti.AR = EqWing.AR;                                                   % Aspect Ratio [-]
    Parti.Tapers = EqWing.Taper;                                            % Taper [-]
    Parti.Chords = m2ft([EqWing.RootChord,EqWing.TipChord]);                % Chords [ft]
    Parti.Position = m2ft(EqWing.ApexPosition);                             % Position [ft]
    Parti.SweepLE = EqWing.Sweep(0);                                        % Sweep Leading Edge [deg]
    Parti.SweepQC = EqWing.Sweep(0.25);                                     % Sweep Quarter Chord [deg]
    Parti.SweepMid = EqWing.Sweep(0.5);                                     % Sweep Mid Chord [deg]
    Parti.Dihedrals = EqWing.Dihedral;                                      % Dihedral [deg]
    Parti.Twist = EqWing.Twist;                                             % Twist [deg]
    Parti.MAC = m2ft(EqWing.MAC);                                           % MAC [ft]                                                    
    MACLE = m2ft(EqWing.MACLEPosition);                                     % MACLE coordinates [ft]
    Parti.MACLE = MACLE;
    Parti.AC = [MACLE(1)+0.25*Parti.MAC MACLE(2) MACLE(3)];                 % AC coordinates [ft]   
    Parti.CG = m2ft(Part.getCG);                                            % CG
    Parti.TCs = m2ft([EqWing.RootTC,EqWing.TipTC]);                         % Thicknesses [ft]
    TcRatios = Parti.TCs./Parti.Chords ;
    Parti.TcRatios = TcRatios;
    Parti.WettedArea = 2*Parti.Area*(1+0.25*TcRatios(1)*...                 % appendix B
        (1+Parti.Tapers*(TcRatios(1)/TcRatios(2)))/(1+Parti.Tapers));
end

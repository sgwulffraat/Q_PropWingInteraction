% Inertia Estimation of Lifting Surfaces by Lumped Masses Method
% (D. Decloedt,2016) based on the work of T. Mutluay

function I = LiftingSurfacesInertia(obj,Surface,AircraftCG,Density)

femResults = obj.Controller.getModuleResults('FemWingWeight');
surfaceResults = femResults.(removeSpaces(Surface.Name));

t = createTranslation3d(AircraftCG - surfaceResults.CG);
I = I3.TransformInertia(surfaceResults.Inertias, surfaceResults.Mass, t);

% % Base number of stations on results of EMWET 
% EMWETResults = obj.Controller.getModuleResults('EMWETWeight').(removeSpaces(Surface.Name)) ;
% Stations = EMWETResults.SpanPos ;
% Nstation = length(EMWETResults.SpanPos);                                    % Number of stations along semi-wingspan
% 
% %Determine whether the wing has a kink
% if strcmp (Surface.Type,'MainWing')
%     if isfield(obj.Aircraft.ConfigurationParameters,'HasKink')
%         HasKink = obj.Aircraft.ConfigurationParameters.HasKink  ;
%     else
%         HasKink = true;                                                     % ASSUMPTION: if  'HasKink' is not given, a kink will be assumed!
%     end
% 
%     % Find kink station
%     if HasKink
%         kink = obj.Controller.getSetting('MainWingKinkLocation');
%         [~, idx] = min(abs(EMWETResults.SpanPos-kink));
%     end
% else
%     HasKink = false;
% end
% 
% 
% % Calculate Front/Middle/Rear Spar Positions and TcRatios at each spanwise station
% NSpars = length(Surface.Spars);
% if NSpars == 2
%     [FrontSparPosition,RearSparPosition] = Surface.Spars.ChordFractions;
% elseif NSpars ==3
%     [FrontSparPosition,~,RearSparPosition] = Surface.Spars.ChordFractions;
% end
% x1 = [Stations(1) Stations(Nstation)];
% v1 = [FrontSparPosition(1) FrontSparPosition(end)];
% xfs = interp1(x1,v1,Stations);                                              % Local front spar position
% x2 = [Stations(1) Stations(Nstation)];
% v2 = [RearSparPosition(1) RearSparPosition(end)];
% xrs = interp1(x2,v2,Stations);                                              % Local rear spar position
% xms = xfs(1)+(xrs(1)-xfs(1))/2;                                             % Mid spar position assumed to be exactly in the middle between front and rear spar
% TcRatios = Surface.TcRatios;
% x3 = [Stations(1) Stations(Nstation)];
% v3 = [TcRatios(1) TcRatios(end)];
% tc = interp1(x3,v3,Stations);                                               % Local thickness ratio
% 
% % Get wing weight fractions 
% WF = CalculateWeightFractionsFunction(obj,Surface,Density,xfs,xrs);
% SkinWeightFraction = WF(1) ;
% RibsWeightFraction = WF(2)  ;
% FSWeightFraction = WF(3) ;
% MSWeightFraction = WF(4) ;
% RSWeightFraction = WF(5) ;
% 
% % Chord at each station
% Chords = zeros(1,Nstation);
% Cr = Surface.RootChord;
% Tapers = Surface.Tapers;
% if HasKink
%     for n = 1:idx
%         Chords(n) = Cr*(1-(n/idx)*(1-Tapers(1)));
%     end
%     KinkChord = Cr*Tapers(1);
%     for n = idx+1:Nstation
%         Chords(n) = KinkChord*(1-(n/Nstation)*(1-Tapers(end)));
%     end
% else
%     for n = 1:Nstation
%       	Chords(n) = Cr*(1-(n/Nstation)*(1-Tapers(1)));                
%     end 
% end
% 
% % Determine the mass distribution slope    
% Mass = EMWETResults.Mass;                                                   % Get the Wing Mass from EMWET
% a = zeros(1,Nstation);
% if HasKink
%     for n = 1:idx
%         a(n) =  -Mass*((Cr*(1-Tapers(1))/sum(Chords(1:idx)))/Nstation)^2;  
%     end
%     for n = idx+1:Nstation
%         a(n) = -Mass*((Cr*(1-Tapers(1))/sum(Chords(idx+1:end)))/Nstation)^2; 
%     end
% else
%     for n = 1:Nstation
%         a(n) = -Mass*((Cr*(1-Tapers(1))/sum(Chords))/Nstation)^2;
%     end
% end
% 
% %% Calculate the Inertia at each spanwise station
% % Pre-allocation of variables
% Inertia_XX_chordstation = zeros(1,5);                                       
% Inertia_YY_chordstation = zeros(1,5);
% Inertia_ZZ_chordstation = zeros(1,5);
% Inertia_XZ_chordstation = zeros(1,5);
% Inertia_XX_station = zeros(1,Nstation);
% Inertia_YY_station = zeros(1,Nstation);
% Inertia_ZZ_station = zeros(1,Nstation);
% Inertia_XZ_station = zeros(1,Nstation);
% 
% 
% for i=1:Nstation; 
%     % Area at each station
%     Aairfoil = 0.68508*Chords(i)^2*tc(i) ;                              
%      
%     % Length of each airfoil part
%     S1 = 0.5*xfs(i) ;
%     S2 = 0.5*(xfs(i)+xms);
%     S3 = 0.5*(xrs(i)+xms);
%     S4 = 0.5*(xrs(i)+1);
%      
%     % Area of each airfoil part
%     xinitial1 = 0;
%     xfinal1 = 0.5*xfs(i);
%     AreaAirfoil1 = 10*Chords(i)^2*tc(i)*AirfoilArea(obj,xinitial1,xfinal1);
%     xinitial2 = 0.5*xfs(i);
%     xfinal2 = 0.5*(xfs(i)+xms);
%     AreaAirfoil2 = 10*Chords(i)^2*tc(i)*AirfoilArea(obj,xinitial2,xfinal2);
%     xinitial3 = 0.5*(xfs(i)+xms);
%     xfinal3 = 0.5*(xrs(i)+xms);
%     AreaAirfoil3 = 10*Chords(i)^2*tc(i)*AirfoilArea(obj,xinitial3,xfinal3);
%     xinitial4 = 0.5*(xrs(i)+xms);
%     xfinal4 = 0.5*(xrs(i)+1);  
%     AreaAirfoil4 = 10*Chords(i)^2*tc(i)*AirfoilArea(obj,xinitial4,xfinal4);
%     xinitial5 = 0.5*(xrs(i)+1);
%     xfinal5 = 1;
%     AreaAirfoil5 = 10*Chords(i)^2*tc(i)*AirfoilArea(obj,xinitial5,xfinal5);
%    
%     % Determine A1, B1, C1 
%     b = Surface.Span; 
%     C1 = (2/b)*(Mass/2-(b^2/2)*a(i));
%     A1 = C1*(b/(2*Nstation))+(a(i)/2)*(b^2/(4*Nstation^2));
%     B1 = C1*(b/(2*Nstation))+(3*a(i)/2)*(b^2/(4*Nstation^2));
% 
%     % the intermediate calculation parameter
%     m = B1-A1 ;
% 
%     % Center of gravity of each station
%     ycg = (i/Nstation)*(b/2)-1/2*((b/2)/Nstation);     
%     Zapex = Surface.Position(3);
%     zcg = Zapex + ycg*tand(Surface.Dihedrals(1));                          % ASSUMPTION: Straight Wing in terms of Dihedral
%     Xapex = Surface.Position(1);
%     xapex = Xapex + ycg*tand(Surface.SweepsLE(1));
%  
%     % center of gravity of each airfoil segment at each station
%     xcg(1) = xapex + S1/2*Chords(i) ;
%     xcg(2) = xapex + xfs(i)*Chords(i) ;
%     xcg(3) = xapex + xms*Chords(i) ;
%     xcg(4) = xapex + xrs(i)*Chords(i) ;
%     xcg(5) = xapex + (S4+1)/2*Chords(i) ;
%     
%     % Get the chord-wise weight Distribution 
%     W(1) = (S1*SkinWeightFraction+(AreaAirfoil1/Aairfoil)*RibsWeightFraction)*(A1+m*(i-1)) ;
%     W(2) = ((S2-S1)*SkinWeightFraction+(AreaAirfoil2/Aairfoil)*RibsWeightFraction+FSWeightFraction)*(A1+m*(i-1)) ;
%     W(3) = ((S3-S2)*SkinWeightFraction+(AreaAirfoil3/Aairfoil)*RibsWeightFraction+MSWeightFraction)*(A1+m*(i-1)) ;
%     W(4) = ((S4-S3)*SkinWeightFraction+(AreaAirfoil4/Aairfoil)*RibsWeightFraction+RSWeightFraction)*(A1+m*(i-1)) ;
%     W(5) = ((1-S4)*SkinWeightFraction+(AreaAirfoil5/Aairfoil)*RibsWeightFraction)*(A1+m*(i-1)) ;
%      
%     for j=1:5
%           Inertia_XX_chordstation(j) = W(j)*((ycg-AircraftCG(2))^2+(zcg-AircraftCG(3))^2) ;
%           Inertia_YY_chordstation(j) = W(j)*((zcg-AircraftCG(3))^2+(xcg(j)-AircraftCG(1))^2) ; 
%           Inertia_ZZ_chordstation(j) = W(j)*((xcg(j)-AircraftCG(1))^2+(ycg-AircraftCG(2))^2)  ;
%           Inertia_XZ_chordstation(j) = W(j)*((xcg(j)-AircraftCG(1))*(zcg-AircraftCG(3)))  ;
%     end
%       
%     Inertia_XX_station(i) = sum(Inertia_XX_chordstation) ;
%     Inertia_YY_station(i) = sum(Inertia_YY_chordstation) ;
%     Inertia_ZZ_station(i) = sum(Inertia_ZZ_chordstation) ;
%     Inertia_XZ_station(i) = sum(Inertia_XZ_chordstation) ;
%  end
%  
% %% Get the overall wing inertia
% InertiaXXw = 2*sum(Inertia_XX_station) ;
% InertiaYYw = 2*sum(Inertia_YY_station) ;
% InertiaZZw = 2*sum(Inertia_ZZ_station) ;
% InertiaXZw = 2*sum(Inertia_XZ_station) ;
% 
% % Moment of inertia matrix %
% Inertia = zeros(3,3) ;
% Inertia(1,1) = InertiaXXw ;
% Inertia(2,2) = InertiaYYw ;
% Inertia(3,3) = InertiaZZw ;
% Inertia(1,3) = InertiaXZw ;
% Inertia(3,1) = Inertia(1,3) ;
% 
% % Store the results
% I = Inertia ; 
      
end
 
  
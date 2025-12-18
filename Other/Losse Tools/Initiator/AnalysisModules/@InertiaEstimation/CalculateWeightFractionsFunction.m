function WeightFraction = CalculateWeightFractionsFunction(obj,Surface,Density,xfs,xrs)

% Get airfoil geometry data at each section
% Sections = Surface.Sections;
SectionChord = Surface.getChords;

% Get the thickness values in (m) 
EMWETResults = obj.Controller.getModuleResults('EMWETWeight').(removeSpaces(Surface.Name)) ;
tfs = EMWETResults.tfs*10^-3 ;
tl = EMWETResults.tl*10^-3 ;
trs = EMWETResults.trs*10^-3 ;
tu = EMWETResults.tu*10^-3 ;

% Calculate mass of front spar
FrontSparWeight = CalculateSparMass(obj,1,tfs,Density,Surface) ;
% Calculate mass of rear spar
RearSparWeight = CalculateSparMass(obj,2,trs,Density,Surface) ;
% Calculate mass of upper skin 
UpperSkinWeight = CalculateSkinMass(obj,tu,Surface,SectionChord,...
    Density,xfs,xrs) ;
% Calculate mass of lower skin
LowerSkinWeight = CalculateSkinMass(obj,tl,Surface,SectionChord,...
    Density,xfs,xrs) ;
% Calculate mass of ribs
RibWeight = CalculateRibMass(obj,Surface,Density);



Wingbox = FrontSparWeight+RearSparWeight+UpperSkinWeight+...                % Calculated Wing box Weight
    LowerSkinWeight+RibWeight;
SurfaceWeight = 9.1669*Wingbox^0.8248;                                      % Correction formula used by A. Elham (see MDO tutorial 4)

% Checks can be commented out when working! --> Last time checked, error
% was -1.59 percent for Fokker 100 wing
% EMWETWeight = EMWETResults.Mass ;                                           % Wing Weight calculated by EMWET (and used as input)
% Error = 100*(EMWETWeight-SurfaceWeight)/EMWETWeight;                        % Difference between EMWET and corrected calculated Weight

% Get fractions
SkinWeightFraction = (UpperSkinWeight+LowerSkinWeight)/SurfaceWeight ;
RibsWeightFraction = RibWeight/SurfaceWeight ;
FSWeightFraction = 1.4*FrontSparWeight/SurfaceWeight ; 
MSWeightFraction = 0 ; 
RSWeightFraction = 1.4*RearSparWeight/SurfaceWeight ;

TotalFraction = SkinWeightFraction+RibsWeightFraction+FSWeightFraction+RSWeightFraction;
if TotalFraction > 1
    SkinWeightFraction = 1-(RibsWeightFraction+FSWeightFraction+RSWeightFraction);
end

WeightFraction = [SkinWeightFraction,RibsWeightFraction,FSWeightFraction,MSWeightFraction,RSWeightFraction];
end
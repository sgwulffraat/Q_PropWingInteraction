function Thickness = firstThicknessEstimate( obj )
%FIRSTTHICKNESSESTIMATE Educated guess of the thickness of the fuselage
%   structure. First assumption of structure thickness. This is done to
%   estimate the moment of inertia of the structure.

FuselagePart = obj.Aircraft.findPart('Fuselage');
Sections = obj.Sections;
NCycles = obj.Aircraft.Requirements.NumberOfFlights;
if strcmp(FuselagePart.Type,'Oval') || ...
    strcmp(FuselagePart.Type, 'StraightOval')
    hasTrapezoid = 1;
else
    hasTrapezoid = 0;
end
one = ones(length(Sections.x0)-1,1);
SkinMaterial = obj.SkinMaterial;
skinYoungs = obj.SkinMaterial.YoungModulus;

% Ratio of Stringer thickness and Frame thickness of the Skin thickness
StringerToSkinRatio = 0.2;
FrameToSkinRatio = 0.2;

r1CenterSections = obj.AvgValues(Sections.r1)';
r2CenterSections = obj.AvgValues(Sections.r2)';
r3CenterSections = obj.AvgValues(Sections.r3)';

if strcmp(SkinMaterial.Name,'Carbon-fiber-reinforced polymer')
    MatStrength = SkinMaterial.TensileYieldStrength;
else
    MatStrength = SkinMaterial.getStrength(NCycles);
end

% Skin thickness
Thickness.Arc1.Skin      = obj.Loads.DifferentialPressure.Cruise.*r1CenterSections / MatStrength;
Thickness.Arc2.Skin      = obj.Loads.DifferentialPressure.Cruise.*r2CenterSections / MatStrength;
Thickness.Arc3.Skin      = obj.Loads.DifferentialPressure.Cruise.*r3CenterSections / MatStrength;

tgage = obj.Controller.getSetting('FWEMinimumGageThickness');
Thickness.Arc1.Skin(Thickness.Arc1.Skin<tgage) = tgage;
Thickness.Arc2.Skin(Thickness.Arc2.Skin<tgage) = tgage;
Thickness.Arc3.Skin(Thickness.Arc3.Skin<tgage) = tgage;

% Smeared stringer thickness
Thickness.Arc1.Stringer  = StringerToSkinRatio * Thickness.Arc1.Skin;
Thickness.Arc2.Stringer  = StringerToSkinRatio * Thickness.Arc2.Skin;
Thickness.Arc3.Stringer  = StringerToSkinRatio * Thickness.Arc3.Skin;

% Smeared frame thickness
Thickness.Arc1.Frame     = FrameToSkinRatio * Thickness.Arc1.Skin;
Thickness.Arc2.Frame     = FrameToSkinRatio * Thickness.Arc2.Skin;
Thickness.Arc3.Frame     = FrameToSkinRatio * Thickness.Arc3.Skin;

% Trapezoid thickness of facing
Thickness.Ceiling.Facings= hasTrapezoid*8e-3*one;
Thickness.Wall.Facings   = hasTrapezoid*1e-3*one;
Thickness.Floor.Facings  = 8e-3*one;

% Trapezoid thickness of core
Thickness.Ceiling.Core   = hasTrapezoid*8e-3*one;
Thickness.Wall.Core      = hasTrapezoid*8e-3*one;
Thickness.Floor.Core     = 8e-3*one;

Thickness.Arc1.p = 0.15*one;
Thickness.Arc2.p = 0.15*one;
Thickness.Arc3.p = 0.15*one;

Thickness.Arc1.w = 0.02*one; % Only metal
Thickness.Arc2.w = 0.02*one; % Only metal
Thickness.Arc3.w = 0.02*one; % Only metal

Thickness.Composite.SkinModulus = repmat(skinYoungs, numel(r1CenterSections), 3);
Thickness.Composite.StringerModulus = repmat(skinYoungs, numel(r1CenterSections), 3);
Thickness.Composite.SkinWeight = zeros(numel(r1CenterSections), 3);
Thickness.Composite.StringerWeight = zeros(numel(r1CenterSections), 3);

% Floor, Ceiling, Wall as columns, in that order
Thickness.Composite.FaceModulus = repmat(obj.FacingMaterial.YoungModulus, numel(r1CenterSections), 3);
Thickness.Composite.BeamWeight = zeros(numel(r1CenterSections), 3);

end

function [LoadsMembers, Thickness] = getLongitudinalLoadsMembers( obj, Thickness )
%GETLONGITUDINALLOADSMEMBERS From the longitudinal loads, determine the
%loads in the structural members. It uses the thicknesses in the structural
%members from the previous iteration (or educated guess if no iteration has
%passed yet).

FuselagePart = obj.Aircraft.findPart('Fuselage');

Sections = obj.Sections;

%% Reassign names
x0 = Sections.x0';

r1 = Sections.r1';
r2 = Sections.r2';
r3 = Sections.r3';

a1 = Sections.a1';
a2 = Sections.a2';
a3 = Sections.a3';

%warning('Only one FloorOffset is used!')
FloorZPosition = FuselagePart.FloorOffset(1);

r1z = Sections.r1zcenter';
r2z = Sections.r2zcenter';
r3z = Sections.r3zcenter';

r1x = Sections.r1ycenter';
r2x = Sections.r2ycenter';
r3x = Sections.r3ycenter';

% Longitudinal stresses are not carried by the frames
ThicknessCeiling = 2*Thickness.Ceiling.Facings;
ThicknessWall = 2*Thickness.Wall.Facings;
ThicknessFloor = 2*Thickness.Floor.Facings;

% Shear stresses are not carried by the floor and ceiling
ThicknessArc2Shear = Thickness.Arc2.Skin+ThicknessWall;

NumLoadCases = size(obj.Loadcases.Total.Moment, 2);     

%% Make center sections, assuming straight panels in between
xCenterSections = obj.AvgValues(Sections.x0)';

r1CenterSections = obj.AvgValues(r1);
r2CenterSections = obj.AvgValues(r2);
r3CenterSections = obj.AvgValues(r3);

a1CenterSections = obj.AvgValues(Sections.a1)';
a2CenterSections = obj.AvgValues(Sections.a2)';
a3CenterSections = obj.AvgValues(Sections.a3)';
awallCenterSections = obj.AvgValues(Sections.beta)';

h2CenterSections = obj.AvgValues(Sections.h2)';

% Sections.w is the half-width
w1CenterSections = obj.AvgValues(Sections.w)';
w2CenterSections = obj.AvgValues(Sections.w2)';

r1zCenterSections = obj.AvgValues(Sections.r1zcenter)';
r2zCenterSections = obj.AvgValues(Sections.r2zcenter)';
r3zCenterSections = obj.AvgValues(Sections.r3zcenter)';

r1xCenterSections = obj.AvgValues(Sections.r1ycenter)';
r2xCenterSections = obj.AvgValues(Sections.r2ycenter)';
r3xCenterSections = obj.AvgValues(Sections.r3ycenter)';

%% Centroid of the trapezoid
CentroidCeiling = FloorZPosition+h2CenterSections;
CentroidFloor   = FloorZPosition;

%% Make cross-section idealization

NBoomsArc1 = ceil(2*a1CenterSections.*r1CenterSections./Thickness.Arc1.p);
NBoomsArc2 = ceil(a2CenterSections.*r2CenterSections./Thickness.Arc2.p);
NBoomsArc3 = ceil(2*a3CenterSections.*r3CenterSections./Thickness.Arc3.p);

if any(NBoomsArc1 < 3)
    NBoomsArc1(NBoomsArc1 < 3) = 3;
    fprintf('There should be at least three stringers in arc 1!\n')
end
if any(NBoomsArc2 < 2)
    NBoomsArc2(NBoomsArc2 < 2) = 2;
    fprintf('There should be at least two stringers in arc 2!\n')
end
if any(NBoomsArc3 < 3)
    NBoomsArc3(NBoomsArc3 < 3) = 3;
    fprintf('There should be at least three stringers in arc 3!\n')
end

NBoomsArc1HalfSection = ceil(NBoomsArc1/2) - 1; % 1 less because it's double with arc 2
NBoomsArc3HalfSection = ceil(NBoomsArc3/2) - 1; % 1 less because it's double with arc 2
NBoomsHalfSection = NBoomsArc1HalfSection + NBoomsArc2 + NBoomsArc3HalfSection;
NBoomsSection = NBoomsArc1 + 2*NBoomsArc2 + NBoomsArc3 - 4;

A1Spacing = 2*a1CenterSections./(NBoomsArc1-1); % actual stringer spacing along arc 1
A2Spacing = a2CenterSections./(NBoomsArc2-1); % actual stringer spacing along arc 2
A3Spacing = 2*a3CenterSections./(NBoomsArc3-1); % actual stringer spacing along arc 3

NumCenterSections = numel(r1CenterSections);

Lw = h2CenterSections ./cos(awallCenterSections);
% Area of the trapezoid
AreaCeiling = w2CenterSections.*ThicknessCeiling;
AreaWall    = ThicknessWall.*Lw;
AreaFloor   = w1CenterSections.*ThicknessFloor;

ICeilingyy = ThicknessCeiling.*(w1CenterSections*2).^3.*Thickness.Composite.FaceModulus(:,2)/12;
IWallyy    = 2*AreaWall.*((w1CenterSections+w2CenterSections)/2).^2.*Thickness.Composite.FaceModulus(:,3);
IFlooryy   = ThicknessFloor.*(w2CenterSections*2).^3.*Thickness.Composite.FaceModulus(:,1)/12;

BendingMomentCenterSections = obj.AvgValues(obj.Loadcases.Total.Moment);
ShearCenterSections = obj.AvgValues(obj.Loadcases.Total.Shear);

MzCenterSections = obj.AvgValues(obj.Loadcases.Total.SideMoment);
SxCenterSections = obj.AvgValues(obj.Loadcases.Total.SideShear);

%% Initilization of shear and stress matrices
BoomMaxStress1 = zeros(NumCenterSections,NumLoadCases);
BoomMaxStress2 = zeros(NumCenterSections,NumLoadCases);
BoomMaxStress3 = zeros(NumCenterSections,NumLoadCases);

Arc1Shearflow = zeros(NumCenterSections,NumLoadCases);
Arc2Shearflow = zeros(NumCenterSections,NumLoadCases);
Arc3Shearflow = zeros(NumCenterSections,NumLoadCases);
WallShearflow = zeros(NumCenterSections,NumLoadCases);

PlotBooms = cell(NumCenterSections,1);
PlotShear = cell(NumCenterSections,1);
PlotStress = cell(NumCenterSections,1);

MaxUnitStressCeiling = zeros(NumCenterSections, NumLoadCases);
MaxUnitStressWall = zeros(NumCenterSections, NumLoadCases);
MaxUnitStressFloor = zeros(NumCenterSections, NumLoadCases);

%% PARFOR Initialization
avgValHandle = @obj.AvgValues;
faceYoungs = Thickness.Composite.FaceModulus;
skinYoungs = Thickness.Composite.SkinModulus;
stringerYoungs = Thickness.Composite.StringerModulus;
VertTailForce = 0;

%% Perform Calculations
for i = 1:NumCenterSections
    %% Boom Locations
    % Compute Y-position of booms in half cross-section
    BoomYMatrix = zeros(1, NBoomsHalfSection(i));
    % Compute X-position of booms in half cross-section
    BoomXMatrix = zeros(1, NBoomsHalfSection(i));

    [boomNo, spacing] = meshgrid(NBoomsArc1HalfSection(i):-1:1, A1Spacing(i));
    boomArcPos = boomNo.*spacing;
    BoomYMatrix(:, 1:NBoomsArc1HalfSection(i)) = cos(repmat(a1CenterSections(i), 1, NBoomsArc1HalfSection(i)) - boomArcPos).*repmat(r1CenterSections(i), 1, NBoomsArc1HalfSection(i)) + repmat(r1zCenterSections(i), 1, NBoomsArc1HalfSection(i));
    BoomXMatrix(:, 1:NBoomsArc1HalfSection(i)) = sin(repmat(a1CenterSections(i), 1, NBoomsArc1HalfSection(i)) - boomArcPos).*repmat(r1CenterSections(i), 1, NBoomsArc1HalfSection(i)) + repmat(r1xCenterSections(i), 1, NBoomsArc1HalfSection(i));
    [boomNo, spacing] = meshgrid(0:NBoomsArc2(i)-1, A2Spacing(i));
    boomArcPos = boomNo.*spacing;
    BoomYMatrix(:, NBoomsArc1HalfSection(i)+1:NBoomsArc1HalfSection(i)+NBoomsArc2(i)) = cos(repmat(a1CenterSections(i), 1, NBoomsArc2(i)) + boomArcPos).*repmat(r2CenterSections(i), 1, NBoomsArc2(i)) + repmat(r2zCenterSections(i), 1, NBoomsArc2(i));
    BoomXMatrix(:, NBoomsArc1HalfSection(i)+1:NBoomsArc1HalfSection(i)+NBoomsArc2(i)) = sin(repmat(a1CenterSections(i), 1, NBoomsArc2(i)) + boomArcPos).*repmat(r2CenterSections(i), 1, NBoomsArc2(i)) + repmat(r2xCenterSections(i), 1, NBoomsArc2(i));
    [boomNo, spacing] = meshgrid(1:NBoomsArc3HalfSection(i), A3Spacing(i));
    boomArcPos = boomNo.*spacing;
    BoomYMatrix(:, NBoomsArc1HalfSection(i)+1+NBoomsArc2(i):end) = cos(repmat(a1CenterSections(i)+a2CenterSections(i), 1, NBoomsArc3HalfSection(i)) + boomArcPos).*repmat(r3CenterSections(i), 1, NBoomsArc3HalfSection(i)) + repmat(r3zCenterSections(i), 1, NBoomsArc3HalfSection(i));
    BoomXMatrix(:, NBoomsArc1HalfSection(i)+1+NBoomsArc2(i):end) = sin(repmat(a1CenterSections(i)+a2CenterSections(i), 1, NBoomsArc3HalfSection(i)) + boomArcPos).*repmat(r3CenterSections(i), 1, NBoomsArc3HalfSection(i)) + repmat(r3xCenterSections(i), 1, NBoomsArc3HalfSection(i));

    if any(isnan(BoomYMatrix))
        error('Something went wrong!')
    end
    
    A1SpacingPrevSec = 2*a1(i)/(NBoomsArc1(i)-1); % actual stringer spacing along arc 1
    A2SpacingPrevSec = a2(i)./(NBoomsArc2(i)-1); % actual stringer spacing along arc 2
    A3SpacingPrevSec = 2*a3(i)./(NBoomsArc3(i)-1); % actual stringer spacing along arc 3
    % Compute Y-position of booms in half cross-section
    BoomYMatrixPrevSec = zeros(1, NBoomsHalfSection(i));
    % Compute X-position of booms in half cross-section
    BoomXMatrixPrevSec = zeros(1, NBoomsHalfSection(i));

    [boomNo, spacing] = meshgrid(NBoomsArc1HalfSection(i):-1:1, A1SpacingPrevSec);
    boomArcPos = boomNo.*spacing;
    BoomYMatrixPrevSec(:, 1:NBoomsArc1HalfSection(i)) = cos(repmat(a1(i), 1, NBoomsArc1HalfSection(i)) - boomArcPos).*repmat(r1(i), 1, NBoomsArc1HalfSection(i)) + repmat(r1z(i), 1, NBoomsArc1HalfSection(i));
    BoomXMatrixPrevSec(:, 1:NBoomsArc1HalfSection(i)) = sin(repmat(a1(i), 1, NBoomsArc1HalfSection(i)) - boomArcPos).*repmat(r1(i), 1, NBoomsArc1HalfSection(i)) + repmat(r1x(i), 1, NBoomsArc1HalfSection(i));
    [boomNo, spacing] = meshgrid(0:NBoomsArc2(i)-1, A2SpacingPrevSec);
    boomArcPos = boomNo.*spacing;
    BoomYMatrixPrevSec(:, NBoomsArc1HalfSection(i)+1:NBoomsArc1HalfSection(i)+NBoomsArc2(i)) = cos(repmat(a1(i), 1, NBoomsArc2(i)) + boomArcPos).*repmat(r2(i), 1, NBoomsArc2(i)) + repmat(r2z(i), 1, NBoomsArc2(i));
    BoomXMatrixPrevSec(:, NBoomsArc1HalfSection(i)+1:NBoomsArc1HalfSection(i)+NBoomsArc2(i)) = sin(repmat(a1(i), 1, NBoomsArc2(i)) + boomArcPos).*repmat(r2(i), 1, NBoomsArc2(i)) + repmat(r2x(i), 1, NBoomsArc2(i));
    [boomNo, spacing] = meshgrid(1:NBoomsArc3HalfSection(i), A3SpacingPrevSec);
    boomArcPos = boomNo.*spacing;
    BoomYMatrixPrevSec(:, NBoomsArc1HalfSection(i)+1+NBoomsArc2(i):end) = cos(repmat(a1(i)+a2(i), 1, NBoomsArc3HalfSection(i)) + boomArcPos).*repmat(r3(i), 1, NBoomsArc3HalfSection(i)) + repmat(r3z(i), 1, NBoomsArc3HalfSection(i));
    BoomXMatrixPrevSec(:, NBoomsArc1HalfSection(i)+1+NBoomsArc2(i):end) = sin(repmat(a1(i)+a2(i), 1, NBoomsArc3HalfSection(i)) + boomArcPos).*repmat(r3(i), 1, NBoomsArc3HalfSection(i)) + repmat(r3x(i), 1, NBoomsArc3HalfSection(i));
    
    %%% FOLLOWING ARE ONLY USED FOR PLOTTING!!!
    % Compute Y-position of booms in half cross-section
    BoomYMatrixNextSec = zeros(1, NBoomsHalfSection(i));
    % Compute X-position of booms in half cross-section
    BoomXMatrixNextSec = zeros(1, NBoomsHalfSection(i));

    [boomNo, spacing] = meshgrid(NBoomsArc1HalfSection(i):-1:1, A1SpacingPrevSec);
    boomArcPos = boomNo.*spacing;
    BoomYMatrixNextSec(:, 1:NBoomsArc1HalfSection(i)) = cos(repmat(a1(i+1), 1, NBoomsArc1HalfSection(i)) - boomArcPos).*repmat(r1(i+1), 1, NBoomsArc1HalfSection(i)) + repmat(r1z(i+1), 1, NBoomsArc1HalfSection(i));
    BoomXMatrixNextSec(:, 1:NBoomsArc1HalfSection(i)) = sin(repmat(a1(i+1), 1, NBoomsArc1HalfSection(i)) - boomArcPos).*repmat(r1(i+1), 1, NBoomsArc1HalfSection(i)) + repmat(r1x(i+1), 1, NBoomsArc1HalfSection(i));
    [boomNo, spacing] = meshgrid(0:NBoomsArc2(i)-1, A2SpacingPrevSec);
    boomArcPos = boomNo.*spacing;
    BoomYMatrixNextSec(:, NBoomsArc1HalfSection(i)+1:NBoomsArc1HalfSection(i)+NBoomsArc2(i)) = cos(repmat(a1(i+1), 1, NBoomsArc2(i)) + boomArcPos).*repmat(r2(i+1), 1, NBoomsArc2(i)) + repmat(r2z(i+1), 1, NBoomsArc2(i));
    BoomXMatrixNextSec(:, NBoomsArc1HalfSection(i)+1:NBoomsArc1HalfSection(i)+NBoomsArc2(i)) = sin(repmat(a1(i+1), 1, NBoomsArc2(i)) + boomArcPos).*repmat(r2(i+1), 1, NBoomsArc2(i)) + repmat(r2x(i+1), 1, NBoomsArc2(i));
    [boomNo, spacing] = meshgrid(1:NBoomsArc3HalfSection(i), A3SpacingPrevSec);
    boomArcPos = boomNo.*spacing;
    BoomYMatrixNextSec(:, NBoomsArc1HalfSection(i)+1+NBoomsArc2(i):end) = cos(repmat(a1(i+1)+a2(i+1), 1, NBoomsArc3HalfSection(i)) + boomArcPos).*repmat(r3(i+1), 1, NBoomsArc3HalfSection(i)) + repmat(r3z(i+1), 1, NBoomsArc3HalfSection(i));
    BoomXMatrixNextSec(:, NBoomsArc1HalfSection(i)+1+NBoomsArc2(i):end) = sin(repmat(a1(i+1)+a2(i+1), 1, NBoomsArc3HalfSection(i)) + boomArcPos).*repmat(r3(i+1), 1, NBoomsArc3HalfSection(i)) + repmat(r3x(i+1), 1, NBoomsArc3HalfSection(i));
    %%% END PLOTTING MATRIX

    %% Stringer and Skin Area Determination
    % Assuming skin thickness is constant along an arc:
    StringerAreaMatrix = [repmat(Thickness.Arc1.Stringer(i).*a1CenterSections(i).*r1CenterSections(i)*2/NBoomsArc1(i),1,NBoomsArc1HalfSection(i)) ...
        repmat(Thickness.Arc2.Stringer(i).*a2CenterSections(i).*r2CenterSections(i)/NBoomsArc2(i),1,NBoomsArc2(i)) ...
        repmat(Thickness.Arc3.Stringer(i).*a3CenterSections(i).*r3CenterSections(i)*2/NBoomsArc3(i),1,NBoomsArc3HalfSection(i))];
    % Account for double stringer at trapezoid junction
%     StringerAreaMatrix(:, NBoomsArc1HalfSection(i)+1) = StringerAreaMatrix(:, NBoomsArc1HalfSection(i)+1) + StringerAreaMatrix(:, NBoomsArc1HalfSection(i));
%     StringerAreaMatrix(:, NBoomsArc1HalfSection(i)+NBoomsArc2(i)) = StringerAreaMatrix(:, NBoomsArc1HalfSection(i)+NBoomsArc2(i)) + StringerAreaMatrix(:, NBoomsArc1HalfSection(i)+1+NBoomsArc2(i));

    % Here before the first boom and after the last boom a skin are added
    % The assumption here is that the skin thickness is constant along an arc
    SkinAreaMatrix = [repmat(Thickness.Arc1.Skin(i).*a1CenterSections(i).*r1CenterSections(i)*2/(NBoomsArc1(i)-1),1,NBoomsArc1HalfSection(i)) ...
        repmat((Thickness.Arc2.Skin(i).*a2CenterSections(i).*r2CenterSections(i)/(NBoomsArc2(i)-1)+AreaWall(i)/(NBoomsArc2(i)-1)),1,NBoomsArc2(i)-1) ... % Adds wall thickness, analog to Schmidt 2013
        repmat(Thickness.Arc3.Skin(i).*a3CenterSections(i).*r3CenterSections(i)*2/(NBoomsArc3(i)-1),1,NBoomsArc3HalfSection(i))];

    WallSkinThick = [zeros(1,NBoomsArc1HalfSection(i)) ...
        repmat(AreaWall(i)/(NBoomsArc2(i)-1),1,NBoomsArc2(i)-1) ... % Adds wall thickness, analog to Schmidt 2013
        zeros(1,NBoomsArc3HalfSection(i))];

    if mod(NBoomsArc1(i),2) == 0 % Even number of booms in arc 1: none in symmetry plane
        mirrorX = BoomXMatrix;
        mirrorY = BoomYMatrix;
        mirrorStr = StringerAreaMatrix;
        mirrorSk = [SkinAreaMatrix(:,1) SkinAreaMatrix];
        mirrorXprev = BoomXMatrixPrevSec;
        mirrorYprev = BoomYMatrixPrevSec;
        mirrorXnext = BoomXMatrixNextSec;
        mirrorYnext = BoomYMatrixNextSec;
        
        mirrorSkWall = [WallSkinThick(:,1) WallSkinThick];
    else
        mirrorX = BoomXMatrix(:,2:end);
        mirrorY = BoomYMatrix(:,2:end);
        mirrorStr = StringerAreaMatrix(:,2:end);
        mirrorSk = SkinAreaMatrix;
        mirrorXprev = BoomXMatrixPrevSec(:,2:end);
        mirrorYprev = BoomYMatrixPrevSec(:,2:end);
        mirrorXnext = BoomXMatrixNextSec(:,2:end);
        mirrorYnext = BoomYMatrixNextSec(:,2:end);
        
        mirrorSkWall = WallSkinThick;
    end
    if mod(NBoomsArc3(i),2) == 0 % Even number of booms in arc 3: none in symmetry plane
        %mirrorX = mirrorX;
        %mirrorY = mirrorY;
        mirrorSk = [mirrorSk SkinAreaMatrix(:,end)];
        mirrorSkWall = [mirrorSkWall WallSkinThick(:,end)];
    else
        mirrorX = mirrorX(:,1:end-1);
        mirrorY = mirrorY(:,1:end-1);
        mirrorStr = mirrorStr(:,1:end-1);
        mirrorXprev = mirrorXprev(:,1:end-1);
        mirrorYprev = mirrorYprev(:,1:end-1);
        mirrorXnext = mirrorXnext(:,1:end-1);
        mirrorYnext = mirrorYnext(:,1:end-1);
    end
    BoomXMatrix = [BoomXMatrix fliplr(-mirrorX)];
    BoomYMatrix = [BoomYMatrix fliplr(mirrorY)];
    StringerAreaMatrix = [StringerAreaMatrix fliplr(mirrorStr)];
    SkinAreaMatrix = [SkinAreaMatrix fliplr(mirrorSk)];
    BoomXMatrixPrevSec = [BoomXMatrixPrevSec fliplr(-mirrorXprev)];
    BoomYMatrixPrevSec = [BoomYMatrixPrevSec fliplr(mirrorYprev)];
    BoomXMatrixNextSec = [BoomXMatrixNextSec fliplr(-mirrorXnext)];
    BoomYMatrixNextSec = [BoomYMatrixNextSec fliplr(mirrorYnext)];
    WallSkinThick = [WallSkinThick fliplr(mirrorSkWall)];
    if size(BoomXMatrix,2) ~= NBoomsSection(i) || ...
        size(BoomYMatrix,2) ~= NBoomsSection(i) || ...
        size(StringerAreaMatrix,2) ~= NBoomsSection(i) || ...
        size(SkinAreaMatrix,2) ~= NBoomsSection(i)
        
        error('Amount of columns should be equal to amount of stringer and skins in cross-section!')
    end
   
    %% E-moduli
    Estringer = [repmat(stringerYoungs(i,1),1,NBoomsArc1HalfSection(i)) ...
                repmat(stringerYoungs(i,2),1,NBoomsArc2(i)) ...
                repmat(stringerYoungs(i,3),1,NBoomsArc3(i)-2) ...
                repmat(stringerYoungs(i,2),1,NBoomsArc2(i))];
    Eskin = [repmat(skinYoungs(i,1),1,NBoomsArc1HalfSection(i)) ...
                repmat(skinYoungs(i,2),1,NBoomsArc2(i)) ...
                repmat(skinYoungs(i,3),1,NBoomsArc3(i)-2) ...
                repmat(skinYoungs(i,2),1,NBoomsArc2(i))];

    if mod(NBoomsArc1(i),2) == 0 % Even number of booms in arc 1: none in symmetry plane
        Estringer = [Estringer repmat(stringerYoungs(i,1),1,NBoomsArc1HalfSection(i))];
        Eskin = [Eskin repmat(skinYoungs(i,1),1,NBoomsArc1HalfSection(i))];
    else
        Estringer = [Estringer repmat(stringerYoungs(i,1),1,NBoomsArc1HalfSection(i) - 1)];
        Eskin = [Eskin repmat(skinYoungs(i,1),1,NBoomsArc1HalfSection(i) - 1)];
    end
    %Estringer = ones(1, NBoomsSection(i))*skinYoungs; % Stringer E-modulus
    %Eskin = ones(1, NBoomsSection(i))*skinYoungs; % Skin E-modulus
    
    SkinX = avgValHandle([BoomXMatrix BoomXMatrix(1)]);
    SkinY = avgValHandle([BoomYMatrix BoomYMatrix(1)]);
    
    %% Area Moments of Inertia
    % Double half cross-section, symmetry boundary conditions are handled
    % hereafter.
    
    y_neutral_axis = (sum((SkinAreaMatrix-WallSkinThick).*SkinY.*Eskin)+sum(StringerAreaMatrix.*BoomYMatrix.*Estringer))./...
        (sum((SkinAreaMatrix-WallSkinThick).*Eskin)+sum(StringerAreaMatrix.*Estringer));
    
    Ixx = sum((SkinAreaMatrix-WallSkinThick).*(SkinY-y_neutral_axis).^2.*Eskin)+sum(StringerAreaMatrix.*(BoomYMatrix-y_neutral_axis).^2.*Estringer);
    Iyy = sum((SkinAreaMatrix-WallSkinThick).*SkinX.^2.*Eskin)+sum(StringerAreaMatrix.*BoomXMatrix.^2.*Estringer);
    
    ICeilingxx = 2*AreaCeiling(i).*(FloorZPosition+h2CenterSections(i)-y_neutral_axis).^2.*Thickness.Composite.FaceModulus(i,2);
    IWallxx    = 2*AreaWall(i).*(FloorZPosition+h2CenterSections(i)/2-y_neutral_axis).^2.*Thickness.Composite.FaceModulus(i,3);
    IFloorxx   = 2*AreaFloor(i).*(FloorZPosition-y_neutral_axis).^2.*Thickness.Composite.FaceModulus(i,1);
    
    Ixx = Ixx + ICeilingxx + IWallxx + IFloorxx;
    Iyy = Iyy + ICeilingyy(i) + IWallyy(i) + IFlooryy(i);
    
    %% Strains
    MxoverEI = BendingMomentCenterSections(i,:)'/Ixx;
    repMxEI = repmat(MxoverEI,1,NBoomsSection(i));
%     MEIrot = zeros(1, NBoomsHalfSection(i), NumLoadCases);
%     for j = 1:NBoomsHalfSection(i)
%         MEIrot(1,j,:) = MoverEI;
%     end
    MyoverEI = MzCenterSections(i,:)'/Iyy;
    repMyEI = repmat(MyoverEI,1,NBoomsSection(i));
    
    BoomStrainMatrix = repmat(BoomYMatrix-y_neutral_axis, NumLoadCases, 1) .* repMxEI + ...
                       repmat(BoomXMatrix, NumLoadCases, 1) .* repMyEI; % Strains in Booms, rows are sections, columns the booms, pages the load cases
    BoomStressMatrix = BoomStrainMatrix.*repmat(Estringer, NumLoadCases,1);
    % To compute the boom areas the stresses before and after a boom need be
    % known, this extends the BoomMaxStrain matrix for the first and last boom
    ExtBoomStress = [BoomStressMatrix(:,end) BoomStressMatrix BoomStressMatrix(:,1)];
    ExtSkinArea = [SkinAreaMatrix(:,end) SkinAreaMatrix];

    %!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!
    %fprintf('Should look into ratio of strains versus ratio of stresses (how to incorporate mixed YoungModulus of skin and stringer) \n')
    BoomAreas = repmat(StringerAreaMatrix,NumLoadCases,1) + ...
                repmat(ExtSkinArea(:,1:end-1),NumLoadCases,1)/6.*(2+ExtBoomStress(:,1:end-2)./ExtBoomStress(:,2:end-1)) + ...
                repmat(ExtSkinArea(:,2:end),NumLoadCases,1)/6.*(2+ExtBoomStress(:,3:end)./ExtBoomStress(:,2:end-1));

%     BoomAreas(:,NBoomsArc1HalfSection(i)+1) = BoomAreas(:,NBoomsArc1HalfSection(i)+1); % + (AreaCeiling + AreaWall)*2;
%     BoomAreas(:,NBoomsArc1HalfSection(i)+NBoomsArc2(i)) = BoomAreas(:,NBoomsArc1HalfSection(i)+NBoomsArc2(i)); % + (AreaFloor + AreaWall)*2;
    
    %% Trapezoid stresses
    MaxDistanceCeiling  = CentroidCeiling(i)-y_neutral_axis;
    MaxDistanceFloor    = CentroidFloor-y_neutral_axis;
    if MaxDistanceCeiling > abs(MaxDistanceFloor)
        MaxDistancesWall     = MaxDistanceCeiling;
    elseif abs(MaxDistanceCeiling) > abs(MaxDistanceFloor)
        MaxDistancesWall     = MaxDistanceCeiling;
    else
        MaxDistancesWall     = MaxDistanceFloor;
    end
    
    MaxUnitStressCeiling(i,:)   = -faceYoungs(i,2)*MxoverEI'.*MaxDistanceCeiling;
    MaxUnitStressWall(i,:)      = -faceYoungs(i,3).*MxoverEI'.*MaxDistancesWall;
    MaxUnitStressFloor(i,:)     = -faceYoungs(i,1)*MxoverEI'.*MaxDistanceFloor;
   
    %% Shear flow computation
    
    Pzr = BoomStressMatrix.*BoomAreas; % strain*E*A = stress*A

    dz = diff(repmat([x0(i); xCenterSections(i)],1,NBoomsSection(i)));
    dy = diff([BoomYMatrixPrevSec; BoomYMatrix]);
    dx = diff([BoomXMatrixPrevSec; BoomXMatrix]);
    
    Pyr = Pzr.*repmat(dy,NumLoadCases,1)./repmat(dz,NumLoadCases,1);
    Pxr = Pzr.*repmat(dx,NumLoadCases,1)./repmat(dz,NumLoadCases,1);

    % Subtract all lateral boom loads from 0 lateral shear
    % All booms between first and last acoounted twice because of symmetry
    Sxw = SxCenterSections(i,:)' - sum(Pxr,2);

    % Subtract all vertical boom loads from vertical shear
    % All booms between first and last subtracted twice because of symmetry
    Syw = ShearCenterSections(i,:)' - sum(Pyr,2);

    % Check if Sxw is zero (it should be due to symmetry)
    if any(Sxw > 1e-3) && any(SxCenterSections(i,(Sxw <= 1e-3)) ~= 0)
        warning('There can not be a lateral shear force when no external lateral shear force!')
    end

    qb = zeros(NumLoadCases, NBoomsSection(i));
    p = zeros(1, NBoomsSection(i));
    ds = zeros(1, NBoomsSection(i));
    SyOverI = Syw/Ixx;
    SxOverI = Sxw/Iyy;
    
    EYBooms = Estringer.*(BoomYMatrix-y_neutral_axis);
    EYSkins = Eskin.*(SkinY-y_neutral_axis);
    
    for k=1:NBoomsSection(i)
        boomsum = sum(repmat(EYBooms(1:k),NumLoadCases,1).*BoomAreas(:,1:k),2);
        skinsum = sum(repmat(EYSkins(1:k).*SkinAreaMatrix(1:k),NumLoadCases,1),2);
        qb(:,k) = -SyOverI.*(boomsum + skinsum) - SxOverI.*(boomsum + skinsum);
        P = [0; 0];
        Q1 = [BoomXMatrix(k); BoomYMatrix(k)-y_neutral_axis];
        if k==NBoomsSection(i)
            Q2 = [BoomXMatrix(1); BoomYMatrix(1)-y_neutral_axis];
        else
            Q2 = [BoomXMatrix(k+1); BoomYMatrix(k+1)-y_neutral_axis];
        end 
        p(1,k) = DistancePointToLine(P, Q1, Q2);
        ds(1,k) = DistancePointToPoint(Q1, Q2);
    end

    % Can multiply by 2 for entire section, because:
    % For integral, either there are skin panels on symmetry plane, but these
    % have 0 shear flow, so cancel out, or otherwise there is only symmetry of
    % the panels present in qb;
    % Similarly for the Pyr moment sum, the moment generated by booms on the
    % symmetry plane is zero, so cancel out; the rest are double due to
    % symmetry.
    IntegralQbPds = sum(qb.*repmat(p,NumLoadCases,1).*repmat(ds,NumLoadCases,1),2);
    SumPyMoment = sum(Pyr.*repmat(BoomXMatrix,NumLoadCases,1), 2);
    SumPxMoment = sum(Pxr.*repmat(BoomYMatrix-y_neutral_axis,NumLoadCases,1), 2);

    A = polyarea([BoomXMatrix BoomXMatrix(1)],[BoomYMatrix BoomYMatrix(1)],2);

    SxEta = SxCenterSections(i,:)'*VertTailForce;
    qs0 = (SxEta - IntegralQbPds - SumPyMoment + SumPxMoment)./(2*repmat(A,NumLoadCases,1));

    qs = qb + repmat(qs0,1,NBoomsSection(i));
    
    if any(isnan(qs))
        error('This may not happen!!')
    end
    
    %% Add Torque ?
    
    %% Convert shearflow to maximum in arc
    BoomForce = BoomStressMatrix.*BoomAreas;
%     tempStringerArea = [repmat(Thickness.Arc1.Stringer(i).*a1CenterSections(i).*r1CenterSections(i)*2/NBoomsArc1(i),1,NBoomsArc1HalfSection(i)) ...
%         repmat(Thickness.Arc2.Stringer(i).*a2CenterSections(i).*r2CenterSections(i)/NBoomsArc2(i),1,NBoomsArc2(i)) ...
%         repmat(Thickness.Arc3.Stringer(i).*a3CenterSections(i).*r3CenterSections(i)*2/NBoomsArc3(i),1,NBoomsArc3HalfSection(i))];
    directstress = BoomForce./repmat(StringerAreaMatrix,NumLoadCases,1);

    if mod(NBoomsArc1(i),2) == 0 % Even number of booms in arc 1: none in symmetry plane
        npanelhalfsec = NBoomsArc1HalfSection(i);
        q1 = [qs(:,1:npanelhalfsec) qs(:, end-npanelhalfsec:end)];
        q1_first = qs(:,1:npanelhalfsec);
        q1_second = qs(:, end-npanelhalfsec:end);
        stress1 = [BoomStressMatrix(:,1:npanelhalfsec) BoomStressMatrix(:, end-npanelhalfsec+1:end)];
        stress1_first = directstress(:,1:npanelhalfsec);
        stress1_second = directstress(:, end-npanelhalfsec+1:end);
    else
        npanelhalfsec = NBoomsArc1HalfSection(i);
        q1 = [qs(:,1:npanelhalfsec) qs(:, end-npanelhalfsec+1:end)];
        q1_first = qs(:,1:npanelhalfsec);
        q1_second = qs(:, end-npanelhalfsec+1:end);
        stress1 = [BoomStressMatrix(:,1:npanelhalfsec) BoomStressMatrix(:, end-npanelhalfsec+2:end)];
        stress1_first = directstress(:,1:npanelhalfsec);
        stress1_second = directstress(:, end-npanelhalfsec+2:end);
    end

    startpanel = NBoomsArc1HalfSection(i) + NBoomsArc2(i) + 1;
    endpanel = startpanel + NBoomsArc3(i) - 2;
    q3 = qs(:,startpanel:endpanel);
    stress3 = BoomStressMatrix(:,startpanel+1:endpanel);
    
    startpanel = NBoomsArc1HalfSection(i) + 1;
    endpanel = startpanel + NBoomsArc2(i) - 2;
    startpanel2 = endpanel + NBoomsArc3(i);
    endpanel2 = startpanel2 + NBoomsArc2(i) - 2;
    q2 = [qs(:,startpanel:endpanel) qs(:,startpanel2:endpanel2)];
    q2_first = qs(:,startpanel:endpanel);
    q2_second = qs(:,startpanel2:endpanel2);
    stress2 = [BoomStressMatrix(:,startpanel:endpanel+1) BoomStressMatrix(:,startpanel2:endpanel2+1)];
    stress2_first = directstress(:,startpanel:endpanel+1);
    stress2_second = directstress(:,startpanel2:endpanel2+1);

    [~,I1] = max(abs(q1),[],2);
    [~,I3] = max(abs(q3),[],2); 
    [~,I2] = max(abs(q2),[],2);
    
    Arc2WallShearFlow = zeros(1,NumLoadCases);
    arc1row = zeros(1, NumLoadCases);
    arc2row = zeros(1, NumLoadCases);
    arc3row = zeros(1, NumLoadCases);
    for j = 1:NumLoadCases
        arc1row(1,j) = q1(j,I1(j));
        arc2row(1,j) = q2(j,I2(j));
        arc3row(1,j) = q3(j,I3(j));
    end
    Arc1Shearflow(i,:) = arc1row;
    Arc2WallShearFlow(1,:) = arc2row;
    Arc3Shearflow(i,:) = arc3row;

    
    % Split the Arc2 and Wall
    WallShearflow(i,:) = Arc2WallShearFlow.*repmat(ThicknessWall(i)./ThicknessArc2Shear(i),1,NumLoadCases);
    Arc2Shearflow(i,:) = Arc2WallShearFlow.*repmat(Thickness.Arc2.Skin(i)./ThicknessArc2Shear(i),1,NumLoadCases);
    
    [~, IMaxStress1] = max(abs(stress1), [], 2);
    [~, IMaxStress2] = max(abs(stress2), [], 2);
    [~, IMaxStress3] = max(abs(stress3), [], 2);
    
    stressrow1 = zeros(1, NumLoadCases);
    stressrow2 = zeros(1, NumLoadCases);
    stressrow3 = zeros(1, NumLoadCases);
    for j = 1:NumLoadCases
        stressrow1(1,j) = stress1(j,IMaxStress1(j));
        stressrow2(1,j) = stress2(j,IMaxStress2(j));
        stressrow3(1,j) = stress3(j,IMaxStress3(j));
    end
    BoomMaxStress1(i,:) = stressrow1;
    BoomMaxStress2(i,:) = stressrow2;
    BoomMaxStress3(i,:) = stressrow3;
    
    %% Plot Values
    Ymat = [(BoomXMatrixPrevSec(end)+BoomXMatrixPrevSec(1))/2 (BoomXMatrixNextSec(end)+BoomXMatrixNextSec(1))/2];
    Ymat = [Ymat; avgValHandle(BoomXMatrixPrevSec)' avgValHandle(BoomXMatrixNextSec)'];
    
    Ymat = [Ymat; Ymat(1,:)];
    
    Zmat = [(BoomYMatrixPrevSec(end)+BoomYMatrixPrevSec(1))/2 (BoomYMatrixNextSec(end)+BoomYMatrixNextSec(1))/2];
    Zmat = [Zmat; avgValHandle(BoomYMatrixPrevSec)' avgValHandle(BoomYMatrixNextSec)'];
    
    Zmat = [Zmat; Zmat(1,:)];
    
    shearstress = [q1_first'/Thickness.Arc1.Skin(i); ...
        q2_first'*(1/ThicknessArc2Shear(i)); ...
        q3'/Thickness.Arc3.Skin(i); ...
        q2_second'*(1/ThicknessArc2Shear(i)); ...
        q1_second'/Thickness.Arc1.Skin(i)];
    
%     directstress = [stress1_first'/Thickness.Arc1.Stringer(i); ...
%         stress2_first'*(1/Thickness.Arc2.Stringer(i)); ...
%         stress3'/Thickness.Arc3.Stringer(i); ...
%         stress2_second'*(1/Thickness.Arc2.Stringer(i)); ...
%         stress1_second'/Thickness.Arc1.Stringer(i)];
    
    PlotBooms{i} = {[x0(i) x0(i+1)], Ymat, Zmat};
    PlotShear{i} = {[qs(1,:)' qs(1,:)']};
    PlotStress{i} = {[directstress(1,:)' directstress(1,:)']};
end

%% Determine the stresses in the longitudinal direction acting on the structural members
MaxUnitStress.Ceiling = MaxUnitStressCeiling;
MaxUnitStress.Wall = MaxUnitStressWall;
MaxUnitStress.Floor = MaxUnitStressFloor;

MaxUnitStress.Arc1      = BoomMaxStress1;
MaxUnitStress.Arc2      = BoomMaxStress2;
MaxUnitStress.Arc3      = BoomMaxStress3;
    
UnitShearflow.Arc1 = Arc1Shearflow;
UnitShearflow.Arc2 = Arc2Shearflow;
UnitShearflow.Arc3 = Arc3Shearflow;
UnitShearflow.Ceiling = zeros(NumCenterSections,NumLoadCases);
UnitShearflow.Wall = WallShearflow;
UnitShearflow.Floor = zeros(NumCenterSections,NumLoadCases);

%% Write loads to object
Thickness.PlotBooms = PlotBooms;
Thickness.PlotShear = PlotShear; % Also used for frames
Thickness.PlotStress = PlotStress;
LoadsMembers.MembersLongitudinal.MaxUnitStress = MaxUnitStress;
LoadsMembers.MembersShear.UnitShearflow = UnitShearflow;
end

function d = DistancePointToLine(P, Q1, Q2)
    % column vectors Q1, Q2, P (x;y)
    
%     d = abs((Q2(2)-Q1(2))*P(1) - (Q2(1)-Q1(1))*P(2) + Q2(1)*Q1(2) - Q2(2)*Q1(1))/sqrt((Q2(2)-Q1(2))^2 + (Q2(1)-Q1(1))^2);
    
    d = abs(det([Q2-Q1,P-Q1]))/norm(Q2-Q1);
end

function s = DistancePointToPoint(Q1, Q2)
    % column vectors Q1, Q2 (x;y)
    dx = Q1(1)-Q2(1);
    dy = Q1(2)-Q2(2);
    s = sqrt(dx^2+dy^2);
end


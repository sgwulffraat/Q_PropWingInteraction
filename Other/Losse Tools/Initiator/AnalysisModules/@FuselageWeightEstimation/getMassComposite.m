function [ Results, Thickness ] = getMassComposite( obj, Thickness, Loadcases )
%GETWEIGHT This function calculates the structural, non-structural
%additional and weight of the fuselage

% Initial declarations and links
FuselagePart = obj.Aircraft.findPart('Fuselage');
Sections = obj.Sections;

%% Frames
[frame, frameWeights, frameXoptim] = sizeFramesElasticCenter(obj, Loadcases, Thickness);
% Exclude extreme outliers in frame weights
oldmass = sum(frameWeights);
mFw = mean(frameWeights);
MSE = (frameWeights/mFw-1).^2;
RMSE = sqrt(MSE);
frameWeights = frameWeights(RMSE < max(RMSE(RMSE ~= max(RMSE))));

fprintf('Number of frames removed: %d equal to %f kg \n', length(MSE) - length(frameWeights), oldmass - sum(frameWeights))

Mass.PrimaryStructure.Frames = sum(frameWeights);
% frame = sizeFrames(obj);

Thickness.Arc1.Frame = frame.Arc1;
Thickness.Arc2.Frame = frame.Arc2;
Thickness.Arc3.Frame = frame.Arc3;

Results.Frames.xOptim = frameXoptim;

%% Nose and Aft shell
% The aft structure is assumed to have a stiffened shell structure similar
% to the side arc of the fuselage but with a minimum gage skin thickness.
t = frame.Arc2+Thickness.Arc2.Stringer+Thickness.Arc2.Skin;
Mass.PrimaryStructure.AftShell = 2*FuselagePart.Surface.Aft.surfaceArea*mean(t)*obj.SkinMaterial.Density;

Mass.PrimaryStructure.NoseShell = 2*FuselagePart.Surface.Nose.surfaceArea*mean(t)*obj.SkinMaterial.Density;


%% Physics-based weight
% Trapezoid structure (in case of conventional fuselage, walls and ceiling
% have a negligible contribution.
% Ceiling
if strcmp(obj.FacingMaterial.Name,'Carbon-fiber-reinforced polymer')
    Mass.PrimaryStructure.Ceiling = sum(Thickness.Composite.BeamWeight(:,2));
    Mass.PrimaryStructure.Wall = sum(Thickness.Composite.BeamWeight(:,3));
    Mass.PrimaryStructure.Floor = sum(Thickness.Composite.BeamWeight(:,1));
end
                  
% Skin
UnitSkinArea = zeros(length(Sections.x0)-1,3);
r1CenterSections = obj.AvgValues(Sections.r1)';
r2CenterSections = obj.AvgValues(Sections.r2)';
r3CenterSections = obj.AvgValues(Sections.r3)';

a1CenterSections = obj.AvgValues(Sections.a1)';
a2CenterSections = obj.AvgValues(Sections.a2)';
a3CenterSections = obj.AvgValues(Sections.a3)';

UnitSkinArea(:,1) = 2*r1CenterSections.*a1CenterSections.*diff(Sections.x0)';
UnitSkinArea(:,2) = 2*r2CenterSections.*a2CenterSections.*diff(Sections.x0)';
UnitSkinArea(:,3) = 2*r3CenterSections.*a3CenterSections.*diff(Sections.x0)';

TotalSkinArea = sum(sum(UnitSkinArea));

fprintf('TotalSkinArea: %f: m2 \n', TotalSkinArea);

if strcmp(obj.SkinMaterial.Name,'Carbon-fiber-reinforced polymer')
    
    Mass.PrimaryStructure.Skin      = sum(sum(Thickness.Composite.SkinWeight));
    Mass.PrimaryStructure.Stringers = sum(sum(Thickness.Composite.StringerWeight));

end

%% Emperical weight estimations

TotSSF = Mass.PrimaryStructure.Skin + Mass.PrimaryStructure.Stringers + Mass.PrimaryStructure.Frames;
Mass.PrimaryStructure.SplicingAssembly = 0.11*TotSSF;
SideSSF = sum(Thickness.Composite.SkinWeight(:,2)) + ...
    sum(Thickness.Composite.StringerWeight(:,2)) + ...
    sum(frame.Arc2.*UnitSkinArea(:,2))*obj.FrameMaterial.Density;
Mass.PrimaryStructure.Cutouts = 0.17*SideSSF;
KeelSSF = sum(Thickness.Composite.SkinWeight(:,3)) + ...
    sum(Thickness.Composite.StringerWeight(:,3)) + ...
    sum(frame.Arc3.*UnitSkinArea(:,3))*obj.FrameMaterial.Density;
Mass.PrimaryStructure.Cargofloor = 0.26*KeelSSF;

%% Total weight and cg
Mass.Additional.Bullshit = 0;
TotalPrimaryStructureMass = sumMass(Mass.PrimaryStructure);

Results.MassBreakdown = Mass;

Results.Mass = TotalPrimaryStructureMass;
Results.CG = FuselagePart.getCG;

end

% Sum all the fields of the partStruct together into totalValue
function totalValue = sumMass(partStruct)
totalValue = 0;

fieldNames = fieldnames(partStruct);
for i=1:length(fieldNames)
    totalValue = totalValue + partStruct.(fieldNames{i});
end
end

function Volumes = TruncatedPyramidVolume(Widths, Depths, Heights)
% Computes the volume of a truncated pyramid with rectangular bases
% Widths, Depths should be vectors of n length, with n >= 2
% Heights is a vector of length n-1
% Volumes is a vector containing n-1 entries
a = Widths(1:end-1);
b = Depths(1:end-1);
c = Widths(2:end);
d = Depths(2:end);

Volumes = Heights./6.*(a.*b+(a+c).*(b+d)+c.*d);

end

function area = fSurfaceArea(X,Y,Z)
%SURFACEAREA Calculates area of a surface defined by X Y Z mesh
% Method of the Geometry class
% Area of a quadrilateral = (1/2)|AC x BD|
% D\---------\C
%   \         \
%   A\---------\B

dim = size(X);

area = 0;

for i = 1:dim(1)-1
    for j = 1:dim(2)-1
        A = [X(i,j); Y(i,j); Z(i,j)];
        B = [X(i,j+1); Y(i,j+1); Z(i,j+1)];
        C = [X(i+1,j+1); Y(i+1,j+1); Z(i+1,j+1)];
        D = [X(i+1,j); Y(i+1,j); Z(i+1,j)];
        
        K = 0.5*(abs(cross(C-A,D-B)));
        
        area = area + norm(K);
    end
end
    
end
function [Input,airfoilList,controlList] = AVLtestBWB(obj,Wings,Fuselages,NcWing,NsWing)

NcFus = NcWing;
NsFus = NsWing;

MAC = obj.Aircraft.Reference.Chord;
Sref = obj.Aircraft.Reference.Area;
Span = obj.Aircraft.Reference.Span;

ClassIIResults = obj.Controller.getModuleResults('Class2WeightEstimation');
if isfield(obj.ModuleInput,'CG')
    CG = obj.ModuleInput.CG;
else
    CG  = ClassIIResults.TotalCGHarmonic; % total CG harmonic --> Is that a conservative assumption?
    % Note that modifying this has significant results on the
    % FuselageWeightEstimation module, so take that into account...
end

symmetricRun = true;

%remove any wings positioned left of y axis
id = cellfun(@(x) x.Position(2)<0,Wings);
Wings(id) = [];

% remove VT for now
id = cellfun(@(x) strcmpi(x.Type,'VerticalTail'),Wings);
Wings(id) = [];

AllParts = [Wings Fuselages];

airfoilList = {};

%% control surface logic
% elevator on aft fuselage
controlGain = 1;

hingeX = Fuselages{1}.Length*Fuselages{1}.Controls{2};
span = Fuselages{1}.Diameter/2*Fuselages{1}.Controls{3};
controlList = Fuselages{1}.Controls(1);

TEhingeY = interp1(Fuselages{1}.TEcurve(:,1),Fuselages{1}.TEcurve(:,2),hingeX);
if TEhingeY < span
    % full span elevator
    span = TEhingeY;
%     obj.showMessage('Elevator limited to full span')
end

% straight hinge line thus determine sectional hinge locations based on the centreline x location
AF = [Fuselages{1}.Airfoils Wings{1}.Sections(1)];
afY = arrayfun(@(P) P.Position(2),AF);
endSec = false;
for c = 1:length(afY)
    if afY(c)<span
        secHingeX(c) =  (hingeX-AF(c).Position(1))/AF(c).Chord;
    elseif afY(c)==span
        secHingeX(c) =  (hingeX-AF(c).Position(1))/AF(c).Chord;
        endSec = true;
    else 
        secHingeX(c) = NaN;
    end
end

if ~endSec
    % create new airfoil section at end of elevator        
    BWBaeroH = obj.Controller.getModuleHandle('BWBaero');
    elevAF = BWBaeroH.BWBairfoilIntersection(obj,[],span);
    id = find(afY>span,1,'first');
    secHingeX = [secHingeX(1:id-1) (hingeX-elevAF.Position(1))/elevAF.Chord secHingeX(id:end)];
    AF = [AF(1:id-1) elevAF AF(id:end)];
    afY = [afY(1:id-1) elevAF.Position(2) afY(id:end)];
end

TEhingeXZ = interp1(Fuselages{1}.TEcurve(:,2),[Fuselages{1}.TEcurve(:,1) Fuselages{1}.TEcurve(:,3)],span);

pl = obj.Controller.getFigure(74);
hold off
pl.Name = 'Elevator definition';
plotlist(Fuselages{1}.LEcurve,'k')
hold on
plot3(Fuselages{1}.LEcurve(:,1),-Fuselages{1}.LEcurve(:,2),Fuselages{1}.LEcurve(:,3),'k')
plotlist(Fuselages{1}.TEcurve,'k')
plot3(Fuselages{1}.TEcurve(:,1),-Fuselages{1}.TEcurve(:,2),Fuselages{1}.TEcurve(:,3),'k')
plot3([TEhingeXZ(1) hingeX hingeX TEhingeXZ(1)],[-span -span span span],[TEhingeXZ(2) TEhingeXZ(2) TEhingeXZ(2) TEhingeXZ(2)],'r')
axis equal
view(0,90)

%% Create AVL input structure
% Add general data
Input.Name = obj.Aircraft.Name;
Input.Mach = obj.Aircraft.Requirements.CruiseMach;
Input.Symmetry = [symmetricRun 0 0]; % Ysymm? ZSymm? ZSymPos
Input.Reference = [Sref MAC Span];
Input.GeoRef = CG;

for i = 1:length(AllParts)
    CurrentPart = AllParts{i};
    switch class(CurrentPart)
        case 'Wing'
            if strcmpi(CurrentPart.Type,'Winglet')
                Input.Surface(i).Nchord = NcWing;
                Input.Surface(i).Nspan = ceil(NsWing/2);
            else % Main Wings & Vertical Tails
                Input.Surface(i).Nchord = NcWing;
                Input.Surface(i).Nspan = NsWing;
            end
            
            Input.Surface(i).Name = CurrentPart.Name;
            Input.Surface(i).Angle = CurrentPart.Orientation(2);
            Input.Surface(i).Component = 1;
            Input.Surface(i).Cspace = 1;
            Input.Surface(i).Sspace = 1;
            [X,Y,Z] = CurrentPart.outerPoints;
            chords = CurrentPart.getChords;
            for j = 1:size(X,2); % number of columns of X, i.e. number of section coordinates. [j-1=#_of_sections] as part of this surface
                Input.Surface(i).Section(j).Position = [X(1,j) Y(1,j) Z(1,j)];
                Input.Surface(i).Section(j).Chord = chords(j);
                Input.Surface(i).Section(j).Ainc = CurrentPart.Twists(j);
                airfoil = CurrentPart.Sections(j).Name;
                Input.Surface(i).Section(j).Afile = strcat(airfoil,'.dat');
                if ~ismember(airfoil,airfoilList)
                    airfoilList = [airfoilList {airfoil}]; % make sure the airfoil is part of the airfoilList
                end
            end
            
        case 'Fuselage'
            Input.Surface(i).Nchord = NcFus;
            Input.Surface(i).Nspan = NsFus;            
            Input.Surface(i).Name = CurrentPart.Name;
            Input.Surface(i).Angle = CurrentPart.Orientation(2);
            Input.Surface(i).Component = 1;
            Input.Surface(i).Cspace = 1;
            Input.Surface(i).Sspace = 1;
            
            for j = 1:length(AF)
                Input.Surface(i).Section(j).Position = AF(j).Position;
                Input.Surface(i).Section(j).Chord = AF(j).Chord;
                Input.Surface(i).Section(j).Ainc = AF(j).Twist;
                Input.Surface(i).Section(j).Afile = strcat(AF(j).Name,'.dat');
                if ~ismember(AF(j).Name,airfoilList)
                    airfoilList = [airfoilList {AF(j).Name}]; % make sure the airfoil is part of the airfoilList
                end
                if ~isnan(secHingeX(j))
                    Input.Surface(i).Section(j).Control.Name = controlList(1);
                    Input.Surface(i).Section(j).Control.Gain = controlGain;
                    Input.Surface(i).Section(j).Control.Xhinge = secHingeX(j);
                    Input.Surface(i).Section(j).Control.SgnDup = 1.0;
                end
            end
    end
end






end
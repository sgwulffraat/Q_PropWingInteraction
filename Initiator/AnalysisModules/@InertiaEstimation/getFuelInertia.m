% Function to determine the mass moment of inertia caused by the fuel in
% the wing
% (D. Decloedt, 2016)

function I = getFuelInertia(obj,wingPart,fuelMass,aircraftCG)

% Call the wing & properties
Chords = wingPart.getChords;
kink = obj.Controller.getSetting('MainWingKinkLocation');
TcRatios = wingPart.TcRatios;
SectionPositions = wingPart.SectionPositions;    

% Create an artificial kink chord/airfoil if there is no kink
if length(Chords) == 2
    KinkChord = Chords(1)-tand(wingPart.SweepsLE(1))*kink*wingPart.Span/2;
    Chords = [Chords(1), KinkChord, Chords(2)];
    TC_kink = wingPart.TcRatios(1) + (wingPart.TcRatios(2)-wingPart.TcRatios(1))/...
        (wingPart.Span/2)*(kink*wingPart.Span/2); 
    TcRatios = [wingPart.TcRatios(1), TC_kink, wingPart.TcRatios(2)];
    SectionPositions = [wingPart.SectionPositions(1), ...
        kink, wingPart.SectionPositions(2)];
end

% Get the wing positions
Pos(1,:) = [wingPart.Position(1) wingPart.Position(2)];
Pos(2,:) = [Pos(1,1)+kink*wingPart.Span/2*tand(wingPart.SweepsLE(1)) ...
    Pos(1,2)+kink*wingPart.Span/2]; 
Pos(3,:) = [Pos(1,1)+wingPart.Span/2*tand(wingPart.SweepsLE(end))...
    Pos(1,2)+wingPart.Span/2];
Pos(4,:) = [Pos(3,1)+Chords(3) Pos(3,2)];
Pos(5,:) = [Pos(2,1)+Chords(2) Pos(2,2)];
Pos(6,:) = [Pos(1,1)+Chords(1) Pos(1,2)];

% Get linear coefficients
A = (Pos(5,2)-Pos(1,2))/(Pos(5,1)-Pos(1,1));
B = Pos(1,2)-Pos(1,1)*A;
C = (Pos(2,2)-Pos(6,2))/(Pos(2,1)-Pos(6,1));
D = Pos(6,2)-Pos(6,1)*C;
E = (Pos(4,2)-Pos(2,2))/(Pos(4,1)-Pos(2,1));
F = Pos(2,2)-Pos(2,1)*E;
G = (Pos(3,2)-Pos(5,2))/(Pos(3,1)-Pos(5,1));
H = Pos(5,2)-Pos(5,1)*G;

% Find the intersection coordinates
x1 = (D-B)/(A-C);
y1 = A*x1+B;
x2 = (H-F)/(E-G);
y2 = E*x2+F;

% Find z-locations (corrected for dihedral)
z1 = wingPart.Position(3)+y1*tand(wingPart.Dihedrals(1));
z2 = wingPart.Position(3)+kink*wingPart.Span/2*tand(wingPart.Dihedrals(1))+...
    y2*tand(wingPart.Dihedrals(end));

% Set-up cg locations
CG = [x2 y2 z2;...
    x1 y1 z1; ...
    x1 -y1 z1;...
    x2 -y2 z2];

% Calculate Airfoil Areas
for j=1:length(Chords)
    Area_airfoil(j+2) = 0.68508*Chords(j)^2*TcRatios(j) ;
end
Area_airfoil(1) = Area_airfoil(5);
Area_airfoil(2) = Area_airfoil(4);

% Calculate the fueltank lengths
X(3:5) = wingPart.Span/2.*SectionPositions;
X(1) = X(5);
X(2) = X(4);

% Calculate overal Fueltank volume
V = 2*abs(trapz(X(1:3),Area_airfoil(1:3)));

% Calculate Inertia per fueltank
I = zeros(3,3);
for i=1:4
    VRatio = abs(trapz(X(i:i+1),Area_airfoil(i:i+1)))/V;                    % Calculate Volume ratio of tanks
    Weight = VRatio*fuelMass;                                          % Distrubute Fuel according to volume ratio
    I0 = PointMassInertia(obj,Weight,CG(i,:),aircraftCG);                         % Calculate Inertia's
    I = I +I0;
end
end
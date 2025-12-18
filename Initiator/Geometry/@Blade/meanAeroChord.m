function [chord,X,Y,Z] = meanAeroChord(obj,includeFuselage)
%MEANAEROCHORD Calculates the length and LE position of the M.A.C.
% Global reference frame
[Xg,Yg,Zg] = obj.outerPoints;

if nargin < 2
    includeFuselage = false;
%     keyboard
end

% check if fuselage is also lifting to include in MAC
fuselage = obj.Controller.Aircraft.findPart('Fuselage');
if includeFuselage && fuselage.LiftingBody && strcmpi(obj.Type,'MainWing')
    [Xf,Yf,Zf,chordsF,tapersF,twistsF] = prepFuselageTrapezoids(fuselage);
    % wing coordinates must be shifted to the fuselage local as the fuselage will be included
    [X,Y,Z] = Geometry.translate(Xg,Yg,Zg,-fuselage.Position);
    [Xw,Yw,Zw] = Geometry.rotate(X,Y,Z,-fuselage.Orientation);
    Xl = [Xf(:,1:end-1) Xw]; Yl = [Yf(:,1:end-1) Yw]; Zl = [Zf(:,1:end-1) Zw];
    chords = [chordsF(:,1:end-1) obj.getChords];
    tapers = [tapersF obj.Tapers];
    twistsSec = [twistsF obj.Twists];
else
    % Local reference frame
    [X,Y,Z] = Geometry.translate(Xg,Yg,Zg,-obj.Position);
    [Xl,Yl,Zl] = Geometry.rotate(X,Y,Z,-obj.Orientation);
    chords = obj.getChords;
    tapers = obj.Tapers;
    twistsSec = obj.Twists;
end

N = length(tapers);

MACs = zeros(1,N);
xLocs = zeros(1,N);
yLocs = zeros(1,N);
zLocs = zeros(1,N);
areas = zeros(1,N);
twists = zeros(1,N);

% Calculate MAC per (trapezoidal) section of the wing
for i = 1:N
    % Inboard properties
    cr = chords(i);
    xr = Xl(1,i);
    zr = Zl(1,i);
    % Outboard properties
    ct = chords(i+1);
    xt = Xl(1,i+1);
    zt = Zl(1,i+1);
    
    taper = ct/cr;
    l = Yl(1,i+1)-Yl(1,i);
    
    % Calculat MAC of section
    MACs(i)  = (2*cr/3)*(1+taper+taper^2)/(1+taper);
    xLocs(i) = (2*cr*xr + cr*xt + ct*xr + 2*ct*xt) / (3*(cr+ct));
    yLoc     = (l/3)*(1+2*taper)/(1+taper);
    yLocs(i) = Yl(1,i) + yLoc;
    zLocs(i) = (2*cr*zr + cr*zt + ct*zr + 2*ct*zt) / (3*(cr+ct));
    areas(i) = 0.5*l*(cr+ct);
    twists(i) = twistsSec(i) + (yLoc/l)*(twistsSec(i+1) - twistsSec(i));
end

% Calculate MAC of entire wing by weighing the areas of each section
chord = sum(MACs.*areas) / sum(areas);
xLE = sum(xLocs.*areas) / sum(areas);
yLE = sum(yLocs.*areas) / sum(areas);
zLE = sum(zLocs.*areas) / sum(areas);
twist = sum(twists.*areas) / sum(areas);

% Generic chord line
X = [0 chord];
Y = [0 0];
Z = [0 0];
% rotate with twist angle around 0.25c point
X = X - 0.25*chord;
[X,Y,Z] = obj.rotate(X,Y,Z,[0 twist 0]);
X = X + 0.25*chord;
% Place at local leading edge point
[X,Y,Z] = obj.translate(X,Y,Z,[xLE,yLE,zLE]);

if fuselage.LiftingBody && strcmpi(obj.Type,'MainWing')
    % Place in global reference frame from fuselage position since it was included
    [X,Y,Z] = obj.rotate(X,Y,Z,fuselage.Orientation);
    [X,Y,Z] = obj.translate(X,Y,Z,fuselage.Position);
else
    % Place in global reference frame from wing position
    [X,Y,Z] = obj.rotate(X,Y,Z,obj.Orientation);
    [X,Y,Z] = obj.translate(X,Y,Z,obj.Position);
end

end

function [Xf,Yf,Zf,chordsF,tapersF,twistsF] = prepFuselageTrapezoids(fuselage)

noTraps = 10;

LEx = fuselage.LEcurve(:,1); LEy = fuselage.LEcurve(:,2); LEz = fuselage.LEcurve(:,3);
[LEx,LEy,LEz] = fuselage.translate(LEx,LEy,LEz,-fuselage.Position);
[LEx,LEy,LEz] = fuselage.rotate(LEx,LEy,LEz,-fuselage.Orientation);

TEx = fuselage.TEcurve(:,1); TEy = fuselage.TEcurve(:,2); TEz = fuselage.TEcurve(:,3);
[TEx,TEy,TEz] = fuselage.translate(TEx,TEy,TEz,-fuselage.Position);
[TEx,TEy,TEz] = fuselage.rotate(TEx,TEy,TEz,-fuselage.Orientation);


Yf = linspace(0,LEy(end),noTraps);

temp = interp1(LEy,[LEx LEz],Yf','spline');
Xf(1,:) = temp(:,1)'; Zf(1,:) = temp(:,2)';

temp = interp1(TEy,[TEx TEz],Yf','spline');
Xf(2,:) = temp(:,1)'; Zf(2,:) = temp(:,2)';

Yf = [Yf;Yf];

chordsF = diff(Xf);

tapersF = chordsF(2:end)./chordsF(1:end-1);

AFtwists = arrayfun(@(x) x.Twist,fuselage.Airfoils);
AFy =  arrayfun(@(x) x.Position(2),fuselage.Airfoils);
twistsF = interp1(AFy,AFtwists,Yf(1,:),'linear','extrap');

end

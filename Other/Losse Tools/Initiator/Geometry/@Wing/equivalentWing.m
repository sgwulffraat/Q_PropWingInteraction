function [eqWing] = equivalentWing(obj,includeFuselage)

if nargin < 2
    includeFuselage = false;
end

fuselage = obj.Controller.Aircraft.findPart('Fuselage');

if ~obj.Kink
    if strcmpi(obj.Type,'MainWing') && ~includeFuselage
        eqWing = WingEqual(obj);
        return
    elseif ~includeFuselage
        eqWing = WingEqual(obj);
        return
    end
end

%% Equivalent straight tapered wing of a kinked/curved wing following ESDU76003

s = obj.Controller.Aircraft.Reference.Span/2;

if obj.Symmetric && ~includeFuselage
    s0 = fuselage.Diameter/2;
    si = obj.SectionPositions(2:end) .* s;
    croot = obj.RootChord;
    cb = croot - croot*(1-obj.Tapers(1))/(obj.SectionPositions(2)*s)*s0;
    chords = obj.getChords;
    ci = chords(2:end);
    sweeps = obj.SweepsLE;
    
    xb = obj.Position(1) + s0*tand(sweeps(1));
    [xwing,ywing,zwing] = obj.outerPoints;
    lt = xwing(1,end);
    
elseif includeFuselage
    [yF,chordsF,tapersF,sweepsF] = FuselageTrapz(fuselage);
    s0 = 0;
    si = [yF(1,2:end-1) obj.SectionPositions .*obj.Span+obj.Position(2)];   
    ci = [chordsF(2:end-1) obj.getChords];
    cb = fuselage.Length;
    sweeps = [sweepsF obj.SweepsLE];
    
    xb = fuselage.Position(1);  
    [xwing,ywing,zwing] = obj.outerPoints;
    lt = xwing(1,end);
    
end

m = length(si)-1;

areaSum = 0; sweepSum = 0;
for i = 1:m
    areaSum(i) = (ci(i)+ci(i+1))*(si(i+1)-si(i));
    sweepSum(i) = (tand(sweeps(i)) - tand(sweeps(i+1))) * ((si(i)-s0)*(s-si(i)))/(s-s0);
end

Se = (cb+ci(1))*(si(1)-s0) + sum(areaSum);

Ln = xb + sum(sweepSum);

ct = obj.RootChord * prod(obj.Tapers);

cr = Se / (s-s0) - ct;

c0 = (s*cr - s0*ct)/(s-s0);

taper = ct/c0;

cGeom = c0*(1+taper)/2;

AR = 2*s/cGeom;
S = 2*s*cGeom;

sweepLE = atand((lt-Ln)/(s-s0));
sweep = @(x) atand( tand(sweepLE) - x * 2*c0/ (2*s) * (1-taper) );

x0 = Ln - s0*tand(sweepLE);

MAC = 2/3*c0*((1+taper+taper^2)/(1+taper));

macx(1) = x0 + c0*(1+2*taper)/12*AR*tand(sweepLE);
macx(2) = macx(1) + MAC;

%% Non ESDU76003 methods

% MAC y location - AE2101 slides (accuracy unknown)
macy(1) = s/3*((1+2*taper)/(1+taper));
macy(2) = macy(1);

dihedral = atand((zwing(1,end)-obj.Position(3))/s);

macz(1) = obj.Position(3) + macy(1)*tand(dihedral);
macz(2) = macz(1);

twist = atand(diff(macz)/diff(macx));

eqWing.ApexPosition = [x0,obj.Position(2),obj.Position(3)];
eqWing.Span = 2*s;
eqWing.S = S;
eqWing.AR = AR;
eqWing.MAC = MAC;
eqWing.MACLEPosition = [macx(1) macy(1) macz(1)];
eqWing.MACTEPosition = [macx(2) macy(2) macz(2)];
eqWing.Taper = taper;
eqWing.RootChord = c0;
eqWing.TipChord = ct;
eqWing.SweepLE = sweepLE;
eqWing.Sweep = sweep;
eqWing.Dihedral = dihedral;
eqWing.Twist = twist;
eqWing.RootTC = obj.TcRatios(1);
eqWing.TipTC = obj.TcRatios(end);

end

function eqWing = WingEqual(obj)
eqWing.ApexPosition = obj.Position;
if obj.Symmetric
    eqWing.Span = obj.Span;
    eqWing.S = obj.Area;
    semiSpanMultiplier = 1;
elseif obj.Mirror
    eqWing.Span = 2*obj.Span;
    eqWing.S = 2*obj.Area;
    semiSpanMultiplier = 1;
elseif ~obj.Symmetric && ~obj.Mirror
    % eq wing needs to be defined as semi span such as vertical tail
    eqWing.Span = obj.Span;
    eqWing.S = obj.Area;
    semiSpanMultiplier = 2;
end
eqWing.AR = eqWing.Span^2/eqWing.S;
[MAC,x,y,z] = obj.meanAeroChord(false);
eqWing.MAC = MAC;
eqWing.MACLEPosition = [x(1) y(1) z(1)];
eqWing.MACTEPosition = [x(2) y(2) z(2)];
eqWing.Taper = obj.Tapers;
eqWing.RootChord = obj.RootChord;
eqWing.TipChord = obj.RootChord*obj.Tapers;
eqWing.SweepLE = obj.SweepsLE;
sweep = @(x) atand(tand(eqWing.SweepLE) - x * 2*eqWing.RootChord/ (eqWing.Span*semiSpanMultiplier) * (1-eqWing.Taper) );
eqWing.Sweep = sweep;
eqWing.Dihedral = obj.Dihedrals;
eqWing.Twist = obj.Twists(2)-obj.Twists(1);
eqWing.RootTC = obj.TcRatios(1);
eqWing.TipTC = obj.TcRatios(end);
eqWing.Planform = obj.planform;
end

function [Yf,chordsF,tapersF,sweepsF] = FuselageTrapz(fuselage)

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

sweepsF = atand(diff(Xf(1,:))./diff(Yf(1,:)));

end